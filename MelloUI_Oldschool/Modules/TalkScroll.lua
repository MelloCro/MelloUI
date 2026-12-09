--------------------------------------------------------------------------------
-- MelloUI - Talk Scroll
--
-- Talking to an NPC on a scroll beside them, in the book's look (2.1.117; the
-- user, 2026-12-06: players asked "countless times" for "something similar
-- like the Dialogue UI ... you run to the NPC and it already opens the gosip
-- window on top of him like the Chat Bubble ... walking away from the NPC
-- would also close the bubble ... very smooth and animated"; of three
-- animated takes the pick, 2026-12-07: "Take C", the scroll beside him;
-- docs/plans/npc-talk-scroll.md, the sketch in
-- Workspace/BuildData/output/npc_bubble_sketch):
--   * Walking up: a small tag stands by the NPC in reach (his mark, "Talk"
--     and the key that starts it). The game does not let an addon start a
--     talk (C_PlayerInteractionManager.InteractUnit is restricted), so one
--     press does: the Interact key, a right click, A on a pad.
--   * The talk: the tag unrolls into the scroll -- his name, a gold rule, his
--     words, then what you can answer as lines (quests to hand in, quests to
--     take, his talk lines, Farewell), or a quest's page with its buttons. It
--     rolls up and open again for each page; a quest taken or handed in is
--     sealed in wax. Walking away ends the talk (the game's own doing) and
--     the scroll rolls up.
-- The scroll is paper with dark ink while the bubbles' Parchment is on, dark
-- stone with cream text while it is off.
--
-- How: who is in reach is the game's soft target (the "softinteract" unit,
-- told while the game's Interact Key is on -- the player's own option, never
-- MelloUI's to turn on: only the tag needs it); its nameplate (held shown,
-- MelloUI:HoldCVar) is the place over the NPC, the scroll
-- anchored beside it. A frame anchored to a nameplate has secret anchoring on
-- this client, so nothing here reads a place back: every size is this file's
-- own number, every text measured on a ruler that hangs on nothing. With a
-- pad (the Gamepad UI) and where the game hands out no nameplate (dungeons)
-- the scroll stands at its home place, right of the character.
-- The game's own talk and quest windows stand down while this is on: they no
-- longer hear their events (CustomGossipFrameManager, QuestFrame:
-- UnregisterEvent, registered again when off), so they never open. The
-- talk's calls are the game's plain ones (C_GossipInfo, AcceptQuest,
-- CompleteQuest, GetQuestReward). A talk line's confirm or code question
-- stays the game's own popup. The trainer and every other window a line leads
-- to stay the game's.
--   * The shop (the user, 2026-12-07: "clicking to open the shop, opens the
--     shop instead of it being in the dialogue"): a vendor's goods are a page
--     of the scroll -- your coin, each ware with its price (a click buys one,
--     Shift-click opens a box that asks how many), Repair everything, a line
--     that opens the game's shop window (buy back, single repairs, wares paid
--     in tokens), Farewell. The game's shop window has to stay open for the visit (its
--     hide ends the visit, and selling from the bags asks whether it is
--     shown), so it stays shown under a veil: scale 0.001, alpha 0, its own
--     scale and alpha given back at the visit's end (as the Book veils the
--     profession window, MelloUI_Book/BookProfessions.lua). A scale cannot be
--     set in a fight: a visit that starts in a fight is the game's window,
--     and a veil is taken off at the fight's end. With a pad the shop is the
--     game's window too.
--
-- Taint: nothing is written onto a game frame or table but the event
-- registrations above, the shop window's scale and alpha while veiled (and
-- its own anchors once as the veil comes off: where the game laid it, read
-- in the units of the scale it was laid at -- Shop.Unveil's KeepPlace --
-- and the widths the game sized from a text under the veil, laid again by
-- the game's own rules with the widgets' calls -- Relay), and
-- the alpha of the game's interact icon on the
-- tagged nameplate (given back as the tag leaves). Nothing at login: the
-- event frame only; the scroll is built at the first tag or talk.
-- /questdialogdump talk: what it holds now, into the copy window.
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Perf = MelloUI.Perf:Scope("TalkScroll")
local C_Timer = Perf.C_Timer
local Shared = Perf.Shared
local Kit = MelloUI.Kit
local W = MelloUI.Widgets
local Anim = MelloUI.Anim
local QI = MelloUI.QuestInk
local Secret, Plain, Number = MelloUI.Safe.IsSecret, MelloUI.Safe.Text, MelloUI.Safe.Finite

local M = MelloUI:RegisterModule("TalkScroll", {
	title = "NPC Talk Scroll",
	new = "2.1.117",
	desc = "Talking to an NPC on a scroll beside them: their words, your answers, quests and rewards, in place of the game's windows.",
	-- (on with the look's other panels -- the user, 2026-12-07: "On by default")
	window = { label = "NPC Talk Scroll", tab = "HUD", new = "2.1.117",
		desc = "Talking to an NPC on a scroll beside them: their words, your answers, quests and rewards, in place of the game's windows." },
	-- the player's own game settings, given back when off: never in a profile
	keep = { "savedSoftInteract", "savedSoftPlate" },
	defaults = { tag = true, keys = true, motion = true, shop = true },
	options = {
		{ type = "toggle", key = "tag", name = "Tag By The NPC", new = "2.1.117",
		  desc = "A small tag by the NPC you can talk to as you walk up, with the key that starts the talk. It shows while the game's own Interact Key is on (Options > Controls)." },
		{ type = "toggle", key = "shop", name = "Shop On The Scroll", new = "2.1.117",
		  desc = "A vendor's goods on the scroll too: click one to buy it, Shift-click to say how many. Selling from your bags works as always, and a line on the scroll opens the game's shop window (buy back, single repairs). Off, with a controller or in a fight: the game's shop window." },
		{ type = "toggle", key = "keys", name = "Number Keys Pick A Line", new = "2.1.117",
		  desc = "1 to 9 pick a line of the scroll while it shows, out of a fight." },
		{ type = "toggle", key = "motion", name = "NPC Talk Scroll", play = "unroll", new = "2.1.117",
		  desc = "The scroll unrolls beside the NPC, rolls for each page and seals a quest in wax. Off: it changes at once." },
	},
})

-- (2.1.117, the Design Standard; the user, 2026-12-08: "you keep insisting on Recreating the Artwork Chat GPT Creates
-- instead of just using the thing that he made for you") the scroll is ChatGPT's painting itself: the scroll whole
-- (its two rollers and its sheet, cut only where it has to grow), its plates, band, rules, frames, buttons, coin
-- piles and row icons -- cut from the masters by Tools/make_book_talk.py into Media/Talk, their numbers
-- Media/TalkBook.lua. Its pieces are drawn by the Book's own ways (Kit.BookHud, Kit.BookChat).
local TB = ns.TalkBookData
local BH, BC = Kit.BookHud, Kit.BookChat
local MEDIA = {
	talk = "Interface\\AddOns\\MelloUI_Oldschool\\Media\\Talk\\",
	face = "Interface\\AddOns\\MelloUI_Oldschool\\Media\\Tooltip\\",
}
BH.AddSheet(MEDIA.talk .. "parts", TB.sheet[1], TB.sheet[2], TB.parts)
-- ChatGPT's concepts measured (the sheet 300 units wide), in UI units from the scroll's left edge and its top
local L = {
	W = 300,
	-- rolled up (by what it is made of: Render.Material); a scroll no taller than SMALL changes without rolling
	ROLLED = 55, SMALL = 70,
	-- a page starts under the upper roller's ribbons and ends over the lower roller (Render.Material)
	PAD_T = 59, PAD_B = 61, TAIL_GAP = 3, BASE_GAP = 14,
	PAD_X = 26, PAD_R = 16,
	HAIR = 0.8, HAIR_A = 0.45,
	-- the name: its plate, the portrait in its ring, the rule, his words beside the portrait
	PLATE_X = 79, PLATE_W = 185, PLATE_PAD = 16, RULE_GAP = 4.2, RULE_W = 138.6,
	RING_X = 9.7, RING_Y = 18.1,
	WORDS_X = 91.5, WORDS_Y = 43, WORDS_OVER = 8, WORDS_GAP = 4, HEAD_B = 6,
	-- a section's plate and the line from it
	LAB_X = 17.7, LAB_PAD = 12, LAB_T = 13, LAB_B = 7, LAB_END = 281, LAB_TUCK = 2,
	-- a talk line; a line under the shop's list
	LINE = { X = 18.5, W = 266.3, H = 26.8, T = 20, B = 4, PAD = 6, BAND = 0.72, ICON = 18, ICON_X = 6.9, KEY_X = 29,
		KEY_W = 15, TEXT_X = 45.5, TEXT_X0 = 33, TEXT_R = 6 },
	FOOT = { X = 18.5, W = 266.3, H = 26.6, T = 3, B = 0, PAD = 6, BAND = 0.86, ICON = 25, ICON_X = 26.7, CAP = 16.6,
		CAP_X = 2, KEY_W = 16, TEXT_X = 62, TEXT_X0 = 62, TEXT_R = 4, DIV_X = 168.1, DIV_H = 15, PILE_X = 174,
		PILE = 15.6, COST_X = 203.5 },
	-- a quest's item; a vendor's ware
	ITEM = { X = 10.6, W = 276.4, H = 39.2, T = 0, B = 5, BAND = 1.17, STYLE = "item", FRAME_K = 1, FRAME_X = 21.6,
		NAME_X = 67.8, COUNT_R = 265, HAIR_X = 20, HAIR_R = 6 },
	WARE = { X = 12.9, W = 265.9, H = 27.7, T = 2, B = 4, BAND = 0.93, STYLE = "ware", FRAME_K = 0.707, FRAME_X = 10.9,
		NAME_X = 47.1, COUNT_R = 146, HAIR_X = 8, HAIR_R = 0, DIV_X = 154.7, DIV_H = 16, PILE_X = 161.5, PILE = 15.6,
		PRICE_X = 192.5, PRICE_R = 2,
		-- (the concept's list: six wares in sight, the rest scrolled by the wheel, a row a notch, or the brass bar; the
		-- brain's review, 2026-12-09: sixteen rows grew the scroll to seven tenths of the screen)
		ROWS = 6 },
	-- your coin (the shop), what a quest gives
	PURSE = { X = 79, H = 16, Y = 70, K = 0.92, PAD = 9, MIN = 50, GAP = 10, GAP2 = 5, PILE = 14 },
	GAIN = { H = 24, B = 8, PILE_X = 36, PILE = 22, TEXT_X = 76.9, DIV_X = 186.7, DIV_H = 17, XP_X = 199.6,
		XP_TEXT_X = 227.9, ALONE_X = 64 },
	-- the page's buttons
	BTN_T = 10, BTN_GAP = 19.8, BTN_TIGHT = 8, MAIN_MIN = 121, MAIN_PAD = 20, QUIET_MIN = 102, QUIET_PAD = 18,
	BTN_ROOM = 276, BTN_PAD_TIGHT = 12,
	-- the shop's gold rule and the scroll bar
	GOLD_X = 13.2, GOLD_W = 275, GOLD_T = 2, GOLD_B = 2, BAR_X = 280.4, BAR_X2 = 287, BAR_T = 2, BAR_B = 2,
	BAR_END = 9,
	-- the wax seal
	SEAL = 50, FL_GAP = 4, FL_TITLE = 18, FL_LINE = 15,
	-- the tag
	TAG_X = 12, TAG_GAP = 5, TAG_ICON = 18, TAG_LINE = 20, CAP_PAD = 8, CAP_MIN = 22, RISE = 7,
	-- the scroll's left edge right of the NPC's middle (his nameplate's: his name, over his head), its own middle
	-- that far under the name: beside his head. It opens up and down from there, so a long page stays on the screen
	-- (the user in the game, 2026-12-07: "its too far away from the NPC"; hung by its top at 100 units, a quest's
	-- page ran down under the action bars, its buttons out of reach). The rollers' caps reach out past that edge.
	-- (-30 until 2026-12-08: in the game the tag's roller lay across the end of a long name on the nameplate,
	-- "Master Smith Burninat|"; 16 lower it hangs under the name's line, whatever the name's length)
	OFF_X = 48, OFF_Y = -46,
	-- at home (no nameplate, or a pad): the middle of its left edge from the game screen's middle
	HOME_X = 150, HOME_Y = 40,
	MAX_H = 0.7,      -- of the game screen's height: a longer page scrolls
	EDGE_ROOM = 8,    -- the game keeps it this far inside the screen's edges (EDGE_SIDE: its rollers' caps)
	EDGE_SIDE = 28,
	WHEEL = 40,
}
-- its times (seconds), the sketch's
local T = {
	OUT = 0.11, ROLL = 0.19, OPEN = 0.40, RISE = 0.26, RISE_AT = 0.05, RISE_STEP = 0.036, RISE_ALL = 0.3,
	SHOW = 0.36, SHOW_FADE = 0.12, CLOSE_ROLL = 0.22, CLOSE_FADE = 0.19,
	DIM = 0.17, DIMMED = 0.07, SEAL = 0.32, FL_AT = 0.15, FL_STEP = 0.09, FL_RISE = 0.26, FL_OUT = 0.15,
	FL_ACCEPT = 1.05, FL_DONE = 2.0,
	PLUS = 0.85,      -- "+1" rising off a ware bought
	BOUGHT = 2,       -- a buy's coin leaves within this long, or it was not that buy's
	INFO = 0.1,       -- items' data arriving within this long of the first are read with it, in one read of the list
	SHUT = 0.5,       -- the game shuts its shop window within this long of Farewell, or it is shown again
	LINGER = 0.25,    -- a talk's end waits this long for the page that follows it
	READ = 0.15,      -- his reach is read this often while he is the soft target
	HOVER = 0.2,
	FACE = 0.1,       -- a text whose face the client has not read yet asks again this often, FACE_TRIES times a show
	FACE_TRIES = 20,
}
local FACES = { regular = MEDIA.face .. "Alegreya-Regular-LF.ttf", semi = MEDIA.face .. "Alegreya-SemiBold-LF.ttf",
	-- (the same face's italic, MelloUI's own file: the Book's italic, MelloUI_Book/BookQuestLog.lua)
	italic = "Interface\\AddOns\\MelloUI\\Media\\Fonts\\Alegreya\\Alegreya-Italic.ttf" }
-- a text's style: its face, its size, the room between its lines (the concepts' sizes, measured with the faces' own
-- files; the body about what the user took in the game, 2026-12-07: "the text is way too big", then "Looks better")
local STYLES = {
	title = { "semi", 19.5 }, title2 = { "semi", 15.5 },   -- (title2: a name too long for the plate)
	body = { "regular", 12, 2 }, label = { "semi", 13 }, label2 = { "semi", 11 }, plate = { "semi", 11.5 },
	gain = { "regular", 13 }, price = { "regular", 11.5 },
	row = { "regular", 12.5, 1.5 }, key = { "semi", 11.5 }, item = { "semi", 13.5 }, ware = { "semi", 12 },
	main = { "semi", 15 }, quiet = { "semi", 13.5 },
	tag = { "semi", 13 }, cap = { "semi", 10 }, seal = { "semi", 15 },
	-- a quest's own words -- what he tells you as he offers it, asks for it and rewards it -- in italic (the user in
	-- the game, 2026-12-07: "the quest description should be written in Italic font version"); the objectives, the
	-- labels and a talk's lines stay upright
	-- (a size up: the italic is the narrower, lighter cut, and at the body's own size it read as smaller text)
	story = { "italic", 13.5, 0.5 },
}
-- the inks by what the scroll's sheet is made of (QI.INK's keys); the plates and the gold band are paper on both
local INKS = {
	paper = { text = "text", title = "title", mark = "mark", rule = "rule", faded = "faded" },
	stone = { text = "plate", title = "plateTitle", mark = "plateLit", rule = "rule", faded = "plateFaint" },
}
-- the game's windows that stand down, and the events they no longer hear
local GAME = {
	{ "CustomGossipFrameManager", { "GOSSIP_SHOW", "GOSSIP_CLOSED" } },
	{ "QuestFrame", { "QUEST_GREETING", "QUEST_DETAIL", "QUEST_PROGRESS", "QUEST_COMPLETE", "QUEST_FINISHED",
		"QUEST_ITEM_UPDATE" } },
}
local EVENTS = { "GOSSIP_SHOW", "GOSSIP_CLOSED", "QUEST_GREETING", "QUEST_DETAIL", "QUEST_PROGRESS", "QUEST_COMPLETE",
	"QUEST_FINISHED", "QUEST_ITEM_UPDATE", "QUEST_ACCEPTED", "QUEST_TURNED_IN", "PLAYER_SOFT_INTERACT_CHANGED",
	"NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
	"PLAYER_ENTERING_WORLD", "UPDATE_BINDINGS", "MERCHANT_SHOW", "MERCHANT_CLOSED" }
-- heard only while the scroll shows a shop
local SHOP_EVENTS = { "MERCHANT_UPDATE", "PLAYER_MONEY" }
-- heard only while the shop's page lacks a ware whose item data the client has not loaded yet (a cold cache: right
-- after a /reload the game names a vendor's wares as the server answers, and only this event says one came)
local SHOP_INFO = "GET_ITEM_INFO_RECEIVED"
local SOFT_UNIT = "softinteract"
-- the cursor the game shows over an NPC -> the tag's mark (an icon of MelloUI's set; true: the speech glyph)
local CURSORS = { quest = "quest_mark", questrepeatable = "quest_mark", questturnin = "turnin_mark", buy = "svc_vendor",
	repair = "svc_repair", trainer = "svc_classtrainer", taxi = "svc_flight", innkeeper = "svc_inn", speak = true,
	interact = true }
-- a talk line's own picture (the game's, Interface\GossipFrame) -> an icon of MelloUI's set
local GOSSIP = { VendorGossipIcon = "svc_vendor", TrainerGossipIcon = "svc_classtrainer", TaxiGossipIcon = "svc_flight",
	BinderGossipIcon = "svc_inn", BankerGossipIcon = "svc_bank", BattleMasterGossipIcon = "svc_battlemaster",
	TabardGossipIcon = "svc_guild", PetitionGossipIcon = "svc_guild", HealerGossipIcon = "svc_spirit" }

local S = {
	mode = "hidden",     -- "hidden" | "tag" | "page": what the scroll shows
	source = nil,        -- "gossip" | "quest" | "merchant": the game's talk the page belongs to
	page = nil,          -- the page shown (or being rolled open)
	paper = true,        -- on paper (the bubbles' Parchment), else on stone
	plate = nil,         -- the nameplate the scroll hangs beside (nil: at home)
	guid = nil,          -- who the talk's NPC is (the game's id of him; nil where the game does not tell)
	dimmed = nil,        -- the game's interact icon made unseen under the tag
	units = {},          -- nameplate tokens shown now
	choice = nil,        -- the reward picked
	w = 0, h = 0,        -- the scroll's size as last set
	flourish = false,    -- the wax seal plays
	after = nil,         -- what waits for the seal's end
	endAt = nil,         -- a talk's end heard: the scroll rolls up then, unless a page follows
	stale = false,       -- a quest's items came while the scroll moved: its page is read again at the move's end
	preview = false,     -- the Animations page's Play shows a sample page
	holdsDue = false,    -- the game settings asked for in a fight: at its end
	stoodDown = false,   -- the game's windows no longer hear their events
	aside = false,       -- another addon runs the talk: this one does nothing
}
local V = {}             -- the scroll's frames and regions (made at the first tag or talk)
local X = { running = false }   -- the move that runs
-- the shop on the scroll: the game's shop window veiled under it (veil), the player's ask for that window this
-- visit (window), the buy that waits for its coin to leave (bought)
local Shop = { veil = {}, window = false, bought = {}, wares = {}, waiting = false, due = false, reads = 0 }
local taken = {}         -- [frame name][event] = true: an event this took from a game window
local watcher = CreateFrame("Frame")
local active = false

--------------------------------------------------------------------------------
-- Reads
--------------------------------------------------------------------------------
local function Call(fn, ...)
	if type(fn) ~= "function" then
		return nil
	end
	local ok, v = pcall(fn, ...)
	if not ok or Secret(v) then
		return nil
	end
	return v
end

local function Text(v)
	return Plain(v) or ""
end

local function Tr(text)
	local Lang = MelloUI.Lang
	return (Lang and Lang.T and Lang.T(text)) or text
end

-- the game's own word for a button, else MelloUI's
local function Word(global, fallback)
	local v = Plain(rawget(_G, global))
	return (v and v ~= "") and v or Tr(fallback)
end

local function Coins(amount)
	local api = C_CurrencyInfo and C_CurrencyInfo.GetCoinTextureString
	local s = (api and Call(api, amount)) or Call(rawget(_G, "GetCoinTextureString"), amount)
	return type(s) == "string" and s or tostring(amount)
end

local function PadOn()
	local G = rawget(MelloUI, "Gamepad")
	return (G and G.On and G.On()) and true or false
end

local function Ink(role)
	local c = QI.INK[(S.paper and INKS.paper or INKS.stone)[role]]
	return c[1], c[2], c[3]
end

--------------------------------------------------------------------------------
-- The game settings and the game's windows
--------------------------------------------------------------------------------
-- the soft target's nameplate (the place over him), held while the tag is wanted, the player's own given back when
-- not; out of a fight. The game's Interact Key (who is in reach) is the player's alone (the user, 2026-12-09: "MelloUI
-- keeps the Interact Button Enabled after the /reload, it should not"): off, the talk is the same and no tag shows
local function Holds()
	if MelloUI.InCombat() then
		S.holdsDue = true
		return
	end
	S.holdsDue = false
	local db = M.db
	if not db then
		return
	end
	local on = (M.isEnabled and active and db.tag) and true or false
	MelloUI:HoldCVar(db, "SoftTargetInteract", "savedSoftInteract", false)   -- (the value a test build kept, once)
	MelloUI:HoldCVar(db, "SoftTargetNameplateInteract", "savedSoftPlate", on, "1")
end

-- the game's talk and quest windows no longer hear their events (on), or hear them again
local function StandDown(on)
	for _, entry in ipairs(GAME) do
		local name, events = entry[1], entry[2]
		local frame = rawget(_G, name)
		if type(frame) == "table" and frame.UnregisterEvent and frame.IsEventRegistered then
			local mine = taken[name]
			if not mine then
				mine = {}
				taken[name] = mine
			end
			for _, event in ipairs(events) do
				if on then
					if Call(frame.IsEventRegistered, frame, event) == true then
						frame:UnregisterEvent(event)
						mine[event] = true
					end
				elseif mine[event] then
					mine[event] = nil
					pcall(frame.RegisterEvent, frame, event)
				end
			end
		end
	end
	S.stoodDown = on
end

-- another addon runs the talk already (the game's quest window had lost its events before this came): step aside
local function OthersRunIt()
	local frame = rawget(_G, "QuestFrame")
	if type(frame) ~= "table" or not frame.IsEventRegistered then
		return false
	end
	return Call(frame.IsEventRegistered, frame, "QUEST_DETAIL") == false
end

--------------------------------------------------------------------------------
-- The soft target: who is in reach, and his nameplate
--------------------------------------------------------------------------------
local Soft = { probe = nil, ids = nil }

local function PlateFor(unit)
	return C_NamePlate and Call(C_NamePlate.GetNamePlateForUnit, unit) or nil
end

-- a unit's nameplate, asked under its own token and under each shown nameplate's
local function PlateOf(unit)
	local plate = PlateFor(unit)
	if plate then
		return plate
	end
	for token in pairs(S.units) do
		if Call(UnitIsUnit, token, unit) == true then
			plate = PlateFor(token)
			if plate then
				return plate
			end
		end
	end
	return nil
end

function Soft.Ids()
	if Soft.ids then
		return Soft.ids
	end
	Soft.ids = {}
	if GetFileIDFromPath then
		for name in pairs(CURSORS) do
			for _, prefix in ipairs({ "", "Unable" }) do
				local path = "Interface\\Cursor\\" .. prefix .. name
				local id = Call(GetFileIDFromPath, path) or Call(GetFileIDFromPath, path .. ".blp")
				if id then
					Soft.ids[id] = prefix:lower() .. name
				end
			end
		end
	end
	return Soft.ids
end

-- the cursor's name -> the tag's mark (by the longest name it carries; nil: none this knows), and whether the game
-- refuses it now (its "Unable" cursor: out of reach)
function Soft.MarkOf(name)
	if type(name) ~= "string" then
		return nil, false
	end
	name = name:lower()
	local refused = name:find("unable", 1, true) ~= nil
	local best, bestLen
	for word, mark in pairs(CURSORS) do
		if name:find(word, 1, true) and (not bestLen or #word > bestLen) then
			best, bestLen = mark, #word
		end
	end
	return best, refused
end

-- a friendly NPC, alive, that is no player: one to talk to
function Soft.Talkable(unit)
	if Call(UnitExists, unit) ~= true or Call(UnitIsPlayer, unit) ~= false or Call(UnitIsDead, unit) ~= false then
		return false
	end
	return Call(UnitCanAttack, "player", unit) == false
end

-- the soft target's mark for the tag (an icon's name, or true for the speech glyph) while he is in reach, nil: no
-- tag (no one to talk to, or not in reach yet)
function Soft.Mark()
	if not Soft.Talkable(SOFT_UNIT) then
		return nil
	end
	if UnitIsInInteractRange and Call(UnitIsInInteractRange, SOFT_UNIT) == false then
		return nil
	end
	if not Soft.probe then
		Soft.probe = UIParent:CreateTexture(nil, "BACKGROUND")
		Soft.probe:Hide()
	end
	local probe = Soft.probe
	if not Call(rawget(_G, "SetUnitCursorTexture"), probe, SOFT_UNIT, nil, true) then
		return nil
	end
	local file = Call(probe.GetTexture, probe)
	if type(file) == "number" then
		file = Soft.Ids()[file]
	end
	local mark, refused = Soft.MarkOf(file)
	if mark == nil and probe.GetAtlas then
		local m, r = Soft.MarkOf(Call(probe.GetAtlas, probe))
		mark, refused = m, refused or r
	end
	if refused then
		return nil
	end
	if mark == nil and type(file) ~= "string" then
		mark = true   -- (a cursor this cannot name: a plain Talk)
	end
	return mark
end

-- the game's own interact icon on a nameplate, unseen while the tag stands there (hide: the plate), seen again
local function GameIcon(plate)
	local was = S.dimmed
	local soft = nil
	if plate then
		local frame = plate.UnitFrame
		soft = type(frame) == "table" and frame.SoftTargetFrame or nil
		if type(soft) ~= "table" or not soft.SetAlpha then
			soft = nil
		end
	end
	if was and was ~= soft then
		pcall(was.SetAlpha, was, 1)
	end
	S.dimmed = soft
	if soft then
		pcall(soft.SetAlpha, soft, 0)
	end
end

--------------------------------------------------------------------------------
-- The scroll's parts
--------------------------------------------------------------------------------
local Parts = {}

-- A text's face. The client answers false the first time it is asked for a font file it has not read this session
-- (MelloUI:SetFace), and the text then stays in the face of the game's font it was made on. The scroll asked once, as
-- a text was made, and never again (the user in the game, 2026-12-07: "its not in italic" -- every text of the scroll
-- stood in the game's own face, the quest's italic words too). A text that did not take its face is kept and asked
-- again: as a page is laid, and every T.FACE while the scroll shows (Render.FaceTry), the page laid again once one
-- holds (its lines change width and height)
Parts.bare = setmetatable({}, { __mode = "k" })   -- [text] = its style, while its face is not on it
Parts.tries = 0                                   -- the timed asks of this show

function Parts.Face(fs, style)
	local st = STYLES[style]
	local face, size = FACES[st[1]], st[2]
	local done = MelloUI:SetFace(fs, face, size, "")
	if not done then
		-- (the user's game, 2026-12-07: twenty asks over two seconds all refused, the files long known to the client --
		-- so not a file still to be read. Asked once more at the whole size beside it, in case the client takes no
		-- half point; the dump counts the texts that took their face this way: Parts.whole)
		local whole = math.floor(size + 0.5)
		if whole ~= size and MelloUI:SetFace(fs, face, whole, "") then
			done = true
			Parts.whole = (Parts.whole or 0) + 1
		end
	end
	if done then
		Parts.bare[fs] = nil
		return true
	end
	Parts.bare[fs] = style
	Parts.since = Parts.since or GetTime()   -- (the dump: how long ago the first refusal was)
	return false
end

-- (the dump) what the client answers when it is asked for `face`, on a text and a font object of the dump's own that
-- nothing shows: a text's own SetFont at a whole size and at half a point, a font object's SetFont, MelloUI:SetFace --
-- each its answer (or its error) and the face worn after it
function Parts.Asked(add, name, face)
	local test = Parts.test
	if not test then
		local make = rawget(_G, "CreateFont")
		test = { fs = V.ruler.frame:CreateFontString(nil, "BACKGROUND"),
			font = type(make) == "function" and make("MelloUITalkScrollAsk") or nil }
		Parts.test = test
	end
	local fs, font, base = test.fs, test.font, rawget(_G, "GameFontNormal")
	local function Worn(on)
		local path = Plain(Call(on.GetFont, on))
		return path and (path:match("[^\\/]+$") or path) or "none"
	end
	local function Said(ok, answer)
		return ok and tostring(answer) or ("error: " .. tostring(answer))
	end
	local function Fresh()
		if base then
			fs:SetFontObject(base)
		end
	end
	local parts = {}
	Fresh()
	parts[#parts + 1] = "text 13: " .. Said(pcall(fs.SetFont, fs, face, 13, "")) .. " > " .. Worn(fs)
	Fresh()
	parts[#parts + 1] = "text 12.5: " .. Said(pcall(fs.SetFont, fs, face, 12.5, "")) .. " > " .. Worn(fs)
	if font then
		parts[#parts + 1] = "font object 13: " .. Said(pcall(font.SetFont, font, face, 13, "")) .. " > " .. Worn(font)
	end
	Fresh()
	parts[#parts + 1] = "SetFace 13: " .. tostring(MelloUI:SetFace(fs, face, 13, "")) .. " > " .. Worn(fs)
	Fresh()
	parts[#parts + 1] = "SetFace 12.5: " .. tostring(MelloUI:SetFace(fs, face, 12.5, "")) .. " > " .. Worn(fs)
	add("  %s: %s", name, table.concat(parts, "  |  "))
end

-- every text still without its face asked again; -> whether one took it now
function Parts.Faces()
	local took = false
	for fs, style in pairs(Parts.bare) do
		took = Parts.Face(fs, style) or took
	end
	return took
end

function Parts.Text(parent, style, justify)
	local fs = parent:CreateFontString(nil, "OVERLAY")
	local base = rawget(_G, "ChatBubbleFont") or rawget(_G, "GameFontNormal")
	if base then
		fs:SetFontObject(base)
	end
	local st = STYLES[style]
	Parts.Face(fs, style)
	if st[3] then
		fs:SetSpacing(st[3])
	end
	fs:SetJustifyH(justify or "LEFT")
	fs:SetJustifyV("TOP")
	fs:SetShadowOffset(0, 0)
	fs:SetWordWrap(true)
	if fs.SetNonSpaceWrap then
		fs:SetNonSpaceWrap(true)
	end
	return fs
end

-- a text's height (width 0: its width on one line) on the ruler: a string of the same style that hangs on nothing,
-- so its measures always read
function Parts.Measure(style, text, width)
	local ruler = V.ruler
	local fs = ruler[style]
	if not fs then
		fs = Parts.Text(ruler.frame, style)
		ruler[style] = fs
	end
	fs:SetWidth(width or 0)
	fs:SetText(text or "")
	if not width or width == 0 then
		local w = Call(fs.GetUnboundedStringWidth or fs.GetStringWidth, fs)
		return Number(w) or (#(text or "") * STYLES[style][2] * 0.5)
	end
	local h = Number(Call(fs.GetStringHeight, fs))
	if not h or h <= 0 then
		h = STYLES[style][2] + (STYLES[style][3] or 0)
	end
	return h
end

-- the plates' and the gold band's inks: paper's, whatever the sheet is made of
function Parts.Ink(role)
	local c = QI.INK[INKS.paper[role]]
	return c[1], c[2], c[3]
end

-- a piece of the scroll's parts whole on a texture, `k` times its painted size; -> its width and height
function Parts.Whole(tex, name, k)
	k = k or 1
	BH.Whole(tex, name)
	local w, h = BH.Size(name)
	tex:SetSize(w * k, h * k)
	return w * k, h * k
end

-- a piece's painted depth, `k` times (a plate or the band laid in three at it: BH.LayThree)
function Parts.Deep(name, k)
	local _, h = BH.Size(name)
	return h * (k or 1)
end

-- a thin line of ink: between two rows, from a section's plate, between a name and its price (upright)
function Parts.Hair(parent, upright)
	local t = parent:CreateTexture(nil, "ARTWORK")
	-- (never thinner than one pixel of the screen: a thinner line comes and goes with where it falls)
	local Icons = MelloUI.Icons
	local ppu = Icons and Icons.PixelsPerUnit and Number(Icons.PixelsPerUnit(t)) or 1
	local thick = math.max(L.HAIR, 1 / math.max(ppu, 0.1))
	if upright then
		t:SetWidth(thick)
	else
		t:SetHeight(thick)
	end
	return t
end

function Parts.HairInk(t)
	local r, g, b = Ink("faded")
	t:SetColorTexture(r, g, b, L.HAIR_A)
end

-- A mark: one of ChatGPT's framed icons of the parts sheet (BH.Icon, "talk_<name>"; the user, 2026-12-08: "dont ever
-- use icons that are not generated by ChatGPT"), for the names the tag and the pages carry -- MelloUI's icon names
-- from before (the cursor's and the talk line's tables) and `true`, a line that is only words
Parts.MARKS = { quest_mark = "quest", turnin_mark = "turnin", svc_vendor = "vendor", svc_repair = "repair",
	svc_classtrainer = "trainer", svc_flight = "flight", svc_inn = "inn", svc_bank = "bank",
	svc_battlemaster = "battle", svc_guild = "guild", svc_spirit = "spirit", coins = "coins", way = "farewell" }

function Parts.Mark(parent, size)
	local m = { icon = parent:CreateTexture(nil, "ARTWORK", nil, 2), size = size }
	m.icon:SetSize(size, size)
	return m
end

-- glyph: which of the wordless lines it is ("way": Farewell)
function Parts.SetMark(m, mark, faded, glyph)
	local name
	if mark == true then
		name = Parts.MARKS[glyph or ""] or "speech"
	elseif type(mark) == "string" then
		name = Parts.MARKS[mark]
	end
	local on = name ~= nil and BH.Icon(m.icon, "talk_" .. name, m.size) or false
	m.icon:SetShown(on)
	if on then
		m.icon:SetDesaturated(faded and true or false)
		m.icon:SetAlpha(faded and 0.75 or 1)
	end
	return on
end

-- Coin in the game's own words ("12 Silver 50 Copper"; short: in its letters, "12s 50c"), and the pile that stands
-- for it by its largest coin (ChatGPT's three piles)
Parts.COINS = { { 10000, "GOLD_AMOUNT", "GOLD_AMOUNT_SYMBOL", "%d Gold", "g" },
	{ 100, "SILVER_AMOUNT", "SILVER_AMOUNT_SYMBOL", "%d Silver", "s" },
	{ 1, "COPPER_AMOUNT", "COPPER_AMOUNT_SYMBOL", "%d Copper", "c" } }

function Parts.Words(amount, short)
	local rest = math.max(math.floor((Number(amount) or 0) + 0.5), 0)
	local out = nil
	for i, coin in ipairs(Parts.COINS) do
		local n = math.floor(rest / coin[1])
		rest = rest - n * coin[1]
		if n > 0 or (i == 3 and not out) then
			local piece
			if short then
				piece = n .. (Plain(rawget(_G, coin[3])) or coin[5])
			else
				local ok, said = pcall(string.format, Plain(rawget(_G, coin[2])) or coin[4], n)
				piece = ok and said or coin[4]:format(n)
			end
			out = out and (out .. " " .. piece) or piece
		end
	end
	return out
end

function Parts.Pile(amount)
	amount = Number(amount) or 0
	return amount >= 10000 and "talk_coins_gold" or (amount >= 100 and "talk_coins_silver" or "talk_coins_copper")
end

-- the pile for `amount` on a texture, `deep` units deep; -> its width
function Parts.PileOn(tex, amount, deep)
	local name = Parts.Pile(amount)
	return (Parts.Whole(tex, name, deep / Parts.Deep(name)))
end

-- coin as words of a style that fit `width`: in the game's words, else in its letters (short: in letters outright)
function Parts.Coin(style, amount, width, short)
	if short then
		return Parts.Words(amount, true)
	end
	local words = Parts.Words(amount)
	if width and Parts.Measure(style, words, 0) > width then
		words = Parts.Words(amount, true)
	end
	return words
end

-- the key's cap (the tag): ChatGPT's small plate, the key's name on it in ink
function Parts.Cap(parent)
	local cap = CreateFrame("Frame", nil, parent)
	local h = Parts.Deep("talk_coinplate")
	cap:SetHeight(h)
	cap.art = BH.NewThree(cap, "BACKGROUND", 0)
	BH.LayThree(cap.art, "talk_coinplate", cap, h)
	cap.text = Parts.Text(cap, "cap", "CENTER")
	cap.text:SetWordWrap(false)
	cap.text:SetPoint("CENTER", cap, "CENTER", 0, 0)
	cap.text:SetTextColor(Parts.Ink("title"))
	return cap
end

-- A button: ChatGPT's painted plate in three (its ends whole) for each of its states -- kind "main" the crimson
-- one (at rest, lit, held, off), "quiet" the dark one (at rest, lit, held). Its size is this file's own (b.w, b.h:
-- beside a nameplate nothing is read back).
--   Parts.Button(parent, kind, style, onClick) -> b     b:SetText(text) as any button
--   Parts.ButtonSize(b, w, h)                           Parts.ButtonOn(b, on): it can be pressed, or stands off
do
	local function Look(b)
		local name = b.kind == "main" and "talk_main" or "talk_quiet"
		if not b.on then
			name = b.kind == "main" and "talk_main_off" or name
		elseif b.down then
			name = name .. "_down"
		elseif b.hot then
			name = name .. "_lit"
		end
		BH.LayThree(b.art, name, b, b.h or Parts.Deep(name))
		local ink = QI.INK[(not b.on) and "plateFaint" or (b.kind == "main" and "plateTitle" or "plate")]
		b.label:SetTextColor(ink[1], ink[2], ink[3])
		local alpha = (b.on or b.kind == "main") and 1 or 0.5
		for i = 1, 3 do
			b.art[i]:SetAlpha(alpha)
		end
	end
	local function Enter(b)
		b.hot = true
		Look(b)
	end
	local function Leave(b)
		b.hot, b.down = false, false
		Look(b)
	end
	local function Down(b)
		b.down = true
		Look(b)
	end
	local function Up(b)
		b.down = false
		Look(b)
	end
	local function Clicked(b)
		MelloUI:PlayUISound("menu_button")
		if b.onClick then
			b.onClick(b)
		end
	end

	function Parts.Button(parent, kind, style, onClick)
		local b = CreateFrame("Button", nil, parent)
		b.kind, b.onClick, b.hot, b.down, b.on = kind, onClick, false, false, true
		b.art = BH.NewThree(b, "BACKGROUND", 0)
		b.label = Parts.Text(b, style, "CENTER")
		b.label:SetWordWrap(false)
		b.label:SetJustifyV("MIDDLE")
		b:SetFontString(b.label)
		b.label:ClearAllPoints()
		b.label:SetPoint("CENTER", b, "CENTER", 0, 0)
		Perf.SetScript(b, "OnEnter", Enter)
		Perf.SetScript(b, "OnLeave", Leave)
		Perf.SetScript(b, "OnMouseDown", Down)
		Perf.SetScript(b, "OnMouseUp", Up)
		Perf.SetScript(b, "OnClick", Clicked)
		return b
	end

	function Parts.ButtonSize(b, w, h)
		b.w, b.h = w, h
		b:SetSize(w, h)
		Look(b)
	end

	function Parts.ButtonOn(b, on)
		on = on and true or false
		b.on = on
		if not on then
			b.down = false
		end
		b:SetEnabled(on)
		Look(b)
	end
end

--------------------------------------------------------------------------------
-- Laying a page: every part at this file's own numbers (nothing read back)
--------------------------------------------------------------------------------
local Lay = { els = {}, n = 0, y = 0, parent = nil, pools = {}, used = {} }

-- the next part of a kind (made when the pool runs out)
function Lay.Take(kind, make)
	local pool = Lay.pools[kind]
	if not pool then
		pool = {}
		Lay.pools[kind] = pool
	end
	local n = (Lay.used[kind] or 0) + 1
	Lay.used[kind] = n
	local part = pool[n]
	if not part then
		part = make()
		pool[n] = part
	end
	return part
end

function Lay.Reset()
	for kind, pool in pairs(Lay.pools) do
		for i = 1, Lay.used[kind] or 0 do
			pool[i]:Hide()
		end
		Lay.used[kind] = 0
	end
	Lay.n, Lay.y = 0, 0
end

-- a part put at the cursor (x from the parent's left, `gap` under what came before), `h` tall
function Lay.Put(part, x, h, gap)
	Lay.y = Lay.y + (gap or 0)
	local n = Lay.n + 1
	Lay.n = n
	local e = Lay.els[n]
	if not e then
		e = {}
		Lay.els[n] = e
	end
	e.part, e.x, e.y, e.parent, e.k = part, x, Lay.y, Lay.parent, nil
	part:ClearAllPoints()
	part:SetPoint("TOPLEFT", Lay.parent, "TOPLEFT", x, -Lay.y)
	part:SetAlpha(1)
	part:Show()
	Lay.y = Lay.y + h
	return part
end

-- every laid part at its share `k` of its way in (0: under its place and unseen; 1: in place)
function Lay.Rise(e, k)
	if e.k ~= k then
		e.k = k
		e.part:SetPoint("TOPLEFT", e.parent, "TOPLEFT", e.x, -e.y - L.RISE * (1 - k))
		e.part:SetAlpha(k)
	end
end

local COL_X, COL_W = L.PAD_X, L.W - L.PAD_X - L.PAD_R
local Rows = {}      -- the line buttons shown, in order (the number keys pick them)
local Buttons = {}   -- the page's buttons shown, in order
local Line = {}      -- a line button's making and look

local Click   -- (below: what a line or a button does)

-- a part's pool by where it is laid: the shop's head (in sight while its list scrolls) has its own
local function Pool(kind)
	return Lay.parent == V.head and ("head " .. kind) or kind
end

local function Row_OnEnter(self)
	self.hot = true
	Line.Look(self)
	-- (a line whose words do not say all a click does: its words, then the hint in italic, W.ShowTooltip's sixth)
	if self.hint and W and W.ShowTooltip then
		W.ShowTooltip(self, self.text:GetText() or "", nil, nil, "ANCHOR_RIGHT", self.hint)
	end
end
local function Row_OnLeave(self)
	self.hot = false
	Line.Look(self)
	if self.hint and GameTooltip and GameTooltip:IsOwned(self) then
		GameTooltip:Hide()
	end
end
local function Row_OnClick(self)
	Click(self.act, self.id)
end

-- a line under the pointer: ChatGPT's gold band coming in under it, its words on it in the paper's ink
local function LineStep(row, share)
	local from = row.bandFrom or 0
	local now = from + ((row.hot and 1 or 0) - from) * share
	row.bandNow = now
	for i = 1, 3 do
		row.band[i]:SetAlpha(now)
	end
end

function Line.Look(row)
	if row.hot then
		row.text:SetTextColor(Parts.Ink("title"))
	else
		row.text:SetTextColor(Ink(row.faded and "faded" or "text"))
	end
	if row.foot then
		-- (its number on the dark cap)
		local ink = QI.INK.plateTitle
		row.key:SetTextColor(ink[1], ink[2], ink[3])
		if row.hot then
			row.cost:SetTextColor(Parts.Ink("title"))
		else
			row.cost:SetTextColor(Ink(row.faded and "faded" or "title"))
		end
		Parts.HairInk(row.div)
	elseif row.hot then
		row.key:SetTextColor(Parts.Ink("text"))
	else
		row.key:SetTextColor(Ink("faded"))
	end
	Parts.HairInk(row.hair)
	row.bandFrom = row.bandNow or 0
	local to = row.hot and 1 or 0
	if (M.db and M.db.motion == false) or math.abs(to - row.bandFrom) < 0.02 then
		Anim:Stop(row, "drive")
		LineStep(row, 1)
	else
		Anim:Drive(row, LineStep, T.HOVER, "outCubic")
	end
end

-- foot: a line under the shop's list -- its number on a key cap, a bigger icon, what it costs at the right
function Line.Make(parent, foot)
	local G = foot and L.FOOT or L.LINE
	local row = CreateFrame("Button", nil, parent or V.body)
	row.foot = foot and true or false
	row.band = BH.NewThree(row, "BACKGROUND", 1)
	row.hair = Parts.Hair(row)
	row.hair:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, 0)
	row.hair:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", 0, 0)
	row.mark = Parts.Mark(row, G.ICON)
	row.text = Parts.Text(row, "row")
	row.key = Parts.Text(row, "key", "CENTER")
	row.key:SetWordWrap(false)
	row.key:SetWidth(G.KEY_W)
	if foot then
		row.cap = row:CreateTexture(nil, "ARTWORK", nil, 1)
		Parts.Whole(row.cap, "talk_cap", G.CAP / Parts.Deep("talk_cap"))
		row.cap:SetPoint("LEFT", row, "LEFT", G.CAP_X, 0)
		row.key:SetPoint("CENTER", row.cap, "CENTER", 0, 0)
		row.mark.icon:SetPoint("LEFT", row, "LEFT", G.ICON_X, 0)
		row.div = Parts.Hair(row, true)
		row.div:SetHeight(G.DIV_H)
		row.div:SetPoint("CENTER", row, "LEFT", G.DIV_X, 0)
		row.pile = row:CreateTexture(nil, "ARTWORK")
		row.pile:SetPoint("LEFT", row, "LEFT", G.PILE_X, 0)
		row.cost = Parts.Text(row, "price")
		row.cost:SetWordWrap(false)
		row.cost:SetJustifyV("MIDDLE")
		row.cost:SetPoint("LEFT", row, "LEFT", G.COST_X, 0)
	else
		row.mark.icon:SetPoint("TOPLEFT", row, "TOPLEFT", G.ICON_X, -(G.H - G.ICON) / 2)
		row.key:SetPoint("TOPLEFT", row, "TOPLEFT", G.KEY_X, -(G.H - STYLES.key[2]) / 2)
	end
	Perf.SetScript(row, "OnEnter", Row_OnEnter)
	Perf.SetScript(row, "OnLeave", Row_OnLeave)
	Perf.SetScript(row, "OnClick", Row_OnClick)
	return row
end

-- a reward or a needed item: its picture in ChatGPT's frame, its name in its quality's colour, how many
local Items = {}

local function Item_OnEnter(self)
	if GameTooltip and self.kind then
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		if not pcall(GameTooltip.SetQuestItem, GameTooltip, self.kind, self.id) then
			GameTooltip:Hide()
		end
	end
	self.hot = true
	Items.Look(self)
end
local function Item_OnLeave(self)
	if GameTooltip then
		GameTooltip:Hide()
	end
	self.hot = false
	Items.Look(self)
end
local function Item_OnClick(self)
	if IsModifiedClick and Call(IsModifiedClick) == true and GetQuestItemLink and HandleModifiedItemClick then
		local link = Call(GetQuestItemLink, self.kind, self.id)
		if link then
			HandleModifiedItemClick(link)
			return
		end
	end
	if self.kind == "choice" and S.page and S.page.kind == "reward" then
		Click("pick", self.id)
	end
end

-- A name's ink: red for what you cannot use, its quality's colour (uncommon and better: the game's own, on paper
-- and on the gold band that hue as an ink, QI.NameInkOf), else the page's; faded: a ware out of your reach
function Items.NameInk(item, onBand, faded)
	local paper = onBand or S.paper
	local r, g, b
	if faded then
		if paper then
			r, g, b = Parts.Ink("faded")
		else
			r, g, b = Ink("faded")
		end
	elseif item.usable == false then
		if paper then
			r, g, b = Parts.Ink("mark")
		else
			r, g, b = Ink("mark")
		end
	elseif item.qr then
		if paper then
			r, g, b = QI.NameInkOf(item.qr, item.qg, item.qb)
		else
			r, g, b = item.qr, item.qg, item.qb
		end
	elseif paper then
		r, g, b = Parts.Ink("title")
	else
		r, g, b = Ink("title")
	end
	item.name:SetTextColor(r, g, b)
	item.count:SetTextColor(r, g, b)
end

-- the picked reward on the gold band (one you may pick: the band faint under the pointer)
function Items.Look(item)
	local picked = item.kind == "choice" and S.choice == item.id
	local may = item.hot and item.kind == "choice" and S.page ~= nil and S.page.kind == "reward"
	local lit = picked or may or false
	BH.ShowThree(item.band, lit)
	for i = 1, 3 do
		item.band[i]:SetAlpha(picked and 1 or 0.6)
	end
	Items.NameInk(item, lit)
	Parts.HairInk(item.hair)
end

-- G: its measures (L.ITEM a quest's item, L.WARE a vendor's ware)
function Items.Make(G)
	G = G or L.ITEM
	local item = CreateFrame("Button", nil, V.body)
	item:SetSize(G.W, G.H)
	item.band = BH.NewThree(item, "BACKGROUND", 1)
	BH.LayThree(item.band, "talk_band", item, Parts.Deep("talk_band", G.BAND))
	BH.ShowThree(item.band, false)
	item.hair = Parts.Hair(item)
	item.hair:SetPoint("BOTTOMLEFT", item, "BOTTOMLEFT", G.HAIR_X, 0)
	item.hair:SetPoint("BOTTOMRIGHT", item, "BOTTOMRIGHT", -G.HAIR_R, 0)
	item.frame = item:CreateTexture(nil, "ARTWORK", nil, 1)
	local across = Parts.Whole(item.frame, "talk_frame", G.FRAME_K)
	item.frame:SetPoint("LEFT", item, "LEFT", G.FRAME_X, 0)
	-- (the picture in the frame's dark inside: TB.open, the rim's share of the piece a side)
	item.icon = item:CreateTexture(nil, "ARTWORK", nil, 2)
	item.icon:SetSize(across * (1 - 2 * TB.open.frame), across * (1 - 2 * TB.open.frame))
	item.icon:SetPoint("CENTER", item.frame, "CENTER", 0, 0)
	item.name = Parts.Text(item, G.STYLE)
	item.name:SetJustifyV("MIDDLE")
	if item.name.SetMaxLines then
		item.name:SetMaxLines(2)
	end
	item.name:SetPoint("LEFT", item, "LEFT", G.NAME_X, 0)
	item.count = Parts.Text(item, G.STYLE, "RIGHT")
	item.count:SetWordWrap(false)
	item.count:SetJustifyV("MIDDLE")
	item.count:SetPoint("RIGHT", item, "LEFT", G.COUNT_R, 0)
	Perf.SetScript(item, "OnEnter", Item_OnEnter)
	Perf.SetScript(item, "OnLeave", Item_OnLeave)
	Perf.SetScript(item, "OnClick", Item_OnClick)
	return item
end

-- an item's quality: its colour for its name (the game's own colours; common and poor: none, the page's ink)
function Items.Quality(item, quality)
	item.qr, item.qg, item.qb = nil, nil, nil
	local api = C_Item and C_Item.GetItemQualityColor or rawget(_G, "GetItemQualityColor")
	if quality and quality >= 2 and api then
		local ok, qr, qg, qb = pcall(api, quality)
		if ok and Number(qr) and Number(qg) and Number(qb) then
			item.qr, item.qg, item.qb = qr, qg, qb
		end
	end
end

function Items.Picture(item, texture)
	if texture then
		item.icon:SetTexture(texture)
		item.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	else
		item.icon:SetTexture(nil)
	end
end

-- a vendor's ware: an item's row with its price at the right; a click buys it (the game's right click)
local Ware = {}

local function Ware_OnEnter(self)
	if GameTooltip and self.index then
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		if not pcall(GameTooltip.SetMerchantItem, GameTooltip, self.index) then
			GameTooltip:Hide()
		end
	end
	self.hot = true
	Ware.Look(self)
end
local function Ware_OnLeave(self)
	if GameTooltip then
		GameTooltip:Hide()
	end
	self.hot = false
	Ware.Look(self)
end
local function Ware_OnClick(self)
	Click("buy", self.index)
end

-- under the pointer on the gold band; sold out: dim; out of your reach: faded, its price in red ink
function Ware.Look(row)
	local hot = row.hot or false
	BH.ShowThree(row.band, hot)
	local dim = row.out and 0.5 or 1
	row.icon:SetAlpha(dim)
	row.frame:SetAlpha(dim)
	row.name:SetAlpha(dim)
	Items.NameInk(row, hot, row.poor)
	local ink = (hot or S.paper) and Parts.Ink or Ink
	if row.out then
		row.price:SetTextColor(ink("faded"))
	elseif row.poor then
		row.price:SetTextColor(ink("mark"))
	else
		row.price:SetTextColor(ink("title"))
	end
	Parts.HairInk(row.hair)
	Parts.HairInk(row.div)
end

function Ware.Make()
	local G = L.WARE
	local row = Items.Make(G)
	-- (one line a ware, as the concept writes them: a name too long for it cut with "...", the whole name in the
	-- ware's tooltip; the brain's review, 2026-12-09: two cramped lines in a smaller size)
	row.name:SetWordWrap(false)
	if row.name.SetMaxLines then
		row.name:SetMaxLines(1)
	end
	row.div = Parts.Hair(row, true)
	row.div:SetHeight(G.DIV_H)
	row.div:SetPoint("CENTER", row, "LEFT", G.DIV_X, 0)
	row.pile = row:CreateTexture(nil, "ARTWORK")
	row.pile:SetPoint("LEFT", row, "LEFT", G.PILE_X, 0)
	row.price = Parts.Text(row, "price")
	row.price:SetWordWrap(false)
	row.price:SetJustifyV("MIDDLE")
	row.price:SetPoint("LEFT", row, "LEFT", G.PRICE_X, 0)
	row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	Perf.SetScript(row, "OnEnter", Ware_OnEnter)
	Perf.SetScript(row, "OnLeave", Ware_OnLeave)
	Perf.SetScript(row, "OnClick", Ware_OnClick)
	return row
end

local function Button_OnClick(self)
	Click(self.act, self.id)
end

local function MainButton()
	return Parts.Button(V.foot, "main", "main", Button_OnClick)
end

local function QuietButton()
	return Parts.Button(V.foot, "quiet", "quiet", Button_OnClick)
end

-- the page's texts by kind
local function MakeText(style, parent)
	return function()
		return Parts.Text(parent or V.body, style)
	end
end

local function PutText(style, text, role, gap, x, width)
	local fs = Lay.Take(Pool(style), MakeText(style, Lay.parent))
	width = width or COL_W
	fs:SetWidth(width)
	fs:SetText(text)
	fs:SetTextColor(Ink(role or "text"))
	Lay.Put(fs, x or COL_X, Parts.Measure(style, text, width), gap)
	return fs
end

-- a section's name on ChatGPT's small plate, a thin line running from it
local function PutLabel(text)
	local parent = Lay.parent
	local lab = Lay.Take(Pool("label"), function()
		local f = CreateFrame("Frame", nil, parent)
		f.box = CreateFrame("Frame", nil, f)
		f.box:SetPoint("LEFT", f, "LEFT", 0, 0)
		f.plate = BH.NewThree(f.box, "ARTWORK", 0)
		f.text = Parts.Text(f.box, "label", "CENTER")
		f.text:SetPoint("CENTER", f.box, "CENTER", 0, 0)
		f.small = Parts.Text(f.box, "label2", "CENTER")
		f.small:SetPoint("CENTER", f.box, "CENTER", 0, 0)
		f.hair = Parts.Hair(f)
		f.hair:SetPoint("LEFT", f.box, "RIGHT", -L.LAB_TUCK, 0)
		f.hair:SetPoint("RIGHT", f, "RIGHT", 0, 0)
		return f
	end)
	-- (the game's own words for it, some of them long: "You will be able to choose one of these rewards" goes a
	-- size down, then onto two lines of a deeper plate)
	text = text:gsub(":%s*$", "")
	local room = L.LAB_END - L.LAB_X - 2 * L.LAB_PAD
	local fs, other, style = lab.text, lab.small, "label"
	local w = Parts.Measure(style, text, 0)
	local h = Parts.Deep("talk_label")
	if w > room then
		fs, other, style = lab.small, lab.text, "label2"
		w = Parts.Measure(style, text, 0)
		if w > room then
			h = h + math.max(Parts.Measure(style, text, room) - STYLES[style][2], 0)
			w = room
		end
	end
	other:Hide()
	fs:Show()
	fs:SetWidth(w + 1)
	fs:SetText(text)
	fs:SetTextColor(Parts.Ink("title"))
	lab.box:SetSize(w + 2 * L.LAB_PAD, h)
	BH.LayThree(lab.plate, "talk_label", lab.box, h)
	lab:SetSize(L.LAB_END - L.LAB_X, h)
	Parts.HairInk(lab.hair)
	Lay.Put(lab, L.LAB_X, h, L.LAB_T)
	Lay.y = Lay.y + L.LAB_B
end

-- The page's head: the name on ChatGPT's plate, the rule under it, the NPC's portrait in the ring (the page's icon
-- there when no one stands before you). -> how far down the ring ends; the cursor is left where his words begin,
-- beside the ring.
local function PutTitle(page)
	local parent = Lay.parent
	local t = Lay.Take(Pool("title"), function()
		local f = CreateFrame("Frame", nil, parent)
		f.box = CreateFrame("Frame", nil, f)
		f.plate = BH.NewThree(f.box, "ARTWORK", 0)
		f.text = Parts.Text(f.box, "title", "CENTER")
		f.text:SetJustifyV("MIDDLE")
		f.text:SetPoint("CENTER", f.box, "CENTER", 0, 0)
		f.small = Parts.Text(f.box, "title2", "CENTER")
		f.small:SetJustifyV("MIDDLE")
		f.small:SetPoint("CENTER", f.box, "CENTER", 0, 0)
		f.ring = f:CreateTexture(nil, "ARTWORK", nil, 2)
		local across = Parts.Whole(f.ring, "talk_ring")
		f.ring:SetPoint("TOPLEFT", f, "TOPLEFT", L.RING_X, -L.RING_Y)
		f.face = f:CreateTexture(nil, "ARTWORK", nil, 0)
		f.face:SetSize(across * (1 - 2 * TB.open.ring), across * (1 - 2 * TB.open.ring))
		f.face:SetPoint("CENTER", f.ring, "CENTER", 0, 0)
		if f.CreateMaskTexture then
			f.mask = f:CreateMaskTexture()
			f.mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE",
				"CLAMPTOBLACKADDITIVE")
			f.mask:SetAllPoints(f.face)
			f.face:AddMaskTexture(f.mask)
		end
		f.mark = Parts.Mark(f, across * 0.5)
		f.mark.icon:SetPoint("CENTER", f.ring, "CENTER", 0, 0)
		f.rule = f:CreateTexture(nil, "ARTWORK")
		f.ringH = L.RING_Y + across
		f:SetSize(L.W, f.ringH)
		return f
	end)
	-- the name: a long one a size down, a longer one on two lines of a deeper plate
	local text = page.title
	local room = L.PLATE_W - 2 * L.PLATE_PAD
	local fs, other, style = t.text, t.small, "title"
	local natural = Parts.Deep("talk_plate")
	local plateH, wrap = natural, false
	if Parts.Measure(style, text, 0) > room then
		fs, other, style = t.small, t.text, "title2"
		if Parts.Measure(style, text, 0) > room then
			wrap = true
			plateH = plateH + math.max(Parts.Measure(style, text, room) - STYLES[style][2], 0)
		end
	end
	other:Hide()
	fs:Show()
	fs:SetWidth(room)
	fs:SetWordWrap(wrap)
	fs:SetText(text)
	fs:SetTextColor(Parts.Ink("title"))
	t.box:ClearAllPoints()
	t.box:SetPoint("TOPLEFT", t, "TOPLEFT", L.PLATE_X, 0)
	t.box:SetSize(L.PLATE_W, plateH)
	BH.LayThree(t.plate, "talk_plate", t.box, plateH)
	-- the rule: the dark one on paper, the gold one on the dark sheet
	local rule = S.paper and "talk_rule" or "talk_goldrule"
	Parts.Whole(t.rule, rule, L.RULE_W / BH.Size(rule))
	t.rule:ClearAllPoints()
	t.rule:SetPoint("TOP", t.box, "BOTTOM", 0, -L.RULE_GAP)
	-- the portrait
	local unit = page.unit or "npc"
	local face = false
	if type(SetPortraitTexture) == "function" and Call(UnitExists, unit) == true then
		face = pcall(SetPortraitTexture, t.face, unit)
	end
	t.face:SetShown(face)
	if face then
		t.mark.icon:Hide()
	else
		Parts.SetMark(t.mark, page.mark or true)
	end
	local top = Lay.y
	Lay.Put(t, 0, 0)
	Lay.y = top + L.WORDS_Y + (plateH - natural)
	return top + t.ringH
end

local function FootLine()
	return Line.Make(V.foot, true)
end

local function TalkLine()
	return Line.Make(V.body, false)
end

-- foot: a line under the shop's list, in sight while the list scrolls
local function PutRow(r, index, first, foot)
	local G = foot and L.FOOT or L.LINE
	local row = Lay.Take(foot and "footrow" or "row", foot and FootLine or TalkLine)
	local keys = (M.db and M.db.keys ~= false and not PadOn() and index <= 9) and true or false
	local w = G.W
	local textX = keys and G.TEXT_X or G.TEXT_X0
	local textW = ((foot and r.cost) and (G.DIV_X - 6) or (w - G.TEXT_R)) - textX
	row.act, row.id, row.faded, row.w, row.hot, row.hint = r.act, r.id, r.faded, w, false, r.hint
	row.bandNow, row.bandFrom = 0, 0
	Parts.SetMark(row.mark, r.mark, r.faded, r.glyph)
	row.text:SetWidth(textW)
	row.text:SetText(r.text)
	row.key:SetText(keys and tostring(index) or "")
	row.key:SetShown(keys)
	local textH = Parts.Measure("row", r.text, textW)
	local h = math.max(textH + 2 * G.PAD, G.H)
	row.text:ClearAllPoints()
	row.text:SetPoint("TOPLEFT", row, "TOPLEFT", textX, -(h - textH) / 2)
	if foot then
		row.cap:SetShown(keys)
		local cost = r.cost
		row.div:SetShown(cost ~= nil)
		row.pile:SetShown(cost ~= nil)
		row.cost:SetShown(cost ~= nil)
		if cost then
			Parts.PileOn(row.pile, cost, G.PILE)
			row.cost:SetText(Parts.Coin("price", cost, w - G.COST_X, Lay.short))
		end
	end
	row:SetSize(w, h)
	BH.LayThree(row.band, "talk_band", row, Parts.Deep("talk_band", G.BAND) + (h - G.H))
	Line.Look(row)
	Lay.Put(row, G.X, h, first and G.T or 0)
	Rows[#Rows + 1] = row
end

local function ItemRow()
	return Items.Make(L.ITEM)
end

-- last: no line under it
local function PutItem(it, first, last)
	local G = L.ITEM
	local item = Lay.Take("item", ItemRow)
	item.kind, item.id, item.usable, item.hot = it.kind, it.id, it.usable, false
	Items.Picture(item, it.texture)
	Items.Quality(item, it.quality)
	-- how many: of a needed item what you carry of it too ("5 / 8")
	local count = nil
	if it.have and it.count then
		count = it.have .. " / " .. it.count
	elseif it.count and it.count > 1 then
		count = "\195\151" .. it.count
	end
	item.count:SetText(count or "")
	item.name:SetWidth(G.COUNT_R - G.NAME_X - (count and (Parts.Measure(G.STYLE, count, 0) + 10) or 0))
	item.name:SetText(it.name)
	item.hair:SetShown(not last)
	Items.Look(item)
	Lay.Put(item, G.X, G.H, first and G.T or 0)
end

-- the shop's coin line: "Your coin" on its small plate, the pile, the coin in words
local function PutPurse(money)
	local G = L.PURSE
	local parent = Lay.parent
	local purse = Lay.Take(Pool("purse"), function()
		local f = CreateFrame("Frame", nil, parent)
		f:SetSize(L.W - G.X, G.H)
		f.box = CreateFrame("Frame", nil, f)
		f.box:SetPoint("LEFT", f, "LEFT", 0, 0)
		f.plate = BH.NewThree(f.box, "ARTWORK", 0)
		f.label = Parts.Text(f.box, "plate", "CENTER")
		f.label:SetWordWrap(false)
		f.label:SetPoint("CENTER", f.box, "CENTER", 0, 0)
		f.pile = f:CreateTexture(nil, "ARTWORK")
		f.pile:SetPoint("LEFT", f.box, "RIGHT", G.GAP, 0)
		f.coins = Parts.Text(f, "price")
		f.coins:SetWordWrap(false)
		f.coins:SetJustifyV("MIDDLE")
		f.coins:SetPoint("LEFT", f.pile, "RIGHT", G.GAP2, 0)
		return f
	end)
	local label = Tr("Your coin")
	local h = Parts.Deep("talk_coinplate", G.K)
	local w = math.max(Parts.Measure("plate", label, 0) + 2 * G.PAD, G.MIN)
	purse.box:SetSize(w, h)
	BH.LayThree(purse.plate, "talk_coinplate", purse.box, h)
	purse.label:SetText(label)
	purse.label:SetTextColor(Parts.Ink("title"))
	local pile = Parts.PileOn(purse.pile, money, G.PILE)
	purse.coins:SetText(Parts.Coin("price", money, L.W - L.PAD_R - (G.X + w + G.GAP + pile + G.GAP2)))
	purse.coins:SetTextColor(Ink("title"))
	Lay.Put(purse, G.X, G.H)
end

-- what a quest gives (or asks): the coin's pile and its words, the experience on ChatGPT's pennant; a thin line
-- under them
local function PutGain(money, xp)
	local G = L.GAIN
	local gain = Lay.Take("gain", function()
		local f = CreateFrame("Frame", nil, V.body)
		f:SetSize(L.W, G.H + G.B)
		f.row = CreateFrame("Frame", nil, f)
		f.row:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
		f.row:SetSize(L.W, G.H)
		f.pile = f.row:CreateTexture(nil, "ARTWORK")
		f.pile:SetPoint("LEFT", f.row, "LEFT", G.PILE_X, 0)
		f.coin = Parts.Text(f.row, "gain")
		f.coin:SetWordWrap(false)
		f.coin:SetJustifyV("MIDDLE")
		f.coin:SetPoint("LEFT", f.row, "LEFT", G.TEXT_X, 0)
		f.div = Parts.Hair(f.row, true)
		f.div:SetHeight(G.DIV_H)
		f.div:SetPoint("CENTER", f.row, "LEFT", G.DIV_X, 0)
		f.badge = f.row:CreateTexture(nil, "ARTWORK", nil, 1)
		Parts.Whole(f.badge, "talk_xp")
		f.on = Parts.Text(f.row, "cap", "CENTER")
		f.on:SetWordWrap(false)
		f.on:SetPoint("CENTER", f.badge, "CENTER", 0, 1)
		f.xp = Parts.Text(f.row, "gain")
		f.xp:SetWordWrap(false)
		f.xp:SetJustifyV("MIDDLE")
		f.hair = Parts.Hair(f)
		f.hair:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", L.LAB_X, 0)
		f.hair:SetPoint("BOTTOMRIGHT", f, "BOTTOMLEFT", L.LAB_END, 0)
		return f
	end)
	local coin, exp = money > 0, xp > 0
	gain.pile:SetShown(coin)
	gain.coin:SetShown(coin)
	gain.div:SetShown(coin and exp)
	gain.badge:SetShown(exp)
	gain.on:SetShown(exp)
	gain.xp:SetShown(exp)
	if coin then
		Parts.PileOn(gain.pile, money, G.PILE)
		gain.coin:SetText(Parts.Coin("gain", money, (exp and (G.DIV_X - 6) or (L.W - L.PAD_R)) - G.TEXT_X))
		gain.coin:SetTextColor(Ink("title"))
	end
	if exp then
		local word = Word("XP", "XP")
		local x = coin and G.XP_X or G.PILE_X
		gain.badge:ClearAllPoints()
		gain.badge:SetPoint("LEFT", gain.row, "LEFT", x, 0)
		gain.on:SetText(word)
		local ink = QI.INK.plateTitle
		gain.on:SetTextColor(ink[1], ink[2], ink[3])
		gain.xp:ClearAllPoints()
		gain.xp:SetPoint("LEFT", gain.row, "LEFT", coin and G.XP_TEXT_X or G.ALONE_X, 0)
		gain.xp:SetText(xp .. " " .. word)
		gain.xp:SetTextColor(Ink("title"))
	end
	Parts.HairInk(gain.div)
	Parts.HairInk(gain.hair)
	Lay.Put(gain, 0, G.H + G.B)
end

-- a ware's name as its row writes it (how many he has left: after it), and how many a purchase gives
function Ware.Words(ware)
	local name = ware.name
	if ware.left > 0 then
		name = name .. "  \194\183  " .. Tr("%d left"):format(ware.left)
	end
	return name, ware.stack > 1 and ("\195\151" .. ware.stack) or nil
end

-- the room a ware's name has on its line, the price column moved right by shift
function Ware.Room(count, shift)
	local G = L.WARE
	return G.COUNT_R + shift - G.NAME_X - (count and (Parts.Measure(G.STYLE, count, 0) + 6) or 0)
end

-- How far right the price column may stand in this list. It stands where the concept has it while every name fits
-- its line; a name too long for it gets the room the list's prices leave to their right (seen in the game,
-- 2026-12-08: "Blacksmith Hammer" on two lines beside "18 Copper" and an empty right third).
function Ware.Shift(wares, short)
	local G = L.WARE
	local widest, long = 0, false
	for _, ware in ipairs(wares) do
		local w = 0
		if ware.left == 0 then
			w = Parts.Measure("price", Tr("Sold out"), 0) - (G.PRICE_X - G.PILE_X)
		elseif not ware.extended and ware.price > 0 then
			w = Parts.Measure("price", Parts.Coin("price", ware.price, nil, short), 0)
		end
		widest = math.max(widest, w)
		local name, count = Ware.Words(ware)
		long = long or Parts.Measure(G.STYLE, name, 0) > Ware.Room(count, 0)
	end
	if not long then
		return 0
	end
	return math.max(0, math.floor(G.W - G.PRICE_X - G.PRICE_R - widest))
end

-- short: the list's coin in letters (Render.Page: one way of writing it down the whole list); shift: the price
-- column that far right of its place (Ware.Shift)
local function PutWare(ware, first, short, shift)
	local G = L.WARE
	shift = shift or 0
	local row = Lay.Take("ware", Ware.Make)
	row.index, row.usable, row.hot = ware.index, ware.usable, false
	row.out, row.poor = ware.left == 0, ware.poor
	row.kind = nil   -- (an item's row made over: no quest item's tooltip or pick)
	Items.Picture(row, ware.texture)
	Items.Quality(row, ware.quality)
	-- (how many a purchase gives; how many he has left: after its name)
	local name, count = Ware.Words(ware)
	row.count:SetText(count or "")
	row.count:ClearAllPoints()
	row.count:SetPoint("RIGHT", row, "LEFT", G.COUNT_R + shift, 0)
	row.div:ClearAllPoints()
	row.div:SetPoint("CENTER", row, "LEFT", G.DIV_X + shift, 0)
	row.pile:ClearAllPoints()
	row.pile:SetPoint("LEFT", row, "LEFT", G.PILE_X + shift, 0)
	-- (a name too long for its line: cut on its one line, Ware.Make)
	row.name:SetWidth(Ware.Room(count, shift))
	row.name:SetText(name)
	-- (a ware paid in tokens or a currency: its costs are the game's window's to show)
	local priced = not ware.extended and ware.price > 0
	row.pile:SetShown(priced and not row.out)
	row.div:SetShown(priced or row.out)
	row.price:ClearAllPoints()
	row.price:SetPoint("LEFT", row, "LEFT", (row.out and G.PILE_X or G.PRICE_X) + shift, 0)
	if row.out then
		row.price:SetText(Tr("Sold out"))
	elseif priced then
		Parts.PileOn(row.pile, ware.price, G.PILE)
		row.price:SetText(Parts.Coin("price", ware.price, nil, short))
	else
		row.price:SetText("")
	end
	Ware.Look(row)
	Lay.Put(row, G.X, G.H, first and G.T or 0)
end

--------------------------------------------------------------------------------
-- The pages: what the game's talk says now
--------------------------------------------------------------------------------
local Pages = {}

local function NpcName()
	local name = Plain(Call(UnitName, "npc")) or Plain(Call(UnitName, "questnpc"))
	return (name and name ~= "") and name or Word("UNKNOWN", "Unknown")
end

-- a talk line's mark: an icon of MelloUI's set for the game's picture of it, else the speech glyph
function Pages.LineMark(option)
	local id = Number(option.overrideIconID) or Number(option.icon)
	if id then
		if not Pages.gossipIds then
			Pages.gossipIds = {}
			if GetFileIDFromPath then
				for name, mark in pairs(GOSSIP) do
					local path = "Interface\\GossipFrame\\" .. name
					local file = Call(GetFileIDFromPath, path) or Call(GetFileIDFromPath, path .. ".blp")
					if file then
						Pages.gossipIds[file] = mark
					end
				end
			end
		end
		return Pages.gossipIds[id] or true
	end
	return true
end

function Pages.Farewell(rows)
	rows[#rows + 1] = { mark = true, glyph = "way", text = Word("GOODBYE", "Farewell"), act = "bye", faded = true }
end

-- his words and what you can answer (the talk window's page)
function Pages.Gossip()
	local G = C_GossipInfo
	local page = { kind = "lines", source = "gossip", title = NpcName(), text = Text(Call(G.GetText)), rows = {} }
	local rows = page.rows
	local handIn = Call(G.GetActiveQuests)
	for _, q in ipairs(type(handIn) == "table" and handIn or {}) do
		local title, id = Plain(q.title), Number(q.questID)
		if title and id then
			local done = q.isComplete == true
			rows[#rows + 1] = { mark = "turnin_mark", text = title, act = "active", id = id, faded = not done,
				first = done }
		end
	end
	-- (what can be handed in comes first)
	table.sort(rows, function(a, b)
		return (a.first and 1 or 0) > (b.first and 1 or 0)
	end)
	local available = Call(G.GetAvailableQuests)
	for _, q in ipairs(type(available) == "table" and available or {}) do
		local title, id = Plain(q.title), Number(q.questID)
		if title and id then
			rows[#rows + 1] = { mark = "quest_mark", text = title, act = "available", id = id,
				faded = q.isTrivial == true }
		end
	end
	local options = Call(G.GetOptions)
	options = type(options) == "table" and options or {}
	table.sort(options, function(a, b)
		return (Number(a.orderIndex) or 0) < (Number(b.orderIndex) or 0)
	end)
	page.options = options
	for _, o in ipairs(options) do
		local name, index = Plain(o.name), Number(o.orderIndex)
		if name and index then
			rows[#rows + 1] = { mark = Pages.LineMark(o), text = name, act = "option", id = index }
		end
	end
	Pages.Farewell(rows)
	return page
end

-- the game's rule: with one line only, no quest and nothing that forces the talk, that line is taken at once
function Pages.OnlyLine(page)
	local G = C_GossipInfo
	local options = page.options
	if #options ~= 1 or options[1].selectOptionWhenOnlyOption ~= true then
		return nil
	end
	if (Number(Call(G.GetNumAvailableQuests)) or 0) ~= 0 or (Number(Call(G.GetNumActiveQuests)) or 0) ~= 0 then
		return nil
	end
	-- (read as GossipFrameShared reads it, `not C_GossipInfo.ForceGossip()`: nil and false both take the line; true, a
	-- secret or a failed call keep it on its page -- the brain, 2026-12-09: a nil showed a line the game never shows)
	local ok, forced = pcall(G.ForceGossip)
	if not ok or Secret(forced) or forced then
		return nil
	end
	return Number(options[1].orderIndex)
end

-- the old greeting page of a quest giver
function Pages.Greeting()
	local page = { kind = "lines", source = "quest", title = NpcName(), text = Text(Call(GetGreetingText)), rows = {} }
	local rows = page.rows
	for i = 1, Number(Call(GetNumActiveQuests)) or 0 do
		local ok, title, done = pcall(GetActiveTitle, i)
		title = ok and Plain(title)
		if title then
			done = not Secret(done) and done == true
			rows[#rows + 1] = { mark = "turnin_mark", text = title, act = "gactive", id = i, faded = not done }
		end
	end
	for i = 1, Number(Call(GetNumAvailableQuests)) or 0 do
		local title = Plain(Call(GetAvailableTitle, i))
		if title then
			rows[#rows + 1] = { mark = "quest_mark", text = title, act = "gavailable", id = i,
				faded = Call(GetAvailableQuestInfo, i) == true }
		end
	end
	Pages.Farewell(rows)
	return page
end

-- a quest's items of a kind ("required", "choice", "reward")
function Pages.Items(kind, count)
	local list = {}
	for i = 1, Number(count) or 0 do
		local ok, name, texture, n, quality, usable = pcall(GetQuestItemInfo, kind, i)
		if ok and Plain(name) and name ~= "" then
			local it = { kind = kind, id = i, name = name, texture = not Secret(texture) and texture or nil,
				count = Number(n), quality = Number(quality), usable = (not Secret(usable)) and usable or nil }
			if kind == "required" then
				-- (what you carry of it: "5 / 8" on the page)
				local link = Plain(Call(rawget(_G, "GetQuestItemLink"), kind, i))
				local carried = link and (C_Item and C_Item.GetItemCount or rawget(_G, "GetItemCount"))
				it.have = carried and Number(Call(carried, link)) or nil
			end
			list[#list + 1] = it
		end
	end
	return list
end

-- the coin and the experience a quest gives: in words on one line (nil: neither), and each as a number
function Pages.Gain()
	local money, xp = Number(Call(GetRewardMoney)) or 0, Number(Call(GetRewardXP)) or 0
	local parts = {}
	if money > 0 then
		parts[#parts + 1] = Parts.Words(money)
	end
	if xp > 0 then
		parts[#parts + 1] = xp .. " " .. Word("XP", "XP")
	end
	return #parts > 0 and table.concat(parts, "  \194\183  ") or nil, money, xp
end

-- a quest offered
function Pages.Offer()
	local page = { kind = "offer", source = "quest", mark = "quest_mark", title = Text(Call(GetTitleText)), story = true,
		text = Text(Call(GetQuestText)), objective = Text(Call(GetObjectiveText)),
		auto = Call(QuestGetAutoAccept) == true }
	page.choices = Pages.Items("choice", Call(GetNumQuestChoices))
	page.rewards = Pages.Items("reward", Call(GetNumQuestRewards))
	page.gain, page.money, page.xp = Pages.Gain()
	page.buttons = { { text = Word("ACCEPT", "Accept"), act = "accept", gold = true },
		{ text = Word("DECLINE", "Decline"), act = "bye" } }
	return page
end

-- a quest being handed in: what it still needs
function Pages.Progress()
	local page = { kind = "progress", source = "quest", mark = "turnin_mark", title = Text(Call(GetTitleText)), story = true,
		text = Text(Call(GetProgressText)) }
	page.needed = Pages.Items("required", Call(GetNumQuestItems))
	local money = Number(Call(GetQuestMoneyToGet)) or 0
	page.cost = money > 0 and money or nil
	local ready = Call(IsQuestCompletable) == true
	page.buttons = { { text = Word("CONTINUE", "Continue"), act = "continue", gold = true, off = not ready },
		{ text = Word("GOODBYE", "Goodbye"), act = "bye" } }
	return page
end

-- a quest's reward
function Pages.Reward()
	local page = { kind = "reward", source = "quest", mark = "turnin_mark", title = Text(Call(GetTitleText)), story = true,
		text = Text(Call(GetRewardText)) }
	page.choices = Pages.Items("choice", Call(GetNumQuestChoices))
	page.rewards = Pages.Items("reward", Call(GetNumQuestRewards))
	page.gain, page.money, page.xp = Pages.Gain()
	S.choice = #page.choices == 1 and 1 or nil
	page.buttons = { { text = Word("COMPLETE_QUEST", "Complete Quest"), act = "complete", gold = true,
		off = #page.choices > 1 },
		{ text = Word("GOODBYE", "Goodbye"), act = "bye" } }
	return page
end

-- one ware of the vendor's list (the game's own record of it, by either of the client's calls), or nil when it does
-- not read; money: your coin, for what is out of reach
function Shop.Ware(index, money)
	local C = rawget(_G, "C_MerchantFrame")
	local name, texture, price, stack, left, usable, extended
	if C and C.GetItemInfo then
		local info = Call(C.GetItemInfo, index)
		if type(info) ~= "table" then
			return nil
		end
		name, texture, price, stack, left = info.name, info.texture, info.price, info.stackCount, info.numAvailable
		usable, extended = info.isUsable, info.hasExtendedCost
		if not Secret(info.currencyID) and info.currencyID ~= nil then
			extended = true
		end
	else
		local api = rawget(_G, "GetMerchantItemInfo")
		if type(api) ~= "function" then
			return nil
		end
		-- (the old call: name, texture, price, quantity, numAvailable, isPurchasable, isUsable, extendedCost)
		local ok, n, t, p, q, a, _, u, e = pcall(api, index)
		if not ok then
			return nil
		end
		name, texture, price, stack, left, usable, extended = n, t, p, q, a, u, e
	end
	name = Plain(name)
	if not name or name == "" then
		return nil   -- (not here from the server yet: MERCHANT_UPDATE brings it)
	end
	-- (one record a place in his list, filled again at each read: a sale's coin reads the whole list)
	local ware = Shop.wares[index]
	if not ware then
		ware = {}
		Shop.wares[index] = ware
	end
	ware.index, ware.name, ware.texture = index, name, (not Secret(texture)) and texture or nil
	ware.price, ware.stack, ware.left = Number(price) or 0, math.max(Number(stack) or 1, 1), Number(left) or -1
	ware.usable, ware.extended = (not Secret(usable)) and usable or nil, (not Secret(extended)) and extended == true
	local link = Plain(Call(rawget(_G, "GetMerchantItemLink"), index))
	local quality = link and C_Item and C_Item.GetItemQualityByID and Call(C_Item.GetItemQualityByID, link)
	ware.quality = Number(quality)
	ware.poor = not ware.extended and ware.price > (money or 0)
	-- (a ware paid in tokens or a currency: its costs are the game's window's to show)
	ware.cost = (ware.extended or ware.price <= 0) and "" or Parts.Words(ware.price)
	return ware
end

-- a vendor's goods: your coin, what he sells; under them, in sight while they scroll, repairing, the game's own
-- shop window (buying back, one item repaired, tokens) and Farewell
function Pages.Shop()
	local page = { kind = "shop", source = "merchant", mark = "svc_vendor", title = NpcName(), text = "", rows = {},
		wares = {} }
	local money = Number(Call(GetMoney)) or 0
	page.purse = money
	page.missing = 0
	for i = 1, Number(Call(rawget(_G, "GetMerchantNumItems"))) or 0 do
		local ware = Shop.Ware(i, money)
		if ware then
			page.wares[#page.wares + 1] = ware
		else
			page.missing = page.missing + 1   -- (its name not here yet: SHOP_INFO is heard for it)
		end
	end
	local rows = page.rows
	if Call(CanMerchantRepair) == true then
		local ok, cost, can = pcall(GetRepairAllCost)
		cost = ok and Number(cost) or 0
		if cost > 0 then
			rows[#rows + 1] = { mark = "svc_repair", text = Tr("Repair everything"), cost = cost, act = "repair",
				faded = Secret(can) or can ~= true }
		end
	end
	-- (what it does a hint in its tooltip: the brain's review, 2026-12-09, "Buy back (opens the shop window)" was a
	-- note in brackets on a player's line)
	rows[#rows + 1] = { mark = "coins", text = Tr("Buy back"), act = "window", hint = "Opens the shop window" }
	Pages.Farewell(rows)
	return page
end

--------------------------------------------------------------------------------
-- Rendering a page onto the scroll; its size
--------------------------------------------------------------------------------
local Render = {}

-- the shop's lines under its list: ChatGPT's gold rule, then each line (the number keys pick them)
function Render.FootRows(page)
	local y = Lay.y
	Lay.parent = V.foot
	Lay.y = 0
	local rule = Lay.Take("footrule", function()
		return V.foot:CreateTexture(nil, "ARTWORK")
	end)
	local _, ruleH = Parts.Whole(rule, "talk_goldrule", L.GOLD_W / BH.Size("talk_goldrule"))
	Lay.Put(rule, L.GOLD_X, ruleH, L.GOLD_T)
	Lay.y = Lay.y + L.GOLD_B
	for i, r in ipairs(page.rows) do
		PutRow(r, i, i == 1, true)
	end
	local h = Lay.y + L.PAD_B
	Lay.y = y
	V.foot:SetHeight(h)
	return h
end

-- the page's buttons, the pair in the middle of the sheet: the one that goes on ChatGPT's crimson plate, the other
-- its dark one
function Render.Buttons(page)
	wipe(Buttons)
	if page.kind == "shop" then
		return Render.FootRows(page)
	end
	local list = page.buttons
	if not list then
		V.foot:SetHeight(L.PAD_B)
		return L.PAD_B
	end
	local mainH, quietH = Parts.Deep("talk_main"), Parts.Deep("talk_quiet")
	local gap, total = L.BTN_GAP, 0
	for pass = 1, 2 do
		-- (a second pass, tighter: two long words of another language side by side)
		local tight = pass == 2
		gap, total = tight and L.BTN_TIGHT or L.BTN_GAP, 0
		for i, def in ipairs(list) do
			local style = def.gold and "main" or "quiet"
			local pad = tight and L.BTN_PAD_TIGHT or (def.gold and L.MAIN_PAD or L.QUIET_PAD)
			local w = math.ceil(Parts.Measure(style, def.text, 0) + 2 * pad)
			if not tight then
				w = math.max(w, def.gold and L.MAIN_MIN or L.QUIET_MIN)
			end
			def.w = w
			total = total + w + (i > 1 and gap or 0)
		end
		if total <= L.BTN_ROOM then
			break
		end
	end
	local x = (L.W - total) / 2
	Lay.parent = V.foot
	local y = Lay.y
	for i, def in ipairs(list) do
		local b = Lay.Take(def.gold and "main" or "quiet", def.gold and MainButton or QuietButton)
		local h = def.gold and mainH or quietH
		b.act, b.id, b.gold = def.act, def.id, def.gold
		b:SetText(def.text)
		Parts.ButtonSize(b, def.w, h)
		Parts.ButtonOn(b, not def.off)
		Buttons[i] = b
		Lay.y = L.BTN_T + (mainH - h) / 2
		Lay.Put(b, x, h)
		x = x + def.w + gap
	end
	Lay.y = y
	local h = L.BTN_T + mainH + L.PAD_B
	V.foot:SetHeight(h)
	return h
end

function Render.Items(label, list)
	if #list == 0 then
		return
	end
	PutLabel(label)
	for i, it in ipairs(list) do
		PutItem(it, i == 1, i == #list)
	end
	Lay.y = Lay.y + L.ITEM.B
end

-- what a quest gives: the rewards to pick from (label: the game's words for them), the rest, the coin and the
-- experience
function Render.Gains(page, label)
	Render.Items(label, page.choices)
	local also = #page.choices > 0 and Word("REWARD_ITEMS", "You will also receive")
		or Word("REWARD_ITEMS_ONLY", "You will receive")
	local money, xp = page.money or 0, page.xp or 0
	local gain = money > 0 or xp > 0
	if #page.rewards > 0 then
		Render.Items(also, page.rewards)
	elseif gain then
		PutLabel(#page.choices > 0 and also or Word("REWARDS", "Rewards"))
	end
	if gain then
		PutGain(money, xp)
	end
end

-- His words beside the portrait: what of them fits there, `room` units deep (whole words), and the rest for under
-- the portrait at the page's full width. -> beside, under (either may be nil)
Render.cuts = {}
function Render.Split(style, text, width, room)
	if Parts.Measure(style, text, width) <= room then
		return text, nil
	end
	local cuts = Render.cuts
	wipe(cuts)
	for at in text:gmatch("()%s+") do
		if at > 1 then
			cuts[#cuts + 1] = at - 1
		end
	end
	-- (the most words that fit: the first `cuts[lo]` bytes)
	local lo, hi = 0, #cuts
	while lo < hi do
		local mid = math.floor((lo + hi + 1) / 2)
		if Parts.Measure(style, text:sub(1, cuts[mid]), width) <= room then
			lo = mid
		else
			hi = mid - 1
		end
	end
	if lo == 0 then
		return nil, text
	end
	local under = text:sub(cuts[lo] + 1):gsub("^%s+", "")
	return text:sub(1, cuts[lo]), under ~= "" and under or nil
end

-- the page laid; -> the scroll's width and height for it
-- The box's strata as it shows: the tag is a mark on the world, under every window as the nameplate it hangs by (it
-- drew over an open chat settings window in the test client, 2026-12-09); a page stands over the action bars and the
-- windows of its strata, its buttons never under them
Render.STRATA = { tag = "BACKGROUND", page = "HIGH" }

function Render.Strata(kind)
	local want = Render.STRATA[kind]
	if V.box:GetFrameStrata() ~= want then
		V.box:SetFrameStrata(want)
	end
end

function Render.Page(page)
	Render.Faces()
	Lay.Reset()
	wipe(Rows)
	S.guard = true
	V.tag:Hide()
	V.page:Show()
	S.guard = false
	Render.Strata("page")
	-- (the shop: its name, your coin and "Wares" stay in sight over its list)
	local shop = page.kind == "shop"
	Lay.parent = shop and V.head or V.body
	Lay.short = nil
	Lay.y = L.PAD_T
	local top = Lay.y
	local ringEnd = PutTitle(page)
	if page.text ~= "" then
		local style = page.story and "story" or "body"
		local width = L.W - L.PAD_R - L.WORDS_X
		local beside, under = Render.Split(style, page.text, width, ringEnd + L.WORDS_OVER - Lay.y)
		if beside then
			PutText(style, beside, nil, 0, L.WORDS_X, width)
		end
		if under then
			Lay.y = math.max(Lay.y, ringEnd) + L.WORDS_GAP
			PutText(style, under)
		end
	end
	if shop then
		Lay.y = math.max(Lay.y + L.WORDS_GAP, top + L.PURSE.Y)
		PutPurse(page.purse)
	end
	Lay.y = math.max(Lay.y, ringEnd) + L.HEAD_B
	local headH = 0
	if page.kind == "lines" then
		for i, r in ipairs(page.rows) do
			PutRow(r, i, i == 1)
		end
		Lay.y = Lay.y + L.LINE.B
	elseif page.kind == "offer" then
		if page.objective ~= "" then
			PutLabel(Word("QUEST_OBJECTIVES", "Objectives"))
			PutText("body", page.objective)
		end
		Render.Gains(page, Word("REWARD_CHOICES", "You will be able to choose one of these rewards"))
	elseif page.kind == "progress" then
		Render.Items(Word("TURN_IN_ITEMS", "Required items"), page.needed)
		if page.cost then
			PutLabel(Word("REQUIRED_MONEY", "Required Money"))
			PutGain(page.cost, 0)
		end
	elseif page.kind == "reward" then
		Render.Gains(page, Word("REWARD_CHOOSE", "Choose your reward"))
	elseif shop then
		PutLabel(Tr("Wares"))
		headH = Lay.y
		Lay.parent = V.body
		Lay.y = 0
		-- (one way of writing coin down the whole list and under it: in the game's words where every price fits its
		-- column, else all of them in its letters)
		local room = L.WARE.W - L.WARE.PRICE_X - L.WARE.PRICE_R
		for _, ware in ipairs(page.wares) do
			if not ware.extended and ware.price > 0 and Parts.Measure("price", ware.cost, 0) > room then
				Lay.short = true
				break
			end
		end
		local shift = Ware.Shift(page.wares, Lay.short)
		for i, ware in ipairs(page.wares) do
			PutWare(ware, i == 1, Lay.short, shift)
		end
		Lay.y = Lay.y + L.WARE.B
	end
	local bodyH = Lay.y
	local footH = Render.Buttons(page)
	-- a page longer than the screen allows scrolls: its buttons stay in sight
	local _, _, _, screenH = MelloUI:PlayArea()
	local room = math.max((Number(screenH) or 768) * L.MAX_H - footH - headH, 120)
	if shop then
		-- (six rows whole and no more: the list's foot gap under the last would show the seventh row's top)
		room = math.min(room, L.WARE.T + L.WARE.ROWS * L.WARE.H)
	end
	local viewH = math.min(bodyH, room)
	V.head:SetHeight(math.max(headH, 1))
	V.view:ClearAllPoints()
	V.view:SetPoint("TOPLEFT", V.page, "TOPLEFT", 0, -headH)
	V.body:SetHeight(bodyH)
	V.view:SetHeight(viewH)
	local range = bodyH - viewH
	if shop and range > L.WARE.B then
		-- (the list's end the last row's edge: its foot gap is not scrolled into, so every step is a whole row -- the
		-- first step up from an end 4 units past it moved those 4 alone in the test client, the same six rows)
		range = range - L.WARE.B
	end
	Render.Scroll(range, shop, viewH)
	V.page:SetHeight(headH + viewH + footH)
	Shop.AskLay(page)   -- (the how-many box: under its ware's row as laid now, away on any other page)
	Render.FaceWait()
	return L.W, headH + viewH + footH
end

-- the body's way down its view (0: its top), the knob at that much of its way down the rail
function Render.ScrollTo(y)
	local range = V.range or 0
	y = math.min(math.max(y, 0), range)
	V.scrollY = y
	V.body:ClearAllPoints()
	V.body:SetPoint("TOPLEFT", V.view, "TOPLEFT", 0, y)
	if V.knob then
		V.knob:ClearAllPoints()
		V.knob:SetPoint("TOP", V.rail, "TOP", 0, -(L.BAR_END + (range > 0 and y / range or 0) * (V.travel or 0)))
	end
end

-- n steps down (up: below 0) -- a shop's list from row edge to row edge (a place off them, after a screen too low
-- for six rows, steps onto the next edge, so no seventh row's top shows), any other page by L.WHEEL
function Render.StepBy(n)
	local y, step = V.scrollY or 0, V.step
	if not step then
		Render.ScrollTo(y + n * L.WHEEL)
		return
	end
	local at = y / step
	at = n > 0 and math.floor(at + 0.01) + n or math.ceil(at - 0.01) + n
	Render.ScrollTo(at * step)
end

-- ChatGPT's scroll bar, its knob this file's own: beside a nameplate the scroll is a restricted region, and there the
-- game neither lays a Slider's thumb (it stood unseen in the test client, 2026-12-09) nor answers a place. So the knob
-- is put by this file's numbers (Render.ScrollTo), a drag reads only the cursor, and the track's arrow ends step.
local Knob = {}

-- the cursor's height in the scroll's units (nil: not to be read)
function Knob.CursorY()
	local ok, _, y = pcall(GetCursorPosition)
	y = ok and Number(y) or nil
	local s = Number(Call(V.box.GetEffectiveScale, V.box))
	if not (y and s and s > 0) then
		return nil
	end
	return y / s
end

-- while the knob is held: the list as far down as the cursor went since it took the knob (a shop's list a row at a
-- time, its last stop the list's end)
Knob.OnUpdate = Shared("OnUpdate of the talk scroll's knob drag", function(self)
	local drag = V.drag
	if not IsMouseButtonDown("LeftButton") or not drag then
		self:Hide()
		return
	end
	local y, range, travel = Knob.CursorY(), V.range or 0, V.travel or 0
	if not y or travel <= 0 then
		return
	end
	local v = drag.from + (drag.y - y) * range / travel
	local step = V.step
	if step then
		v = (v >= range - step / 2) and range or math.floor(v / step + 0.5) * step
	end
	if math.abs(v - (V.scrollY or 0)) > 0.5 then
		Shop.AskOff()
		Render.ScrollTo(v)
	end
end, "script")

function Knob.Down(_, button)
	local y = button == "LeftButton" and Knob.CursorY()
	if y then
		V.drag = V.drag or {}
		V.drag.y, V.drag.from = y, V.scrollY or 0
		V.dragger:Show()
	end
end

function Knob.Up()
	V.dragger:Hide()
end

-- an arrow end clicked: a step up (-1) or down (1)
function Knob.Step(self)
	Shop.AskOff()
	Render.StepBy(self.dir)
end

function Knob.Build()
	-- the track standing (its arrow ends whole)
	local rail = CreateFrame("Frame", nil, V.view)
	local w = Parts.Deep("talk_track")
	rail:SetWidth(w)
	rail.track = BC.Three(rail, "BACKGROUND", 0)
	BC.LayUp(rail.track, "talk_track", rail, w)
	for _, dir in ipairs({ -1, 1 }) do
		local arrow = CreateFrame("Button", nil, rail)
		arrow:SetSize(w, L.BAR_END)
		arrow:SetPoint(dir < 0 and "TOP" or "BOTTOM", rail, dir < 0 and "TOP" or "BOTTOM", 0, 0)
		arrow.dir = dir
		Perf.SetScript(arrow, "OnClick", Knob.Step)
	end
	-- the knob, running between the arrows
	local knob = CreateFrame("Frame", nil, rail)
	local long, across = BH.Size("talk_thumb")   -- (stored lying: its length, then its width)
	knob:SetSize(across, long)
	knob.tex = knob:CreateTexture(nil, "ARTWORK")
	knob.tex:SetAllPoints()
	BC.Upright(knob.tex, "talk_thumb")
	knob:EnableMouse(true)
	Perf.SetScript(knob, "OnMouseDown", Knob.Down)
	Perf.SetScript(knob, "OnMouseUp", Knob.Up)
	local dragger = CreateFrame("Frame", nil, rail)
	dragger:Hide()
	Perf.SetScript(dragger, "OnUpdate", Knob.OnUpdate)
	V.rail, V.knob, V.knobLong, V.dragger = rail, knob, long, dragger
end

-- shop: the bar beside the shop's list (its head stays in sight), else down the whole page under the upper roller;
-- viewH: the view's height (the knob's way is worked out from it, nothing measured)
function Render.Scroll(range, shop, viewH)
	range = math.max(range, 0)
	V.range = range
	V.step = shop and L.WARE.H or nil   -- (the shop's list: a row a notch)
	if range > 0 and not V.rail then
		Knob.Build()
	end
	if V.rail then
		V.rail:SetShown(range > 0)
		if V.dragger then
			V.dragger:Hide()
		end
		if range > 0 then
			local x, top = shop and L.BAR_X or L.BAR_X2, shop and L.BAR_T or L.PAD_T
			V.rail:ClearAllPoints()
			V.rail:SetPoint("TOPLEFT", V.view, "TOPLEFT", x, -top)
			V.rail:SetPoint("BOTTOMLEFT", V.view, "BOTTOMLEFT", x, L.BAR_B)
			V.travel = math.max((viewH or 0) - top - L.BAR_B - 2 * L.BAR_END - (V.knobLong or 0), 0)
		end
	end
	V.view:EnableMouseWheel(range > 0)
	Render.ScrollTo(0)
end

-- The tag laid: ChatGPT's small scroll whole, on its sheet his mark, "Talk" and the key on its small plate; the
-- picture a little bigger when its line needs more room. -> the scroll's width and height for it
function Render.Tag(mark)
	Render.Faces()
	Lay.Reset()
	wipe(Rows)
	wipe(Buttons)
	S.guard = true
	V.page:Hide()
	V.tag:Show()
	S.guard = false
	Render.Strata("tag")
	local tag = V.tag
	local G = TB.tag
	local has = Parts.SetMark(tag.mark, mark)
	tag.word:SetText(Tr("Talk"))
	tag.word:SetTextColor(Parts.Ink("title"))
	local wordW = Parts.Measure("tag", Tr("Talk"), 0)
	local key = nil
	local raw = Call(rawget(_G, "GetBindingKey"), "INTERACTTARGET")
	if type(raw) == "string" and raw ~= "" then
		key = Plain(Call(rawget(_G, "GetBindingText"), raw)) or raw
	end
	key = (key and key ~= "") and key or Tr("Right-click")
	tag.cap.text:SetText(key)
	local capW = math.max(Parts.Measure("cap", key, 0) + 2 * L.CAP_PAD, L.CAP_MIN)
	tag.cap:SetWidth(capW)
	local inner = (has and (L.TAG_ICON + L.TAG_GAP) or 0) + wordW + L.TAG_GAP + capW
	local k = math.max(1, (inner + 2 * L.TAG_X) / G.w)
	local w, h = G.w * k, G.h * k
	local artW, artH = BH.Size("talk_tag")
	tag.art:SetSize(artW * k, artH * k)
	tag.art:ClearAllPoints()
	tag.art:SetPoint("TOPLEFT", tag, "TOPLEFT", -G.x * k, G.y * k)
	tag:SetSize(w, h)
	tag.line:SetWidth(w)
	local x = (w - inner) / 2
	tag.mark.icon:ClearAllPoints()
	tag.mark.icon:SetPoint("LEFT", tag.line, "LEFT", x, 0)
	x = x + (has and (L.TAG_ICON + L.TAG_GAP) or 0)
	tag.word:ClearAllPoints()
	tag.word:SetPoint("LEFT", tag.line, "LEFT", x, 0)
	tag.cap:ClearAllPoints()
	tag.cap:SetPoint("LEFT", tag.line, "LEFT", x + wordW + L.TAG_GAP, 0)
	Lay.parent = tag
	Lay.y = G.line * k - L.TAG_LINE / 2
	Lay.Put(tag.line, 0, L.TAG_LINE)
	Render.FaceWait()
	return w, h
end

-- the page (or the tag) laid again as it is: the look, a setting or its items changed
function Render.Again()
	local page = S.page
	if not page or not V.box then
		return
	end
	local w, h
	if page.kind == "tag" then
		w, h = Render.Tag(page.mark)
	else
		local at = V.scrollY or 0
		w, h = Render.Page(page)
		Render.ScrollTo(at)   -- (a long page stays where it was read: the shop's list after a buy)
	end
	if not X.running then
		Render.Size(w, h)
	else
		X.w1, X.h1 = w, h
	end
end

-- The faces (Parts.Face). As a lay begins: every text still without its face asked again, before anything is
-- measured; the first time, every style's ruler is made, so the client reads the faces' files while the tag stands
-- and the first page's texts take theirs as they are made.
function Render.Faces()
	if not Parts.warm then
		Parts.warm = true
		for style in pairs(STYLES) do
			Parts.Measure(style, "", 0)
		end
	end
	if next(Parts.bare) ~= nil then
		Parts.Faces()
	end
end

-- As a lay ends: texts still without their face are asked again in T.FACE (one timer at a time, the function itself
-- its callback: nothing made per ask)
function Render.FaceWait()
	if Parts.waiting or next(Parts.bare) == nil or Parts.tries >= T.FACE_TRIES then
		return
	end
	Parts.waiting = true
	C_Timer.After(T.FACE, Render.FaceTry)
end

-- The timed ask, while the scroll shows; with the scroll at rest only (a move or the seal lays its own parts: the ask
-- waits for its end, uncounted), so a face comes onto its texts in the frame the page is laid for it
function Render.FaceTry()
	Parts.waiting = false
	if S.mode == "hidden" or not S.page then
		return   -- (the scroll gone: asked again as its next page is laid)
	end
	if not X.running and not S.flourish then
		Parts.tries = Parts.tries + 1
		if Parts.Faces() then
			Render.Again()
		end
	end
	Render.FaceWait()
end

-- a quest's page read and laid again as it stands: an item's name or picture came from the server. During a move or
-- the seal it waits for its end (the user in the game, 2026-12-07: "on the quests where you need a required item, it
-- does not show it, and on some of them it does" -- an item the client had not seen yet answers a moment after the
-- page, while the scroll still unrolls, and that answer was dropped: the item never came onto the page)
function Render.Quest()
	local page = S.page
	if S.source ~= "quest" or not page or S.mode ~= "page" then
		S.stale = false
		return
	end
	if X.running or S.flourish then
		S.stale = true
		return
	end
	S.stale = false
	local choice = S.choice
	if page.kind == "offer" then
		S.page = Pages.Offer()
	elseif page.kind == "progress" then
		S.page = Pages.Progress()
	elseif page.kind == "reward" then
		S.page = Pages.Reward()
		S.choice = choice or S.choice
	end
	Render.Again()
end

-- The scroll's size. ChatGPT's scroll is three pieces of one painting: the upper roller with its ribbons and the
-- lower roller, each whole at every size, and the sheet between them -- as much of it from its top as the scroll
-- is long (a scroll longer than the painting: the sheet once more, turned over, so the two meet). Rolled shorter
-- than the upper roller's ribbons hang, that piece ends at the scroll's foot. The tag is its own picture
-- (Render.Tag): the scroll's pieces stand away.
function Render.Size(w, h)
	S.w, S.h = w, h
	V.box:SetSize(w, math.max(h, 1))
	local A, d = V.art, S.d
	local scroll = not (S.page and S.page.kind == "tag")
	A.top:SetShown(scroll)
	A.foot:SetShown(scroll)
	if not scroll then
		A.sheet:Hide()
		A.more:Hide()
		return
	end
	local aw, ah = d.atlas[1], d.atlas[2]
	local box = d.top.box
	local deep = math.min(d.top.h, math.max(h - d.top.y, 1))
	A.top:SetHeight(deep)
	A.top:SetTexCoord(box[1] / aw, box[3] / aw, box[2] / ah, (box[2] + (box[4] - box[2]) * deep / d.top.h) / ah)
	box = d.sheet.box
	local long = h - d.foot.up + d.foot.fade - d.sheet.y
	local first = math.min(long, d.sheet.h)
	A.sheet:SetShown(first > 0.5)
	if first > 0.5 then
		A.sheet:SetHeight(first)
		A.sheet:SetTexCoord(box[1] / aw, box[3] / aw, box[2] / ah, (box[2] + (box[4] - box[2]) * first / d.sheet.h) / ah)
	end
	local rest = math.min(long - d.sheet.h, d.sheet.h)
	A.more:SetShown(rest > 0.5)
	if rest > 0.5 then
		A.more:SetHeight(rest)
		A.more:SetTexCoord(box[1] / aw, box[3] / aw, box[4] / ah, (box[4] - (box[4] - box[2]) * rest / d.sheet.h) / ah)
	end
end

-- What the scroll is made of: ChatGPT's paper scroll while the bubbles' Parchment is on, else its dark one -- each
-- its own painting with its own measures (TB.scroll), so the page's top and foot go by them too
function Render.Material()
	S.paper = (Kit.ParchmentOn and Kit:ParchmentOn("bubble")) and true or false
	local d = S.paper and TB.scroll.paper or TB.scroll.dark
	S.d = d
	L.PAD_T, L.PAD_B, L.ROLLED = d.tail + L.TAIL_GAP, d.base + L.BASE_GAP, d.roller + 8
	local box, A = V.box, V.art
	if not box then
		return
	end
	local file = MEDIA.talk .. d.file
	local aw, ah = d.atlas[1], d.atlas[2]
	for _, tex in pairs(A) do
		tex:SetTexture(file)
		tex:ClearAllPoints()
	end
	A.top:SetPoint("TOPLEFT", box, "TOPLEFT", d.top.x, -d.top.y)
	A.top:SetWidth(d.top.w)
	A.sheet:SetPoint("TOPLEFT", box, "TOPLEFT", d.sheet.x, -d.sheet.y)
	A.sheet:SetWidth(d.sheet.w)
	A.more:SetPoint("TOPLEFT", A.sheet, "BOTTOMLEFT", 0, 0)
	A.more:SetWidth(d.sheet.w)
	A.foot:SetPoint("TOPLEFT", box, "BOTTOMLEFT", d.foot.x, d.foot.up)
	A.foot:SetSize(d.foot.w, d.foot.h)
	local f = d.foot.box
	A.foot:SetTexCoord(f[1] / aw, f[3] / aw, f[2] / ah, f[4] / ah)
end

--------------------------------------------------------------------------------
-- Building the scroll (at the first tag or talk)
--------------------------------------------------------------------------------
local EndByPlayer   -- (below)

local function Build()
	if V.box then
		return
	end
	V.ruler = { frame = CreateFrame("Frame", nil, UIParent) }
	V.ruler.frame:SetSize(1, 1)
	V.ruler.frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 0, 0)
	V.ruler.frame:Hide()

	local box = CreateFrame("Frame", "MelloUITalkScroll", UIParent)
	box:SetFrameStrata(Render.STRATA.page)   -- (Render.Strata: the tag under every window, a page over them)
	box:SetSize(TB.tag.w, L.ROLLED)
	box:SetClampedToScreen(true)
	if box.SetClampRectInsets then
		box:SetClampRectInsets(-L.EDGE_SIDE, L.EDGE_SIDE, L.EDGE_ROOM, -L.EDGE_ROOM)
	end
	box:EnableMouse(true)
	box:Hide()
	V.box = box
	if MelloUI.Shade and MelloUI.Shade.Band then
		V.shade = MelloUI.Shade:Band(box, { colour = "innerPanel", alpha = 0.55, feather = 12, featherY = 10,
			layer = "BACKGROUND", sublevel = -8 })
		V.shade:Anchor(box, -6, 0)
	end
	-- the scroll's sheet (Render.Size, Render.Material); its rollers are over the page (below)
	V.art = { sheet = box:CreateTexture(nil, "BACKGROUND", nil, -6), more = box:CreateTexture(nil, "BACKGROUND", nil, -6) }

	local clip = CreateFrame("Frame", nil, box)
	clip:SetAllPoints(box)
	clip:SetClipsChildren(true)
	V.clip = clip

	-- the tag: ChatGPT's small scroll, on it his mark, "Talk", the key
	local tag = CreateFrame("Frame", nil, box)
	tag:SetPoint("TOPLEFT", box, "TOPLEFT", 0, 0)
	tag:SetSize(TB.tag.w, TB.tag.h)
	tag.art = tag:CreateTexture(nil, "BACKGROUND", nil, -5)
	BH.Whole(tag.art, "talk_tag")
	tag.line = CreateFrame("Frame", nil, tag)
	tag.line:SetSize(TB.tag.w, L.TAG_LINE)
	tag.mark = Parts.Mark(tag.line, L.TAG_ICON)
	tag.word = Parts.Text(tag.line, "tag")
	tag.word:SetWordWrap(false)
	tag.word:SetJustifyV("MIDDLE")
	tag.cap = Parts.Cap(tag.line)
	tag:Hide()
	V.tag = tag

	-- the page: its body in a view that scrolls when it is long, its buttons under it; the shop's head over the view
	local page = CreateFrame("Frame", "MelloUITalkScrollPage", clip)
	page:SetPoint("TOPLEFT", clip, "TOPLEFT", 0, 0)
	page:SetWidth(L.W)
	page:SetHeight(L.SMALL)
	page:Hide()
	V.page = page
	local head = CreateFrame("Frame", nil, page)
	head:SetPoint("TOPLEFT", page, "TOPLEFT", 0, 0)
	head:SetSize(L.W, 1)
	V.head = head
	local view = CreateFrame("Frame", nil, page)
	view:SetPoint("TOPLEFT", page, "TOPLEFT", 0, 0)
	view:SetWidth(L.W)
	view:SetClipsChildren(true)
	Perf.SetScript(view, "OnMouseWheel", function(_, delta)
		Shop.AskOff()   -- (the how-many box hangs under a ware's row: away as the list is wheeled)
		Render.StepBy(-(Number(delta) or 0))
	end)
	view:EnableMouseWheel(false)
	V.view = view
	local body = CreateFrame("Frame", nil, view)
	body:SetWidth(L.W)
	body:SetPoint("TOPLEFT", view, "TOPLEFT", 0, 0)
	V.body = body
	local foot = CreateFrame("Frame", nil, page)
	foot:SetPoint("TOPLEFT", view, "BOTTOMLEFT", 0, 0)
	foot:SetWidth(L.W)
	foot:SetHeight(L.PAD_B)
	V.foot = foot

	-- ChatGPT's wax seal of a quest taken or handed in, over the page
	local fl = CreateFrame("Frame", nil, clip)
	fl:SetAllPoints(clip)
	fl:SetFrameLevel(page:GetFrameLevel() + 20)
	fl.seal = fl:CreateTexture(nil, "ARTWORK")
	BH.Whole(fl.seal, "talk_seal")
	fl.title = Parts.Text(fl, "seal", "CENTER")
	fl.title:SetWordWrap(false)
	fl.gain = Parts.Text(fl, "gain", "CENTER")
	fl.gain:SetWordWrap(false)
	fl:Hide()
	V.fl = fl

	-- the rollers, over the page's ends: what rolls under them is out of sight
	local top = CreateFrame("Frame", nil, box)
	top:SetAllPoints(box)
	top:SetFrameLevel(box:GetFrameLevel() + 40)
	V.art.top = top:CreateTexture(nil, "ARTWORK", nil, 0)
	V.art.foot = top:CreateTexture(nil, "ARTWORK", nil, 1)
	V.top = top

	-- Escape ends the talk (the page in UISpecialFrames: the game hides it; hidden, the game passes it by), the
	-- number keys pick a line
	if type(UISpecialFrames) == "table" then
		tinsert(UISpecialFrames, "MelloUITalkScrollPage")
	end
	Perf.SetScript(page, "OnHide", function(self)
		if not S.guard and S.mode == "page" then
			if not self:IsShown() then
				-- (Escape hid the page itself: shown again, so its words roll up with the scroll)
				S.guard = true
				self:Show()
				S.guard = false
			end
			EndByPlayer()
		end
	end)
	local G = rawget(MelloUI, "Gamepad")
	if G and G.Window then
		G.Window(page, { back = function()
			EndByPlayer()
			return true
		end, first = function()
			return Buttons[1] or Rows[1]
		end })
	end
	MelloUI:On("parchment", Shared("'parchment' on the bus (the talk scroll)", function(area)
		if area == "bubble" then
			Render.Material()
			Render.Again()
		end
	end), M)
	Render.Material()
end

--------------------------------------------------------------------------------
-- The motion: one move at a time, every step set from this file's numbers
--------------------------------------------------------------------------------
local Move = {}

local function Clamp(v)
	return v <= 0 and 0 or (v >= 1 and 1 or v)
end
-- a soft spring: a little past its end, then back
local function Spring(u)
	u = Clamp(u) - 1
	return 1 + 2.2 * u * u * u + 1.2 * u * u
end
local function InQuad(u)
	u = Clamp(u)
	return u * u
end
local function OutCubic(u)
	u = 1 - Clamp(u)
	return 1 - u * u * u
end

-- the laid parts rising in, the first at `t0`
function Move.Rise(t0, t)
	local n = Lay.n
	local step = n > 1 and math.min(T.RISE_STEP, T.RISE_ALL / (n - 1)) or 0
	for i = 1, n do
		Lay.Rise(Lay.els[i], OutCubic((t - (t0 + T.RISE_AT + (i - 1) * step)) / T.RISE))
	end
end

function Move.Lay()
	local page = X.page
	if page.kind == "tag" then
		X.w1, X.h1 = Render.Tag(page.mark)
	else
		X.w1, X.h1 = Render.Page(page)
	end
	for i = 1, Lay.n do
		Lay.Rise(Lay.els[i], 0)
	end
end

-- one step of the move that runs, `share` of its time gone
function Move.Step(_, share)
	local t = share * X.total
	local kind = X.kind
	if kind == "show" then
		V.box:SetAlpha(Clamp(t / T.SHOW_FADE))
		Render.Size(X.w1, L.ROLLED + (X.h1 - L.ROLLED) * Spring(t / T.SHOW))
		Move.Rise(0, t)
	elseif kind == "morph" then
		local swapAt = T.OUT + X.roll
		if t < swapAt and not X.swapped then
			X.holder:SetAlpha(1 - Clamp(t / T.OUT))
			if X.roll > 0 and t > T.OUT then
				Render.Size(X.w0, X.h0 + (L.ROLLED - X.h0) * InQuad((t - T.OUT) / X.roll))
			end
			return
		end
		if not X.swapped then
			X.swapped = true
			X.from = X.roll > 0 and L.ROLLED or X.h0
			S.page = X.page
			Move.Lay()
			V.tag:SetAlpha(1)
			V.page:SetAlpha(1)
		end
		local u = Spring((t - swapAt) / T.OPEN)
		-- (a tag into another tag grows to its width; a page is as wide as ChatGPT's scroll at once)
		Render.Size(X.tags and (X.w0 + (X.w1 - X.w0) * u) or X.w1, X.from + (X.h1 - X.from) * u)
		Move.Rise(swapAt, t)
	elseif kind == "close" then
		if t < X.roll then
			Render.Size(X.w0, X.h0 + (L.ROLLED - X.h0) * InQuad(t / X.roll))
		else
			Render.Size(X.w0, X.roll > 0 and L.ROLLED or X.h0)
			V.box:SetAlpha(1 - Clamp((t - X.roll) / T.CLOSE_FADE))
		end
	end
end

function Move.Done()
	if not X.running then
		return
	end
	X.running = false
	local kind = X.kind
	if kind == "close" then
		S.guard = true
		V.box:Hide()
		V.page:Hide()
		V.tag:Hide()
		S.guard = false
		V.box:SetAlpha(1)
		S.mode, S.page = "hidden", nil
	else
		V.box:SetAlpha(1)
		V.tag:SetAlpha(1)
		V.page:SetAlpha(1)
		Render.Size(X.w1, X.h1)
		for i = 1, Lay.n do
			Lay.Rise(Lay.els[i], 1)
		end
	end
	local after = X.after
	X.after = nil
	if after then
		after()
	end
	if Shop.stale and not X.running then
		Shop.Changed()   -- (the shop's list changed while the scroll moved: read now)
	end
	if S.stale and not X.running then
		Render.Quest()   -- (a quest's items came while the scroll moved: read now)
	end
end

-- the running move ended where it was going, at once
function Move.Finish()
	if X.running then
		Anim:Stop(V.box, "drive")
		Move.Step(V.box, 1)
		Move.Done()
	end
end

function Move.Start(kind, total, after)
	X.kind, X.total, X.after, X.running = kind, total, after, true
	if (M.db and M.db.motion == false) or Anim.reduceMotion then
		Move.Step(V.box, 1)
		Move.Done()
	else
		Anim:Drive(V.box, Move.Step, total, "linear", Move.Done)
	end
end

-- the scroll onto `page` (a page or the tag): shown where none was, else rolled over from what it shows
function Move.To(page, after)
	Move.Finish()
	X.page = page
	if S.mode == "hidden" then
		S.page = page
		S.mode = page.kind == "tag" and "tag" or "page"
		Parts.tries = 0   -- (a new show: its timed asks for the faces anew)
		Move.Lay()
		V.box:SetAlpha(0)
		Render.Size(X.w1, L.ROLLED)
		V.box:Show()
		Move.Start("show", T.SHOW + T.RISE_AT + T.RISE_ALL + T.RISE, after)
		return
	end
	X.w0, X.h0, X.swapped = S.w, S.h, false
	X.tags = S.mode == "tag" and page.kind == "tag"
	X.roll = S.h > L.SMALL and T.ROLL or 0
	X.holder = S.mode == "tag" and V.tag or V.page
	S.mode = page.kind == "tag" and "tag" or "page"
	Move.Start("morph", T.OUT + X.roll + T.OPEN + T.RISE_AT + T.RISE_ALL + T.RISE, after)
end

function Move.Close(after)
	Move.Finish()
	if S.mode == "hidden" then
		if after then
			after()
		end
		return
	end
	X.w0, X.h0 = S.w, S.h
	X.roll = S.h > L.SMALL and T.CLOSE_ROLL or 0
	Move.Start("close", X.roll + T.CLOSE_FADE, after)
end

--------------------------------------------------------------------------------
-- The wax seal: a quest taken or handed in
--------------------------------------------------------------------------------
local Seal = { total = 0, lines = 1 }

function Seal.Step(fl, share)
	local t = share * Seal.total
	V.page:SetAlpha(1 - (1 - T.DIMMED) * Clamp(t / T.DIM))
	local k = Clamp(t / T.SEAL)
	local size = L.SEAL * (2 - Spring(k))
	fl.seal:SetSize(size, size)
	fl.seal:SetAlpha(k)
	fl.seal:SetRotation(math.rad(20 - 13 * OutCubic(k)))
	local out = 1 - Clamp((t - (Seal.total - T.FL_OUT)) / T.FL_OUT)
	for i, fs in ipairs({ fl.title, fl.gain }) do
		local r = OutCubic((t - (T.FL_AT + i * T.FL_STEP)) / T.FL_RISE)
		fs:SetAlpha(r)
		fs:ClearAllPoints()
		fs:SetPoint("TOP", fl, "TOP", 0, -(Seal.y + L.SEAL + L.FL_GAP + (i - 1) * (L.FL_TITLE + L.FL_GAP)) - 6 * (1 - r))
	end
	fl:SetAlpha(out)
end

function Seal.Done()
	if not S.flourish then
		return
	end
	S.flourish = false
	V.fl:Hide()
	local after = S.after
	S.after = nil
	if after then
		after()
	end
end

-- kind: "accept" | "done"; gain: the line under it (what a quest handed in gave)
function Seal.Play(kind, gain)
	if S.mode ~= "page" or not V.box then
		return
	end
	Move.Finish()
	local fl = V.fl
	S.flourish = true
	fl.title:SetText(kind == "accept" and Word("QUEST_ACCEPTED", "Quest accepted") or Word("QUEST_COMPLETE", "Quest complete"))
	fl.title:SetTextColor(Ink("mark"))
	fl.gain:SetText(gain or "")
	fl.gain:SetTextColor(Ink("title"))
	local block = L.SEAL + L.FL_GAP + L.FL_TITLE + (gain and (L.FL_GAP + L.FL_LINE) or 0)
	Seal.y = math.max((S.h - block) / 2, 4)
	fl.seal:ClearAllPoints()
	fl.seal:SetPoint("CENTER", fl, "TOP", 0, -(Seal.y + L.SEAL / 2))
	fl:SetAlpha(1)
	fl:Show()
	Seal.total = (kind == "accept" and T.FL_ACCEPT or T.FL_DONE) + T.FL_OUT
	MelloUI:PlayGameSound(SOUNDKIT and (kind == "accept" and SOUNDKIT.IG_QUEST_LIST_SELECT or SOUNDKIT.IG_QUEST_LIST_COMPLETE))
	if (M.db and M.db.motion == false) or Anim.reduceMotion then
		-- (no motion: the seal stands still for its time)
		Seal.Step(fl, (Seal.total - T.FL_OUT) / Seal.total)
		C_Timer.After(Seal.total, Seal.Done)
	else
		Anim:Drive(fl, Seal.Step, Seal.total, "linear", Seal.Done)
	end
end

--------------------------------------------------------------------------------
-- Where the scroll stands
--------------------------------------------------------------------------------
local function Place(plate)
	if PadOn() then
		plate = nil   -- (the pad's navigation reads its controls' places: beside a nameplate they are secret)
	end
	local box = V.box
	S.adrift = nil
	if S.placed and S.plate == plate then
		return
	end
	S.placed, S.plate = true, plate
	box:ClearAllPoints()
	-- (by the middle of its left edge: the tag grows into the page to the right, up and down, its pointer staying
	-- on him. Beside a nameplate nothing keeps a tall page inside the screen: the box is a restricted region, neither
	-- measured nor clamped, and no frame may hang by his plate and by a place of UIParent's at once -- the game
	-- refuses it, "SetPoint would result in anchor family connection", seen in the test client 2026-12-09)
	if plate then
		box:SetPoint("LEFT", plate, "CENTER", L.OFF_X, L.OFF_Y)
	else
		MelloUI:PlayPoint(box, "LEFT", "CENTER", L.HOME_X, L.HOME_Y)
	end
end

--------------------------------------------------------------------------------
-- The tag: who is in reach
--------------------------------------------------------------------------------
local Tag = {}

-- the soft target's mark and nameplate when the tag may stand there, else nil
function Tag.Wanted()
	local db = M.db
	-- (Shop.window: the game's shop window stands open at the player's ask -- no tag beside it)
	if not (active and db and db.tag) or S.source or S.endAt or S.flourish or S.preview or Shop.window then
		return nil
	end
	local mark = Soft.Mark()
	if mark == nil then
		return nil
	end
	local plate = PlateOf(SOFT_UNIT)
	if not plate then
		return nil
	end
	return mark, plate
end

-- his reach is read while a friendly NPC is the soft target (the game picks him well before he is in reach and
-- tells nothing as you walk up): a few reads a second, none while no one is picked
local Reader_OnUpdate = Shared("OnUpdate of the talk scroll's reach reader", function(self, elapsed)
	Tag.wait = (Tag.wait or 0) + elapsed
	if Tag.wait < T.READ then
		return
	end
	Tag.wait = 0
	if not active or not Soft.Talkable(SOFT_UNIT) then
		self:Hide()
		return
	end
	Tag.Evaluate(true)
end, "script")

function Tag.Watch()
	local on = (active and M.db and M.db.tag and Soft.Talkable(SOFT_UNIT)) and true or false
	if on and not Tag.reader then
		Tag.reader = CreateFrame("Frame")
		Tag.reader:Hide()
		Perf.SetScript(Tag.reader, "OnUpdate", Reader_OnUpdate)
	end
	if Tag.reader then
		Tag.wait = 0
		Tag.reader:SetShown(on)
	end
end

-- read: from the reach reader -- the tag comes or goes only at the second read that says so (at the edge of reach
-- one read flickers)
function Tag.Evaluate(read)
	if not active or S.source or S.endAt or S.flourish or S.preview then
		return
	end
	local mark, plate = Tag.Wanted()
	if read then
		if (mark ~= nil) == (S.mode == "tag") then
			Tag.turns = 0
		else
			Tag.turns = (Tag.turns or 0) + 1
			if Tag.turns < 2 then
				return
			end
			Tag.turns = 0
		end
	else
		Tag.turns = 0
		Tag.Watch()
	end
	if mark == nil then
		GameIcon(nil)
		if S.mode == "tag" then
			Move.Close()
		end
		return
	end
	Build()
	GameIcon(plate)
	if S.mode == "tag" and S.plate == plate and S.page and S.page.mark == mark then
		return
	end
	if S.mode == "tag" and S.plate ~= plate then
		-- (another NPC: the tag there at once)
		Move.Finish()
		S.guard = true
		V.box:Hide()
		S.guard = false
		S.mode, S.page = "hidden", nil
	end
	Place(plate)
	Move.To({ kind = "tag", mark = mark })
end

--------------------------------------------------------------------------------
-- The talk: opening a page, ending
--------------------------------------------------------------------------------
local Talk = {}

function Talk.Plate()
	return PlateOf("npc") or PlateOf("questnpc")
end

-- who a unit is (the game's own id of it); nil where the game keeps it to itself
function Talk.Who(unit)
	local id = Call(UnitGUID, unit)
	return type(id) == "string" and id or nil
end

-- whether a unit may be the NPC of the talk shown or just ended: no only where both are known and differ
function Talk.Same(unit)
	local now = Talk.Who(unit)
	return S.guid == nil or now == nil or now == S.guid
end

-- 1 to 9 pick a line while a page shows: MelloUI's one keyboard, borrowed (MelloUI:LendKeyboard: never in a fight,
-- never over another borrower); every other key stays the game's
local function Key(key)
	local n = (type(key) == "string" and #key == 1) and tonumber(key) or nil
	local row = n and S.mode == "page" and Rows[n] or nil
	if row and row:IsShown() and S.source and not S.flourish and not (X.running and not Talk.Ready()) then
		Click(row.act, row.id)
		return true
	end
	return false
end

-- the lines on the scroll are the page's own (not the one before it, still rolling away)
function Talk.Ready()
	return not X.running or X.kind == "show" or (X.kind == "morph" and X.swapped) or false
end

function Talk.Keys(on)
	if on and M.db and M.db.keys ~= false and not MelloUI.InCombat() and MelloUI.LendKeyboard then
		MelloUI:LendKeyboard(Key, { polite = true })
	elseif MelloUI.TakeBackKeyboard then
		MelloUI:TakeBackKeyboard(Key)
	end
end

function Talk.Show()
	local page = S.pending
	S.pending = nil
	if not page then
		return
	end
	Build()
	local fresh = S.mode ~= "page" or S.preview
	if S.mode == "hidden" or S.mode == "tag" or S.preview then
		S.preview = false   -- (a talk over the Play's sample page: his page, beside him)
		Place(Talk.Plate())
	end
	GameIcon(S.plate)
	S.choice = page.kind == "reward" and S.choice or nil
	if fresh then
		MelloUI:PlayGameSound(SOUNDKIT and SOUNDKIT.IG_QUEST_LIST_OPEN)
	end
	Move.To(page)
	Talk.Keys(true)
end

-- a page of the game's talk: shown now, or after the seal that plays
function Talk.Open(page)
	Shop.AskOff()
	S.source, S.endAt, S.pending = page.source, nil, page
	S.guid = Talk.Who("npc") or Talk.Who("questnpc")
	if S.flourish then
		S.after = Talk.Show
	else
		Talk.Show()
	end
end

-- the scroll leaves the talk: rolled over into the tag where he still is in reach, else rolled up
function Talk.Leave()
	Shop.AskOff()
	S.source, S.endAt, S.pending, S.choice = nil, nil, nil, nil
	Talk.Keys(false)
	if not V.box or S.mode ~= "page" then
		Tag.Evaluate()
		return
	end
	MelloUI:PlayGameSound(SOUNDKIT and SOUNDKIT.IG_QUEST_LIST_CLOSE)
	local mark, plate = Tag.Wanted()
	if mark ~= nil and plate == S.plate then
		Move.To({ kind = "tag", mark = mark })
	else
		GameIcon(nil)
		Move.Close(Tag.Evaluate)
	end
end

local Linger = Shared("the talk scroll: a talk's end, unless a page followed", function()
	if S.endAt and GetTime() >= S.endAt - 0.01 then
		if S.flourish then
			S.after = Talk.Leave
		else
			Talk.Leave()
		end
	end
end)

-- the game ended a talk (`source`): the scroll waits a moment for the page that follows
function Talk.End(source)
	if S.source ~= source then
		return
	end
	S.endAt = GetTime() + T.LINGER
	C_Timer.After(T.LINGER, Linger)
end

-- the game's shop window still open a moment after the visit was ended here (the game did not shut it): never left
-- open unseen -- its veil off
local StillOpen = Shared("the talk scroll: the shop window still open after the visit's end", function()
	local game = rawget(_G, "MerchantFrame")
	if game and Shop.veil.on and S.source ~= "merchant" and Call(game.IsShown, game) == true then
		Shop.window = true
		Shop.Unveil(game)
	end
end)

-- the player ends it: Farewell, Decline, Escape, B on a pad
function EndByPlayer()
	local source = S.source
	if not source then
		return
	end
	S.source = nil
	MelloUI:PlayGameSound(SOUNDKIT and SOUNDKIT.IG_QUEST_CANCEL)
	if source == "gossip" then
		if C_GossipInfo and C_GossipInfo.CloseGossip then
			C_GossipInfo.CloseGossip()
		end
	elseif source == "merchant" then
		Shop.Listen(false)
		local close = rawget(_G, "CloseMerchant")
		if close then
			close()   -- (the game then shuts its veiled window: Shop.Hidden gives its size back)
		end
		C_Timer.After(T.SHUT, StillOpen)
	elseif CloseQuest then
		CloseQuest()
	end
	Talk.Leave()
end

--------------------------------------------------------------------------------
-- The shop on the scroll
--
-- The game's shop window opens as it always does (its own code, untouched: the bags open with it, a right click in
-- a bag sells, closing it ends the visit) and is veiled while the scroll shows the goods: as small as a frame gets
-- and unseen, as the Book veils the game's profession window (MelloUI_Book/BookProfessions.lua). Its size is the
-- game's to guard in a fight, so a shop opened in one is the game's window; so it is with a pad (the Gamepad UI
-- walks the game's window) and with the option off. What the game lays while it is veiled, it lays at that size: as
-- the veil comes off, its place (KeepPlace), its painted backgrounds (the kit's scale call) and what it sized from
-- a text (Relay: the tabs, the prices, your money) are laid again at its own.
--------------------------------------------------------------------------------
local function VeilLay(game)
	local v = Shop.veil
	if not v.on or v.laying then
		return
	end
	v.laying = true
	local small = (Number(Call(game.GetScale, game)) or 1) <= 0.002
	if not small and not MelloUI.InCombat() then
		game:SetScale(0.001)
		small = true
	end
	-- (a window the game sized again in a fight keeps its own look: veiled at its size it would take the mouse unseen)
	local want = small and 0 or (v.alpha or 1)
	if (Number(Call(game.GetAlpha, game)) or 0) ~= want then
		game:SetAlpha(want)
	end
	v.laying = nil
end

-- the scale the game's window had when it was last anchored: the game's panel manager lays a panel's offsets in the
-- panel's own units at its scale then (UIParentPanelManager.lua's UpdateUIPanelPositions: (leftOffset + xOff) / scale)
-- -- read here, never written
function Shop.Anchored(game)
	Shop.veil.laidAt = Number(Call(game.GetScale, game))
end

-- (the brain's find, 2026-12-09: "Buy back (opens the shop window)" left the window shown at left 16000, top -114920)
-- laid under the veil, a thousandth, its offsets read a thousand times too far once its own scale is back: each anchor
-- scaled by the scale it was laid at over the scale it has now stands where the game laid it on the screen. The
-- window's own anchors, once, as the veil comes off (never on a path the game runs; nothing of the panel manager run)
local place = {}
local function KeepPlace(game, from, to)
	if not (from and to) or to <= 0 or math.abs(from - to) < 1e-6 then
		return
	end
	local n = Number(Call(game.GetNumPoints, game)) or 0
	local k = from / to
	for i = 1, n do
		local ok, point, rel, relPoint, x, y = pcall(game.GetPoint, game, i)
		if not ok or Secret(point) or Secret(relPoint) or Secret(x) or Secret(y) or type(point) ~= "string" then
			wipe(place)
			return   -- (a place that cannot be read is left as the game holds it)
		end
		place[i] = place[i] or {}
		local p = place[i]
		p[1], p[2], p[3], p[4], p[5] = point, rel, relPoint, (Number(x) or 0) * k, (Number(y) or 0) * k
	end
	if n > 0 then
		game:ClearAllPoints()
		for i = 1, n do
			local p = place[i]
			game:SetPoint(p[1], p[2], p[3], p[4], p[5])
		end
	end
	wipe(place)
end

-- (the VM's game, 2026-12-09: the window opened from "Buy back" stood in its place, but its first tab was 16020 units
-- wide -- the Buyback tab past the screen's edge -- and no card had a price) what the game sizes from a text's width
-- it sized under the veil too, where a text measures about a thousand times its width: its tabs on their show
-- (SharedUIPanelTemplates.lua's PanelTemplates_TabResize), its coins on each update (MoneyFrame.lua's
-- MoneyFrame_Update -- a price that seemed too wide for its card lost its coins -- and AltCurrencyFrame_Update). Laid
-- again as the veil comes off a shown window, by the game's own rules and numbers in those files, with the widgets'
-- own calls: no function of the game's run, no key written. The game lays them itself again at its next update.
local Relay = {
	TAB_PAD = 20,                       -- SharedUIPanelTemplates.lua's TAB_SIDES_PADDING (a local there)
	HEIGHT = 28, HEIGHT_SMALL = 13,     -- MoneyFrame.lua's MONEY_FRAME_HEIGHT and _SMALL (locals there)
	COPPER_AT = -13,                    -- the copper coin's place in from its frame's right edge (MoneyFrame_Update)
}

local function Const(name, fallback)
	return Number(rawget(_G, name)) or fallback
end

-- a tab as wide as its label, as the tab's own show makes it (PanelTemplates_TabResize with its owner's numbers)
function Relay.Tab(game, tab)
	local text, left, right = tab.Text, tab.Left, tab.Right
	if not (text and left and right) or Call(tab.IsShown, tab) ~= true then
		return
	end
	text:SetWidth(0)
	local label = Number(Call(text.GetStringWidth, text))
	if not label then
		return
	end
	local pad = Relay.TAB_PAD + (Number(game.tabPadding) or 0)
	local width = label + pad
	local most = Number(game.maxTabWidth)
	local least = Number(game.minTabWidth) or ((Number(Call(left.GetWidth, left)) or 0) + (Number(Call(right.GetWidth, right)) or 0))
	if most and width > most then
		width = most
	elseif width < least then
		width = least
	end
	text:SetWidth(width - pad)
	tab:SetWidth(width)
end

-- one coin as wide as its number and its picture (none in the colour-blind letters)
local function Coin(coin, icon)
	coin:SetWidth((Number(Call(coin.GetTextWidth, coin)) or 0) + icon)
	coin:Show()
end

-- a money frame's coins as MoneyFrame_Update lays them, their numbers as the game wrote them
function Relay.Coins(frame)
	local info = frame and frame.info
	local gold, silver, copper = frame and frame.GoldButton, frame and frame.SilverButton, frame and frame.CopperButton
	local money = frame and Number(frame.staticMoney)
	if type(info) ~= "table" or not (gold and silver and copper and money) or Call(frame.IsShown, frame) ~= true then
		return
	end
	local k = Number(frame.userScaledTextScale) or 1
	local icon = (frame.small and Const("MONEY_ICON_WIDTH_SMALL", 13) or Const("MONEY_ICON_WIDTH", 19)) * k
	local spacing = (frame.small and Const("MONEY_BUTTON_SPACING_SMALL", -4) or Const("MONEY_BUTTON_SPACING", -4)) * k
	local drawn = frame.colorblind and 0 or icon
	Coin(gold, drawn)
	Coin(silver, drawn)
	Coin(copper, drawn)
	local most = Number(frame.maxDisplayWidth)
	if not info.collapse and not most then
		return
	end
	local perSilver = Const("COPPER_PER_SILVER", 100)
	local perGold = perSilver * Const("SILVER_PER_GOLD", 100)
	local g = math.floor(money / perGold)
	local s = math.floor((money - g * perGold) / perSilver)
	local c = money % perSilver
	local width, lower, truncate, tip = icon, false, false, false
	local wide = Const("COIN_BUTTON_WIDTH", 32)
	if g > 0 then
		width = width + (Number(Call(gold.GetWidth, gold)) or 0)
		lower, truncate = info.showSmallerCoins and true or false, info.truncateSmallCoins and true or false
	else
		gold:Hide()
	end
	gold:ClearAllPoints()
	local hideSilver = true
	if s > 0 or lower then
		hideSilver = false
		if lower and info.fixedWidth then
			silver:SetWidth(wide)
		end
		local w = Number(Call(silver.GetWidth, silver)) or 0
		gold:SetPoint("RIGHT", silver, "LEFT", spacing, 0)
		if Call(gold.IsShown, gold) == true then
			w = w - spacing
		end
		lower = lower or (info.showSmallerCoins and true or false)
		if most and width + w > most then
			hideSilver, tip = true, true
		else
			width = width + w
		end
	end
	if hideSilver then
		silver:Hide()
		gold:SetPoint("RIGHT", silver, "RIGHT", 0, 0)
	end
	-- (FormattingUtil.lua's FormatDisplayCopper: no copper past the gold a reward's copper is left out at)
	local consts = rawget(_G, "Constants")
	local past = type(consts) == "table" and type(consts.MoneyFormattingConstants) == "table"
		and Number(consts.MoneyFormattingConstants.GOLD_REWARD_THRESHOLD_TO_HIDE_COPPER)
	if info.checkGoldThreshold and past and g > past then
		c = 0
	end
	silver:ClearAllPoints()
	local hideCopper = true
	local forced = frame.lastArgForceShow or frame.forceShow
	if (c > 0 or lower or info.showSmallerCoins == "Backpack" or forced) and not truncate then
		hideCopper = false
		if lower and info.fixedWidth then
			copper:SetWidth(wide)
		end
		local w = Number(Call(copper.GetWidth, copper)) or 0
		silver:SetPoint("RIGHT", copper, "LEFT", spacing, 0)
		if Call(silver.IsShown, silver) == true or Call(gold.IsShown, gold) == true then
			w = w - spacing
		end
		if most and width + w > most then
			hideCopper, tip = true, true
		else
			width = width + w
		end
	end
	if hideCopper then
		copper:Hide()
		silver:SetPoint("RIGHT", copper, "RIGHT", 0, 0)
	end
	copper:ClearAllPoints()
	copper:SetPoint("RIGHT", frame, "RIGHT", Relay.COPPER_AT, 0)
	local prefix, suffix = frame.PrefixText, frame.SuffixText
	if type(prefix) == "table" and Call(prefix.IsShown, prefix) == true then
		copper:ClearAllPoints()
		copper:SetPoint("RIGHT", prefix, "RIGHT", width, 0)
		width = width + (Number(Call(prefix.GetWidth, prefix)) or 0)
	end
	if type(suffix) == "table" and Call(suffix.IsShown, suffix) == true then
		width = width + (Number(Call(suffix.GetWidth, suffix)) or 0)
	end
	frame:SetSize(width, (frame.small and Relay.HEIGHT_SMALL or Relay.HEIGHT) * k)
	-- (the coins take the pointer for the whole sum's tooltip only while a coin is left out)
	if most and not info.canPickup and (Call(gold.IsMouseEnabled, gold) == true) ~= tip then
		gold:EnableMouse(tip)
		silver:EnableMouse(tip)
		copper:EnableMouse(tip)
	end
end

-- a token price's button as wide as its number and its picture (AltCurrencyFrame_Update)
function Relay.Token(button)
	if button and Call(button.IsShown, button) == true then
		button:SetWidth((Number(Call(button.GetTextWidth, button)) or 0) + Const("MONEY_ICON_WIDTH_SMALL", 13))
	end
end

function Relay.Window(game)
	if type(game.Tabs) == "table" then
		for _, tab in ipairs(game.Tabs) do
			Relay.Tab(game, tab)
		end
	end
	local rows = math.max(Const("MERCHANT_ITEMS_PER_PAGE", 10), Const("BUYBACK_ITEMS_PER_PAGE", 12))
	for i = 1, rows do
		Relay.Coins(rawget(_G, "MerchantItem" .. i .. "MoneyFrame"))
		for j = 1, Const("MAX_ITEM_COST", 3) do
			Relay.Token(rawget(_G, "MerchantItem" .. i .. "AltCurrencyFrameItem" .. j))
		end
	end
	Relay.Coins(rawget(_G, "MerchantBuyBackItemMoneyFrame"))
	Relay.Coins(rawget(_G, "MerchantMoneyFrame"))
end

-- the veil off: the window's own size and look back (in a fight: at its end)
function Shop.Unveil(game)
	local v = Shop.veil
	if not v.on then
		return
	end
	if MelloUI.InCombat() then
		v.due = true
		pcall(watcher.RegisterEvent, watcher, "PLAYER_REGEN_ENABLED")
		return
	end
	v.on, v.due = nil, nil
	v.laying = true
	-- (the user in the game, 2026-12-07: the window opened from the scroll's line was "a invisible window" -- its
	-- painted backgrounds had been laid for the veil's size, a thousandth, and nothing laid them again at its own:
	-- the kit's scale call does, Core/Schedule.lua's SetFrameScale)
	if Kit and Kit.SetFrameScale then
		Kit:SetFrameScale(game, v.scale or 1)
	else
		game:SetScale(v.scale or 1)
	end
	KeepPlace(game, v.laidAt, Number(Call(game.GetScale, game)))
	if Call(game.IsShown, game) == true then
		Relay.Window(game)   -- (a window going away is laid by the game at its next show)
		-- (the VM's game, 2026-12-09: the merchant's text tabs hung under the painting, the first under its brass
		-- corner) the window's painted shell, laid under the veil at a thousandth, made no room for the bottom tabs, and
		-- nothing lays it again as the scale comes back (no size, show or tab change): laid again here at the window's
		-- own scale, by the shell's own call (Kit.BookWindow's dress, d:Lay)
		local BW = Kit and Kit.BookWindow
		local dress = BW and BW.dressOf and BW.dressOf[game]
		if dress and dress.on and dress.Lay then
			dress:Lay()
		end
	end
	game:SetAlpha(v.alpha or 1)
	v.laying = nil
end

-- the game's window hid (the visit's end): its veil goes with it
function Shop.Hidden(game)
	if Shop.veil.on then
		Shop.Unveil(game)
	end
end

function Shop.Veil(game)
	local v = Shop.veil
	if not v.on then
		-- (a window fading in: its look is where the fade was going)
		local to = Anim.Target and Anim:Target(game, "alpha")
		if to then
			Anim:Stop(game, "alpha")
		end
		local alpha = Number(to) or Number(Call(game.GetAlpha, game)) or 1
		local scale = Number(Call(game.GetScale, game)) or 1
		v.alpha = alpha > 0.05 and alpha or 1
		v.scale = scale > 0.002 and scale or 1
		v.on, v.due = true, nil
		if not v.hooked then
			v.hooked = true
			-- (anchored before this first veil: at the scale it has now)
			v.laidAt = scale
			hooksecurefunc(game, "SetAlpha", VeilLay)
			hooksecurefunc(game, "SetScale", VeilLay)
			hooksecurefunc(game, "SetPoint", Shop.Anchored)
			game:HookScript("OnHide", Shop.Hidden)
		end
	end
	VeilLay(game)
end

function Shop.Listen(on)
	for _, event in ipairs(SHOP_EVENTS) do
		if on then
			pcall(watcher.RegisterEvent, watcher, event)
		else
			watcher:UnregisterEvent(event)
		end
	end
	if not on then
		Shop.Wait(false)
	end
end

-- the page lacks wares (`on`): the items' data heard until each is read; off when the list is whole or the shop shut
function Shop.Wait(on)
	on = on and true or false
	if on == Shop.waiting then
		return
	end
	Shop.waiting = on
	if on then
		pcall(watcher.RegisterEvent, watcher, SHOP_INFO)
	else
		watcher:UnregisterEvent(SHOP_INFO)
	end
end

-- an item's data came while wares were missing: one read of the list for a burst of them (T.INFO), never one each
function Shop.Arrived()
	if Shop.due then
		return
	end
	Shop.due = true
	C_Timer.After(T.INFO, Shop.Due)
end

function Shop.Due()
	Shop.due = false
	if Shop.waiting then
		Shop.reads = Shop.reads + 1   -- (the dump's count)
		Shop.Changed(SHOP_INFO)
	end
end

-- the vendor opened his shop: on the scroll, the game's window veiled under it -- or the game's window as it is
function Shop.Opened()
	Shop.window = false
	local game = rawget(_G, "MerchantFrame")
	local db = M.db
	if not (active and game and db and db.shop ~= false) or PadOn() then
		return
	end
	if MelloUI.InCombat() and not Shop.veil.on then
		return   -- (its size cannot be set now; a veil kept from before the fight still holds)
	end
	Shop.Veil(game)
	Shop.Listen(true)
	Shop.money = Number(Call(GetMoney))
	Shop.stale, Shop.bought.at = false, nil
	local page = Pages.Shop()
	Shop.Wait(page.missing > 0)
	Talk.Open(page)
end

function Shop.Closed()
	Shop.Listen(false)
	local window = Shop.window
	Shop.window = false
	Talk.End("merchant")
	local game = rawget(_G, "MerchantFrame")
	if game and Shop.veil.on and not game:IsShown() then
		Shop.Unveil(game)
	end
	if window then
		Tag.Evaluate()   -- (the game's window stood open at the player's ask: the tag may stand again)
	end
end

-- "+2" rising off a ware's picture as its coin leaves
local function PlusStep(plus, share)
	plus:SetAlpha(share < 0.3 and share / 0.3 or 1 - (share - 0.3) / 0.7)
	plus:ClearAllPoints()
	plus:SetPoint("BOTTOM", plus.icon, "TOP", 0, -8 + 20 * share)
end
local function PlusDone(plus)
	plus:Hide()
end

function Shop.Plus(index, n)
	if (M.db and M.db.motion == false) or Anim.reduceMotion then
		return
	end
	for i = 1, Lay.used.ware or 0 do
		local row = Lay.pools.ware[i]
		if row.index == index and row:IsShown() then
			local plus = V.plus
			if not plus then
				plus = CreateFrame("Frame", nil, row)
				plus:SetSize(1, 1)
				plus.text = Parts.Text(plus, "gain", "CENTER")
				plus.text:SetWordWrap(false)
				plus.text:SetPoint("CENTER", plus, "CENTER", 0, 0)
				V.plus = plus
			end
			plus:SetParent(row)
			plus:SetFrameLevel(row:GetFrameLevel() + 3)
			plus.icon = row.icon
			plus.text:SetText("+" .. n)
			plus.text:SetTextColor(Ink("mark"))
			plus:Show()
			Anim:Drive(plus, PlusStep, T.PLUS, "outCubic", PlusDone)
			return
		end
	end
end

-- the list or your coin changed: the page read and laid again where it stands (during a move: at its end)
function Shop.Changed(event)
	local page = S.page
	if S.source ~= "merchant" or not page or page.kind ~= "shop" or S.mode ~= "page" then
		return
	end
	local money = Number(Call(GetMoney))
	local bought = Shop.bought
	local paid = event == "PLAYER_MONEY" and money and Shop.money and money < Shop.money and bought.at
		and GetTime() - bought.at < T.BOUGHT
	Shop.money = money or Shop.money
	if X.running or S.flourish then
		Shop.stale = true
		return
	end
	Shop.stale = false
	S.page = Pages.Shop()
	Shop.Wait(S.page.missing > 0)
	Render.Again()
	if paid then
		bought.at = nil
		Shop.Plus(bought.index, bought.n)
	end
end

-- the game's own shop window, at the player's ask (buying back, one item repaired, a ware paid in tokens): the
-- veil off, the scroll away; the visit goes on there
function Shop.Window()
	local game = rawget(_G, "MerchantFrame")
	if not game or MelloUI.InCombat() then
		return   -- (its size cannot be given back in a fight)
	end
	Shop.window = true
	Shop.Listen(false)
	Shop.Unveil(game)
	S.source = nil
	Talk.Leave()
end

function Shop.Go()
	local bought = Shop.bought
	local index, count = bought.index, bought.count
	if not index or S.source ~= "merchant" then
		return
	end
	bought.at = GetTime()
	if count then
		BuyMerchantItem(index, count)
	else
		BuyMerchantItem(index)
	end
end

-- a buy sent: `count` of the ware (nil: one, as the game's right click); a costly one asked first, as the game asks
function Shop.Pay(ware, count)
	local bought = Shop.bought
	bought.index, bought.count, bought.n, bought.at = ware.index, count, count or ware.stack, nil
	local total = count and ware.price / ware.stack * count or ware.price
	local high = Number(rawget(_G, "MERCHANT_HIGH_PRICE_COST"))
	if high and total >= high then
		MelloUI:Confirm({ text = Tr("Buy %d x %s for %s?"):format(count or ware.stack, ware.name, Coins(total)),
			accept = Word("PURCHASE", "Buy"), cancel = Word("CANCEL", "Cancel"), onAccept = Shop.Go })
	else
		Shop.Go()
	end
end

--------------------------------------------------------------------------------
-- How many (the user in the game, 2026-12-07: "shift clicking on something does not show me the box to input how
-- many i want to buy, it automatically buys 20"): Shift-click on a ware opens a small box under it, as the game's
-- own shop window does -- the number to type (MelloUI's number box), one step fewer or more, the wheel, what it
-- costs, Buy and Cancel. Enter buys, Escape closes it. From one buy (the game's start) up to a stack, to what your
-- coin reaches and to what he has left; a ware sold one at a time has no box (the game's rule). Made at the first
-- ask; a child of the scroll over its page, hung under the ware's row (no place is read).
--------------------------------------------------------------------------------
do
	-- (TOTAL: the room for what the count costs, beside the box and its two steps)
	local ASK = { W = 186, H = 74, PAD = 12, BOX_W = 46, STEP_W = 24, ROW_H = 20, GAP = 4, BTN_W = 77, BTN_GAP = 8,
		UNDER = 1, LEVEL = 60, TOTAL = 56 }
	local ask = { on = false, index = nil, n = 1, min = 1, max = 1, each = 0 }
	Shop.ask = ask

	-- the count kept in its range, in whole buys
	local function Fit(n)
		n = Number(n) or ask.min
		n = math.floor(n / ask.min + 0.5) * ask.min
		return math.min(math.max(n, ask.min), ask.max)
	end

	local function Put()
		local f = V.ask
		f.box:SetText(tostring(ask.n))
		f.total:SetText(Parts.Coin("price", ask.each * ask.n, ASK.TOTAL))
		Parts.ButtonOn(f.less, ask.n > ask.min)
		Parts.ButtonOn(f.more, ask.n < ask.max)
	end

	local function Set(n)
		ask.n = Fit(n)
		Put()
	end

	local function Get()
		return ask.n
	end

	local function Less()
		Set(ask.n - ask.min)
	end

	local function More()
		Set(ask.n + ask.min)
	end

	local function Wheel(_, delta)
		Set(ask.n + ((Number(delta) or 0) > 0 and ask.min or -ask.min))
	end

	-- a number being typed: what that many cost, before it is taken
	local function Typed(box, user)
		if user and ask.on then
			local n = tonumber(box:GetText())
			if n then
				V.ask.total:SetText(Parts.Coin("price", ask.each * Fit(n), ASK.TOTAL))
			end
		end
	end

	-- the ware's row on the page as it is laid now
	local function RowOf(index)
		for i = 1, Lay.used.ware or 0 do
			local row = Lay.pools.ware[i]
			if row.index == index and row:IsShown() then
				return row
			end
		end
		return nil
	end

	local function Hang(row)
		local f = V.ask
		f:ClearAllPoints()
		f:SetPoint("TOPRIGHT", row, "BOTTOMRIGHT", 0, -ASK.UNDER)
	end

	-- what the box is made of: ChatGPT's parchment plate cut in nine (its corners whole), its words in the paper's ink
	local function Material()
		local f = V.ask
		f.body:Lay(f, "talk_panel")
		f.total:SetTextColor(Parts.Ink("title"))
	end

	local function Make()
		local f = CreateFrame("Frame", "MelloUITalkScrollCount", V.box)
		f:SetSize(ASK.W, ASK.H)
		f:SetFrameLevel(V.box:GetFrameLevel() + ASK.LEVEL)
		f:SetClampedToScreen(true)
		f:EnableMouse(true)
		f:EnableMouseWheel(true)
		f:Hide()
		V.ask = f
		if MelloUI.Shade and MelloUI.Shade.Band then
			f.shade = MelloUI.Shade:Band(f, { colour = "innerPanel", alpha = 0.55, feather = 10, featherY = 8,
				layer = "BACKGROUND", sublevel = -8 })
			f.shade:Anchor(f, -4, 0)
		end
		f.body = BC.Nine(f, "BACKGROUND", -6)
		f.less = Parts.Button(f, "quiet", "quiet", Less)
		f.less:SetText("-")
		Parts.ButtonSize(f.less, ASK.STEP_W, ASK.ROW_H)
		f.less:SetPoint("TOPLEFT", f, "TOPLEFT", ASK.PAD, -ASK.PAD)
		f.box = W.NumberBox(f, ASK.BOX_W, Get, Set, { min = 1, max = 1, step = 1 })
		f.box:SetPoint("LEFT", f.less, "RIGHT", ASK.GAP, 0)
		f.box:SetNumeric(true)
		f.box:SetMaxLetters(4)
		f.more = Parts.Button(f, "quiet", "quiet", More)
		f.more:SetText("+")
		Parts.ButtonSize(f.more, ASK.STEP_W, ASK.ROW_H)
		f.more:SetPoint("LEFT", f.box, "RIGHT", ASK.GAP, 0)
		f.total = Parts.Text(f, "price", "RIGHT")
		f.total:SetWordWrap(false)
		f.total:SetJustifyV("MIDDLE")
		f.total:SetPoint("RIGHT", f, "TOPRIGHT", -ASK.PAD, -ASK.PAD - ASK.ROW_H / 2)
		f.total:SetPoint("LEFT", f.more, "RIGHT", ASK.GAP, 0)
		f.buy = Parts.Button(f, "main", "quiet", Shop.AskBuy)
		f.buy:SetText(Word("PURCHASE", "Buy"))
		Parts.ButtonSize(f.buy, ASK.BTN_W, ASK.ROW_H + 4)
		f.buy:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", ASK.PAD, ASK.PAD)
		f.cancel = Parts.Button(f, "quiet", "quiet", Shop.AskOff)
		f.cancel:SetText(Word("CANCEL", "Cancel"))
		Parts.ButtonSize(f.cancel, ASK.BTN_W, ASK.ROW_H + 4)
		f.cancel:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -ASK.PAD, ASK.PAD)
		Perf.SetScript(f, "OnMouseWheel", Wheel)
		-- (after the number box's own handlers: Enter takes the number, then buys; Escape puts it back, then closes)
		f.box:HookScript("OnEnterPressed", Shop.AskBuy)
		f.box:HookScript("OnEscapePressed", Shop.AskOff)
		f.box:HookScript("OnTextChanged", Typed)
	end

	-- the box away (a buy, Cancel, Escape, another page, the list wheeled, the scroll leaving)
	function Shop.AskOff()
		if not ask.on then
			return
		end
		ask.on = false
		local f = V.ask
		if f then
			if f.box:HasFocus() then
				f.box:ClearFocus()
			end
			f:Hide()
		end
	end

	-- the page was laid again: the box under its ware's row as it stands now, or away with its ware
	function Shop.AskLay(page)
		if not ask.on then
			return
		end
		local row = page and page.kind == "shop" and RowOf(ask.index) or nil
		if row then
			Hang(row)
		else
			Shop.AskOff()
		end
	end

	-- Shift-click on a ware: how many? -> true when the box opened
	function Shop.Ask(ware, money)
		local most = Number(Call(rawget(_G, "GetMerchantItemMaxStack"), ware.index)) or 1
		local row = RowOf(ware.index)
		if most <= 1 or not row then
			return false
		end
		local each = ware.price / ware.stack
		if each > 0 then
			most = math.min(most, math.floor(money / each))
		end
		if ware.left > 0 then
			most = math.min(most, ware.left * ware.stack)
		end
		most = math.max(most - most % ware.stack, ware.stack)
		if not V.ask then
			Make()
		end
		local f = V.ask
		ask.on, ask.index, ask.min, ask.max, ask.each = true, ware.index, ware.stack, most, each
		f.box.melloMin, f.box.melloMax, f.box.melloStep = ask.min, ask.max, ask.min
		Material()
		Hang(row)
		f:Show()
		Set(ask.min)
		f.box:SetFocus()   -- (its number marked: typing takes its place)
		return true
	end

	-- Buy, or Enter in the box: that many, the number as it stands in the box
	function Shop.AskBuy()
		if not ask.on then
			return
		end
		local typed = tonumber(V.ask.box:GetText())
		local index, n = ask.index, Fit(typed or ask.n)
		Shop.AskOff()
		local ware = S.source == "merchant" and Shop.Ware(index, Number(Call(GetMoney)) or 0) or nil
		if ware and ware.left ~= 0 then
			Shop.Pay(ware, n)
		end
	end
end

-- a click on a ware: one buy, as the game's right click; with Shift the box that asks how many (the game's own
-- does); a modified click the game has a use for (a link into the chat, the dressing room) is that
function Shop.Buy(index)
	Shop.AskOff()
	local money = Number(Call(GetMoney)) or 0
	local ware = Shop.Ware(index, money)
	if not ware or ware.left == 0 then
		return
	end
	local howMany = false
	if Call(IsModifiedClick) == true then
		local link = Plain(Call(rawget(_G, "GetMerchantItemLink"), index))
		if link and HandleModifiedItemClick and HandleModifiedItemClick(link) then
			return
		end
		howMany = Call(IsModifiedClick, "SPLITSTACK") == true
	end
	if ware.extended then
		Shop.Window()
		return
	end
	if howMany then
		Shop.Ask(ware, money)   -- (sold one at a time: nothing, as at the game's window)
		return
	end
	Shop.Pay(ware)
end

local function AcceptNow()
	if S.page and S.page.auto and AcknowledgeAutoAcceptQuest then
		AcknowledgeAutoAcceptQuest()
	elseif AcceptQuest then
		AcceptQuest()
	end
end

local function CompleteNow()
	if GetQuestReward then
		GetQuestReward(S.choice or 0)
	end
end

function Click(act, id)
	-- (a line of the page before, still rolling away, or of a scroll that closes: no longer the game's page)
	if S.flourish or not Talk.Ready() or not S.source then
		return
	end
	local G = C_GossipInfo
	if act == "bye" then
		EndByPlayer()
		return
	end
	MelloUI:PlayGameSound(SOUNDKIT and SOUNDKIT.IG_QUEST_LIST_SELECT)
	if act == "active" then
		G.SelectActiveQuest(id)
	elseif act == "available" then
		G.SelectAvailableQuest(id)
	elseif act == "option" then
		G.SelectOptionByIndex(id)
	elseif act == "gactive" then
		SelectActiveQuest(id)
	elseif act == "gavailable" then
		SelectAvailableQuest(id)
	elseif act == "accept" then
		if Call(QuestFlagsPVP) == true then
			MelloUI:Confirm({ text = Word("CONFIRM_ACCEPT_PVP_QUEST", "Accepting this quest will flag you for PvP. Accept it?"),
				accept = Word("ACCEPT", "Accept"), cancel = Word("CANCEL", "Cancel"), onAccept = AcceptNow })
		else
			AcceptNow()
		end
	elseif act == "continue" then
		CompleteQuest()
	elseif act == "buy" then
		Shop.Buy(id)
	elseif act == "repair" then
		if RepairAllItems then
			RepairAllItems()   -- (your own coin; the page is read again as it leaves)
		end
	elseif act == "window" then
		Shop.Window()
	elseif act == "pick" then
		S.choice = id
		for i = 1, Lay.used.item or 0 do
			Items.Look(Lay.pools.item[i])
		end
		for _, b in ipairs(Buttons) do
			if b.act == "complete" then
				Parts.ButtonOn(b, true)
			end
		end
	elseif act == "complete" then
		local page = S.page
		if page and #page.choices > 1 and not S.choice then
			return
		end
		local money = Number(Call(GetQuestMoneyToGet)) or 0
		if money > 0 then
			MelloUI:Confirm({ text = Word("CONFIRM_COMPLETE_EXPENSIVE_QUEST", "Completing this quest costs:") .. "\n" .. Coins(money),
				accept = Word("COMPLETE_QUEST", "Complete Quest"), cancel = Word("CANCEL", "Cancel"), onAccept = CompleteNow })
		else
			CompleteNow()
		end
	end
end

--------------------------------------------------------------------------------
-- Events
--------------------------------------------------------------------------------
local OnEvent = Shared("OnEvent of the talk scroll", function(_, event, a1, a2, a3)
	if event == "GOSSIP_SHOW" then
		local page = Pages.Gossip()
		local only = Pages.OnlyLine(page)
		if only then
			C_GossipInfo.SelectOptionByIndex(only)
			return
		end
		Talk.Open(page)
	elseif event == "GOSSIP_CLOSED" then
		Talk.End("gossip")
	elseif event == "QUEST_GREETING" then
		Talk.Open(Pages.Greeting())
	elseif event == "QUEST_DETAIL" then
		Talk.Open(Pages.Offer())
	elseif event == "QUEST_PROGRESS" then
		Talk.Open(Pages.Progress())
	elseif event == "QUEST_COMPLETE" then
		Talk.Open(Pages.Reward())
	elseif event == "QUEST_FINISHED" then
		Talk.End("quest")
	elseif event == "QUEST_ITEM_UPDATE" then
		Render.Quest()   -- (an item's name or picture came from the server)
	elseif event == "QUEST_ACCEPTED" then
		if S.mode == "page" and S.page and S.page.kind == "offer" and not S.flourish then
			Seal.Play("accept")
		end
	elseif event == "QUEST_TURNED_IN" then
		if S.mode == "page" and S.page and S.page.kind == "reward" and not S.flourish then
			local xp, money = Number(a2) or 0, Number(a3) or 0
			local parts = {}
			if xp > 0 then
				parts[#parts + 1] = "+" .. xp .. " " .. Word("XP", "XP")
			end
			if money > 0 then
				parts[#parts + 1] = Parts.Words(money)
			end
			Seal.Play("done", #parts > 0 and table.concat(parts, "  \194\183  ") or nil)
		end
	elseif event == "MERCHANT_SHOW" then
		Shop.Opened()
	elseif event == "MERCHANT_CLOSED" then
		Shop.Closed()
	elseif event == "MERCHANT_UPDATE" or event == "PLAYER_MONEY" then
		Shop.Changed(event)
	elseif event == SHOP_INFO then
		Shop.Arrived()
	elseif event == "PLAYER_SOFT_INTERACT_CHANGED" then
		Tag.Evaluate()
	elseif event == "NAME_PLATE_UNIT_ADDED" then
		if type(a1) == "string" and not Secret(a1) then
			S.units[a1] = true
		end
		if V.box and S.mode ~= "hidden" then
			if S.adrift and PlateFor(a1) == S.plate then
				-- the nameplate the scroll was left standing by has a unit again: his own (the talk's NPC, or after
				-- the talk the one picked again) and the scroll is beside him as before; another unit's, and the
				-- scroll goes home -- never beside a stranger
				local talking = S.source and not S.endAt
				local his
				if talking then
					his = Talk.Plate() == S.plate
				else
					-- (the one picked on the frame he had: he again -- or another NPC the player turned to while the
					-- talk stood, and the page that rolls up is not shown beside that one)
					his = Call(UnitIsUnit, a1, SOFT_UNIT) == true and Talk.Same(a1)
				end
				if his then
					S.adrift = nil
				else
					Place(talking and Talk.Plate() or nil)
				end
			elseif S.mode == "page" and S.source then
				-- (his nameplate came, the scroll at home or left standing: beside him now)
				local mine = Talk.Plate()
				if mine and mine ~= S.plate then
					Place(mine)
				end
			end
		end
		Tag.Evaluate()
	elseif event == "NAME_PLATE_UNIT_REMOVED" then
		-- The event comes while the nameplate is still the unit's own, and the game hands the frame to the next
		-- unit that comes into view. Seen in the game (2026-12-08): a talk takes the picked NPC's nameplate away
		-- at once (the pick rests while a talk is open), and the scroll, still by that frame, went with it to the
		-- next unit the camera turned to. So a page left by a nameplate that is no one's stays where it stands
		-- (S.adrift: the frame keeps its place) until the frame is another unit's, and a tag goes with its nameplate.
		local his = S.plate ~= nil and PlateFor(a1) == S.plate
		if type(a1) == "string" and not Secret(a1) then
			S.units[a1] = nil
		end
		if his and V.box then
			if S.mode == "tag" then
				GameIcon(nil)
				Move.Close()
			elseif S.mode == "page" then
				S.adrift = true
			end
		end
	elseif event == "PLAYER_REGEN_DISABLED" then
		Talk.Keys(false)
	elseif event == "PLAYER_REGEN_ENABLED" then
		if S.holdsDue then
			Holds()
		end
		if Shop.veil.due then
			-- (the shop window's veil, kept through the fight: off now, unless the scroll shows a shop again)
			local game = rawget(_G, "MerchantFrame")
			Shop.veil.due = nil
			if game and S.source ~= "merchant" then
				Shop.Unveil(game)
			end
		end
		if not M.isEnabled then
			watcher:UnregisterAllEvents()
			return
		end
		Talk.Keys(S.mode == "page" and S.source ~= nil)
	elseif event == "PLAYER_ENTERING_WORLD" then
		Holds()
		Tag.Evaluate()
	elseif event == "UPDATE_BINDINGS" then
		if S.mode == "tag" and not X.running then
			Render.Again()
		end
	end
end, "event")
Perf.SetScript(watcher, "OnEvent", OnEvent)

--------------------------------------------------------------------------------
-- On and off
--------------------------------------------------------------------------------
local function Activate()
	if active then
		return
	end
	S.aside = OthersRunIt()
	if S.aside then
		return
	end
	active = true
	StandDown(true)
	for _, event in ipairs(EVENTS) do
		pcall(watcher.RegisterEvent, watcher, event)
	end
	Holds()
	Tag.Evaluate()
end

local function Deactivate()
	if not active then
		return
	end
	if S.source then
		EndByPlayer()
	end
	active = false
	StandDown(false)
	Holds()
	GameIcon(nil)
	Tag.Watch()
	Talk.Keys(false)
	Shop.AskOff()
	if V.box then
		Move.Finish()
		S.guard = true
		V.box:Hide()
		V.page:Hide()
		V.tag:Hide()
		S.guard = false
		S.mode, S.page, S.placed, S.plate = "hidden", nil, false, nil
	end
	S.source, S.endAt, S.pending, S.flourish, S.after, S.preview = nil, nil, nil, false, nil, false
	-- (the game's shop window as it was: its veil off, in a fight at its end)
	Shop.Listen(false)
	Shop.window, Shop.stale = false, false
	local shop = rawget(_G, "MerchantFrame")
	if shop and Shop.veil.on then
		Shop.Unveil(shop)
	end
	-- (a fight's end is still heard while something waits for it: Holds() above says so in every fight, and a veil
	-- waits only in one)
	for _, event in ipairs(EVENTS) do
		if not (S.holdsDue and event == "PLAYER_REGEN_ENABLED") then
			watcher:UnregisterEvent(event)
		end
	end
end

function M:OnEnable(db)
	self.db = db
	Activate()
end

function M:OnDisable()
	Deactivate()
end

function M:OnLoginWorld(...)
	MelloUI:ReplayWorld(watcher, ...)
end

-- the Animations page's Play: a sample page unrolls at the scroll's home place and rolls up again (its lines do
-- nothing: no talk is open)
local Play = { STAY = 2.4 }

function Play.End()
	if S.preview then
		S.preview = false
		Move.Close(Tag.Evaluate)
	end
end

M.Plays = {
	unroll = function()
		if not active or S.source or S.flourish or S.preview then
			return false
		end
		Build()
		if S.mode ~= "hidden" then
			Move.Finish()
			GameIcon(nil)
			S.guard = true
			V.box:Hide()
			S.guard = false
			S.mode, S.page = "hidden", nil
		end
		S.preview = true
		Place(nil)
		Move.To({ kind = "lines", unit = "player", title = Tr("Innkeeper"), text = Tr("Welcome, traveler. What can I do for you?"), rows = {
			{ mark = "quest_mark", text = Tr("A quest to take"), act = "none" },
			{ mark = "svc_inn", text = Tr("Make this inn your home."), act = "none" },
			{ mark = true, glyph = "way", text = Word("GOODBYE", "Farewell"), act = "none", faded = true },
		} })
		C_Timer.After(T.SHOW + T.RISE_ALL + T.RISE + Play.STAY, Play.End)
		return true, T.SHOW + T.RISE_ALL + T.RISE + Play.STAY + T.CLOSE_ROLL + T.CLOSE_FADE
	end,
}

function M:OnSettingChanged()
	if not active then
		return
	end
	Holds()
	if S.mode == "tag" and not (M.db and M.db.tag) then
		GameIcon(nil)
		Move.Close()
	else
		Tag.Evaluate()
		Render.Again()
	end
end

-- (the tests' and the dump's)
M.kept = { S = S, V = V, X = X, L = L, T = T, Lay = Lay, Rows = Rows, Buttons = Buttons, Pages = Pages, Soft = Soft,
	Move = Move, Seal = Seal, Tag = Tag, Talk = Talk, Shop = Shop, Ware = Ware, Parts = Parts, Render = Render, Knob = Knob,
	Click = function(...)
		return Click(...)
	end, taken = taken }

--------------------------------------------------------------------------------
-- /questdialogdump talk: what the talk scroll holds now, into the copy window
--------------------------------------------------------------------------------
function M.Dump()
	local lines = {}
	local function add(...)
		lines[#lines + 1] = string.format(...)
	end
	add("MelloUI talk scroll  %s", tostring(MelloUI.version or "?"))
	add("on %s  active %s  aside %s  stood down %s  in a fight %s", tostring(M.isEnabled), tostring(active),
		tostring(S.aside), tostring(S.stoodDown), tostring(MelloUI.InCombat()))
	add("mode %s  source %s  page %s  beside a nameplate %s  paper %s  pad %s", S.mode, tostring(S.source),
		tostring(S.page and S.page.kind), tostring(S.plate ~= nil), tostring(S.paper), tostring(PadOn()))
	add("size %.1f x %.1f  move %s  seal %s  lines %d  buttons %d  parts %d", S.w, S.h,
		X.running and tostring(X.kind) or "none", tostring(S.flourish), #Rows, #Buttons, Lay.n)
	for _, name in ipairs({ "SoftTargetInteract", "SoftTargetNameplateInteract", "SoftTargetIconInteract" }) do
		add("  %s = %s  (kept: %s)", name, tostring(MelloUI:CVarText(name)),
			tostring(M.db and (name == "SoftTargetInteract" and M.db.savedSoftInteract
				or name == "SoftTargetNameplateInteract" and M.db.savedSoftPlate) or nil))
	end
	add("soft target: exists %s  talkable %s  mark %s  nameplate %s", tostring(Call(UnitExists, SOFT_UNIT)),
		tostring(Soft.Talkable(SOFT_UNIT)), tostring(Soft.Mark()), tostring(PlateOf(SOFT_UNIT) ~= nil))
	add("the key: %s", tostring(Call(rawget(_G, "GetBindingKey"), "INTERACTTARGET")))
	local shop = rawget(_G, "MerchantFrame")
	add("shop: on the scroll %s  veiled %s  veil due %s  the game's window by ask %s  its window shown %s  wares %s"
		.. "  not named yet %s  items' data heard %s  read again %s", tostring(M.db and M.db.shop ~= false),
		tostring(Shop.veil.on == true), tostring(Shop.veil.due == true), tostring(Shop.window),
		tostring(type(shop) == "table" and Call(shop.IsShown, shop)), tostring(S.page and S.page.wares and #S.page.wares or "-"),
		tostring(S.page and S.page.missing or "-"), tostring(Shop.waiting), tostring(Shop.reads))
	-- the faces: how many texts still wait for theirs, and what the body's, the quest words' and the title's rulers wear
	local bare = 0
	for _ in pairs(Parts.bare) do
		bare = bare + 1
	end
	add("faces: %d texts without theirs  timed asks %d of %d  waiting %s  taken at a whole size %d", bare, Parts.tries,
		T.FACE_TRIES, tostring(Parts.waiting == true), Parts.whole or 0)
	for _, style in ipairs({ "body", "story", "title" }) do
		local fs = V.ruler and V.ruler[style]
		add("  %s wears %s  (wants %s)", style, tostring(fs and Call(fs.GetFont, fs) or nil), FACES[STYLES[style][1]])
	end
	if V.ruler then
		-- what a scroll text stands on, and what the client answers for each face (Parts.Asked)
		local ruler = V.ruler.body
		local object = ruler and Call(ruler.GetFontObject, ruler)
		local Fonts = MelloUI:GetModule("Fonts")
		local glyph = Fonts and rawget(Fonts, "Glyph")
		local members, count = type(object) == "table" and glyph and glyph.Base and glyph.Base(object) or nil, 0
		for _ in pairs(type(members) == "table" and members or {}) do
			count = count + 1
		end
		add("  a scroll text stands on %s  its alphabets %d  families %s  the Fonts module on %s  first refused %s s ago",
			tostring(type(object) == "table" and Plain(Call(object.GetName, object)) or object), count,
			type(rawget(_G, "CreateFontFamily")), tostring(Fonts and Fonts.isEnabled),
			Parts.since and string.format("%.1f", GetTime() - Parts.since) or "-")
		Parts.Asked(add, "regular", FACES.regular)
		Parts.Asked(add, "italic", FACES.italic)
		Parts.Asked(add, "semibold", FACES.semi)
		Parts.Asked(add, "the tooltip's Noto Sans", "Interface\\AddOns\\MelloUI\\Media\\Fonts\\NotoSans\\NotoSans-SemiBold.ttf")
		Parts.Asked(add, "the game's Friz Quadrata", "Fonts\\FRIZQT__.TTF")
		local worn = ruler and Plain(Call(ruler.GetFont, ruler))
		if worn then
			Parts.Asked(add, "the face the texts wear now", worn)
		end
	end
	for _, entry in ipairs(GAME) do
		local frame = rawget(_G, entry[1])
		local heard = {}
		for _, event in ipairs(entry[2]) do
			if type(frame) == "table" and frame.IsEventRegistered and Call(frame.IsEventRegistered, frame, event) == true then
				heard[#heard + 1] = event
			end
		end
		add("  %s hears: %s", entry[1], #heard > 0 and table.concat(heard, " ") or "none of its talk events")
	end
	local text = table.concat(lines, "\n")
	MelloUI:ShowText("Talk Scroll", text)
	return text
end
