--------------------------------------------------------------------------------
-- MelloUI - Chat View (0.23.0; docs/plans/chat-redesign.md, stages 2, 3, 5 and 6)
--
-- The user, 2026-10-14: "a minimalistic version where its less visual clutter, minimalistic, functional but also
-- true to the artstyle" -- picked: frame A (a rail of round tabs with their names, the lines on the dark inner panel,
-- one row of twelve round buttons under them) and the lines laid out as 3 (the name, its channel's short tag and the
-- time on one line, the message under it; a run from one person under one name); "parchment as an option".
--
-- MelloUI's own view of the chat, the game's chat windows alive but out of sight under it (Chat View: Minimal):
--   * the lines are the game's own: the Chat module's post-hook on each window's AddMessage hands every line here as
--     the game adds it -- through every filter, other addons' prints too -- with the chat event and its whole
--     argument pack when it came from one (the game's handler calls AddMessage(msg, r, g, b, id, accessID, typeID,
--     event, eventArgs), ChatFrameOverrides.lua): the sender, the channel and the GUID for the header. The combat
--     log's window adds its lines through its own AddMessage (Blizzard_CombatLog), hooked here
--   * each tab on the rail is one of the game's chat windows (FCF_GetChatWindowInfo, read only) and shows the lines
--     that window got; nothing of the game's dock or tabs is driven from here (that tainted the chat pipeline before:
--     the whisper popup's note), the rail switches this view only. The last tab is Whispers: the whisper window
--     (ChatWhispers.lua), its count popping on the rim as a whisper comes in, the rim lit once. A right click on a tab
--     is the game's own on that window's tab (its menu: rename, a new window, close, lock, font size, settings),
--     through a secure stand-in, so the game's code runs it untainted; windows made, renamed, closed or docked come
--     and go on the rail
--   * the rows are laid out by anchors alone, each under the one before, the newest at the foot, clipped by the
--     lines' holder and scrolled by message: a line can be SECRET (chat messaging lockdown) and then nothing of its
--     size can be read (the spike of 2026-10-14) -- the game lays the rows out, this file reads no size of a line
--   * the game's windows held at alpha 0 without the mouse, each given back as it was (the chat fade touches only
--     tabs and textures; ChatPanel's no-fade and the Fader's chat fade stand aside: MelloUI.ChatView.hiding); the
--     line you type in shown on its own over the lines' foot, the lines rising over it while it shows; the row's
--     S P R I G Y W E open it on that chat type the game's way (ChatFrameUtil.OpenChat: the edit box runs secure
--     commands before it reads the chat type -- a /use typed after still casts, checked in game 2026-10-14)
--   * the chat's Parchment (its own switch, UI Modifications' parchment_chat: Kit.ownParchments, the reskin on or off;
--     the one look, 2026-10-15) lays the kit's parchment sheet under the view and the whisper window, every colour in
--     the chat's inks (Chat.lua ChatInk for a line's kind, QuestInk for names, links and tags), the chat's parchment
--     face without outline or shadow on the paper; the Background's None (your pick) leaves the panel clear;
--     Background Opacity is the panel's
-- Nothing is made while the view is off; the rows and their records are made once and used again (no table per line).
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Perf = MelloUI.Perf:Scope("MelloUI_Chat (ChatView)")
local hooksecurefunc, C_Timer = Perf.hooksecurefunc, Perf.C_Timer
local Secret = MelloUI.Safe.IsSecret
local Plain = MelloUI.Safe.Value
local Num = MelloUI.Safe.Number
local W = MelloUI.Widgets
local M = MelloUI:GetModule("Chat")

local View = { on = false, hiding = false, tab = nil, offset = 0, bufs = {}, unread = {}, rows = {}, tabs = {},
	order = {}, pending = false, railOffset = 0, paper = false, pixel = 0 }
M.View = View
MelloUI.ChatView = View   -- (ChatPanel's no-fade and the Fader's chat fade ask it)

-- UI units
local RAIL_W, ROW_H, ICON, LETTER, PAD = 112, 34, 24, 24, 6
-- (1.2.4, the user's pick B of BuildData/output/chat_room_sketch, 2026-10-27: "the messages window looks a bit too
-- clamped togther" -- a little more air between speakers, inside a run and round the lines: the area 16 off the rail,
-- 12 off the top and the right, 10 over the buttons; a wrapped line's own lines 1 apart)
local GAP_RUN, GAP_LINE, GAP_PLAIN, INDENT, RUN_SECONDS = 10, 2, 3, 10, 120
local GAP_ONE = 5   -- (2.1.75, One Line Per Message: between two speakers' lines, the sketch's)
View.RAIL_W = RAIL_W   -- (the whisper window's people list as wide: its divider under the rail's, ChatWhispers.lua)
View.ROW_H = ROW_H     -- (2.1.117: the button row's height, the Book frame's foot round it -- ChatPanel.lua)
View.TAB_X = 4 + 6 + ICON / 2   -- (2.1.117: a rail tab's middle from the view's left: the rail's inset, the tab's in it)
-- (2.1.37; NiceGuyBadGamer in feature-requests, "Move chat tabs": the rail takes room the messages need on a small
-- screen; the user offered "the option to colapse the channel names into icons only" -- "Sure would!") the rail
-- folded to its round icons (Chat's railIcons: the Chat page's switch, or the fold handle on the rail's edge), the
-- names in the tabs' tooltips, the lines taking the room
local RAIL_ICONS_W = 44
View.RAIL_ICONS_W = RAIL_ICONS_W   -- (2.1.117: a skin's frame knows the folded rail's width)
-- (lk-12, stage 5; the user's pick 2A of default_windows_sketch, 2026-10-29: "the four channels as the game's tabs on
-- top; the twelve buttons in one row under the typing box") Under the Default skin the rail's tabs are the game's chat
-- tabs (MelloUI.Skin.ChatTab) in a row along the view's top, the lines and the line you type in across the whole
-- width, the box the game's see-through chat box (no gold rim, its alpha the game's chat window's unless the chat's
-- own Background Opacity is set: the open tab's window's, live as the game's Background picker moves it, ch-02);
-- every tab's click, right click (its stand-in), drag and count as on the rail.
-- Modern and Oldschool keep the rail. UI units: the row's inset from the view's sides (the lines' too), the gap
-- between two tabs, a tab's least width, a tab's room each side of its name, a count's place on a tab's top right, the
-- height of a tab's art that shows (its foot's 21 of the 32)
View.TOP = { inset = 12, gap = 1, least = 56, pad = 12, countX = -6, countY = -13, art = 21 }
View.FOOT = 4          -- the newest line over the area's foot (the lay's and the glide's)
local CAP, LAY = 1000, 40         -- lines kept per tab (2.1.117: 300 until then; Chat History saves up to all of
                                  -- them); rows laid at most (the holder clips what does not fit)
local SEED = 60                   -- the game's own lines a tab starts with when the view comes on
local SAVE_LINES = 150            -- lines kept over a logout per tab (MelloUIChatHistory) with no Chat History set
local SAVE_MIN, SAVE_MAX = 50, 1000   -- (2.1.117: Chat History's range; the user: "up to maybe 1000")
local BOX_LIFT = 28               -- the line you type in, when its height cannot be read
local ROUND_MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask"   -- (the widgets' round mask)

-- the chat types whose lines get a header (the rest -- the game's own notices, loot, addons' prints -- are lines alone)
local HEADED = { SAY = true, YELL = true, EMOTE = true, PARTY = true, PARTY_LEADER = true, RAID = true,
	RAID_LEADER = true, RAID_WARNING = true, INSTANCE_CHAT = true, INSTANCE_CHAT_LEADER = true, GUILD = true,
	OFFICER = true, WHISPER = true, WHISPER_INFORM = true, BN_WHISPER = true, BN_WHISPER_INFORM = true, CHANNEL = true,
	MONSTER_SAY = true, MONSTER_YELL = true, MONSTER_WHISPER = true }
local TYPE_NAME = { SAY = "Say", YELL = "Yell", EMOTE = "Emote", PARTY = "Party", PARTY_LEADER = "Party",
	RAID = "Raid", RAID_LEADER = "Raid", RAID_WARNING = "Raid Warning", INSTANCE_CHAT = "Instance",
	INSTANCE_CHAT_LEADER = "Instance", GUILD = "Guild", OFFICER = "Officer", WHISPER = "Whisper",
	WHISPER_INFORM = "Whisper", BN_WHISPER = "Whisper", BN_WHISPER_INFORM = "Whisper", MONSTER_SAY = "Says",
	MONSTER_YELL = "Yells", MONSTER_WHISPER = "Whispers" }
-- who you speak to: the row's letters (the chat menu's picks), the game's slash command for each, its chat colour
local PICKS = {
	{ "S", "/s ", "SAY", "Say", "Speak in say (/s )." },
	{ "P", "/p ", "PARTY", "Party", "Speak in party (/p )." },
	{ "R", "/ra ", "RAID", "Raid", "Speak in raid (/ra )." },
	{ "I", "/i ", "INSTANCE_CHAT", "Instance", "Speak in instance (/i )." },
	{ "G", "/g ", "GUILD", "Guild", "Speak in guild (/g )." },
	{ "Y", "/y ", "YELL", "Yell", "Speak in yell (/y )." },
	{ "W", "/w ", "WHISPER", "Whisper someone", "Speak in whisper someone (/w )." },
	{ "E", "/e ", "EMOTE", "Emote", "Speak in emote (/e )." },
}
local TEXT = {
	tabTip = "Show this chat window's lines.\nRight-click: the window's menu (rename it, make a new window -- on "
		.. "General --, close it, its font size, its settings: which chat and channels it shows).\nDrag it up or down "
		.. "to move it on the rail.",
	channelTip = "Your channel's lines (/%d before a line speaks in it).\nRight-click: speak in it, or leave it.\n"
		.. "Drag it up or down to move it on the rail.",
	speakIn = "Speak In %s",
	leave = "Leave %s",
	leaveAsk = "Leave the channel %s? Its lines stop coming until you /join it again.",
	whispers = "Whispers",
	whispersTip = "Your whisper conversations, in one window that opens above the chat. Click again to fold it away."
		.. "\nDrag it up or down to move it on the rail.",
	fold = "Show icons only",
	foldTip = "Folds the channel list to its icons: more room for the messages. Point at an icon for its name.",
	unfold = "Show the names",
	unfoldTip = "Shows the channel list with its names again.",
	-- (2.1.91: the language switch on the line you type in, View.Tongue)
	language = "Language",
	languageTip = "Click for the game's chat menu: the languages you speak, emotes and macros.",
}
-- the links that show a tooltip under the pointer (the game's own SetHyperlink kinds)
local TIP_LINKS = { item = true, spell = true, enchant = true, quest = true, achievement = true, currency = true,
	talent = true }

-- every chat window the game has, the whisper windows it opens on the fly too (CHAT_FRAMES), with its id
local function Windows(fn)
	local names = rawget(_G, "CHAT_FRAMES")
	if type(names) == "table" and #names > 0 then
		for _, name in ipairs(names) do
			local f = type(name) == "string" and _G[name]
			if f and f.GetID then
				fn(f, f:GetID())
			end
		end
		return
	end
	for i = 1, tonumber(rawget(_G, "NUM_CHAT_WINDOWS")) or 10 do
		local f = _G["ChatFrame" .. i]
		if f then
			fn(f, i)
		end
	end
end

-- a window's name, shown and docked (the game's own reading, which knows its whisper windows)
local function WindowInfo(id)
	local get = rawget(_G, "FCF_GetChatWindowInfo") or _G.GetChatWindowInfo
	local ok, name, _, _, _, _, _, shown, _, docked = pcall(get, id)
	if not ok then
		return nil
	end
	return Plain(name), Plain(shown), Plain(docked)
end

-- (2.1.40; players, through the user: "hidding the chat timestamps" -- the user's picks "One Chat Timestamps setting"
-- and "Minimal keeps 15:27") the time a line came in, as the header shows it: in the game's own Chat Timestamps (its
-- showTimestamps CVar, also the Chat page's Chat Timestamps row) -- none: no time; until a player has picked one on
-- that row, the view's own 15:27 as before (the game's default is none, and this view always showed its time)
function View.StampFormat()
	local ok, fmt = pcall(GetCVar, "showTimestamps")
	fmt = ok and Plain(fmt) or nil
	if type(fmt) ~= "string" or fmt == "" or fmt == "none" then
		if M.db and M.db.timestamps then
			return nil   -- (None picked: no time)
		end
		return "%H:%M"
	end
	return fmt
end

local stampAt, stampFmt, stampText = nil, nil, ""   -- (the last one made: lines come by the second)
function View.Stamp(ts)
	local fmt = View.StampFormat()
	if not fmt then
		return ""
	end
	ts = ts or time()
	if ts ~= stampAt or fmt ~= stampFmt then
		stampAt, stampFmt = ts, fmt
		local ok, text = pcall(date, fmt, ts)
		stampText = (ok and type(text) == "string") and (text:gsub("%s+$", "")) or ""
	end
	return stampText
end

-- the time of now, as a header shows it (the whisper window's)
function View.Clock()
	return View.Stamp(time())
end

--------------------------------------------------------------------------------
-- Colours: the palette's, or the chat's inks on the paper (the whisper window's too)
--------------------------------------------------------------------------------

-- (2.1.41) for words: the palette for text, never dimmed by Dark Mode (it darkens surfaces, never words)
local function Pal(key)
	local pal = (MelloUI.Look and MelloUI.Look.Palette and MelloUI.Look.Palette(nil, true)) or MelloUI.Palette
	local c = pal[key] or pal.text
	return c[1], c[2], c[3]
end

-- a palette key on a string in a field of its own (an input box: dark whatever lies round it), never inked
function View.FieldColour(fs, key)
	fs:SetTextColor(Pal(key))
end

-- a palette key on a string (set here, not through the kit's paint: its colour turns to ink on the paper)
function View.Colour(fs, key)
	local r, g, b = Pal(key)
	View.InkColour(fs, r, g, b)
end

-- any colour on a string, its sheet ink on the paper (a name in its class colour)
function View.InkColour(fs, r, g, b)
	if View.paper and MelloUI.QuestInk then
		r, g, b = MelloUI.QuestInk.InkOf(r, g, b, true)
	end
	fs:SetTextColor(r, g, b)
end

-- a line's chat colour, its chat ink on the paper (the chat's own: a whisper's ink is the whisper's)
function View.ChatColour(fs, r, g, b)
	if View.paper and M.ChatInk then
		r, g, b = M.ChatInk(r, g, b)
	end
	fs:SetTextColor(r, g, b)
end

-- the colour codes in a text, inked on the paper; a secret text as it is
function View.Codes(text)
	if View.paper and MelloUI.QuestInk and not Secret(text) and type(text) == "string" then
		return MelloUI.QuestInk.InkCodes(text, true)
	end
	return text
end

-- (on the paper) a name's class gem: QuestInk's one inline gem in the class's true colour, before the name in ink --
-- the chat's own way on its parchment (Chat.lua: names on the paper; the user, 2026-10-15: "the names are missing the
-- Squares that represent their Class by color on the parchment"); "" off the paper or with the class not known
function View.Gem(r, g, b, fs)
	local QI = MelloUI.QuestInk
	if not (View.paper and r and QI and QI.GemCode) then
		return ""
	end
	local ok, _, size = pcall(fs.GetFont, fs)
	return QI.GemCode(r, g, b, ok and Num(size) or nil) or ""
end

-- a soft shadow on the dark panel, none on the paper (`off`: the string does not lie on the paper)
function View.Shadow(fs, off)
	if View.paper and not off then
		fs:SetShadowOffset(0, 0)
	else
		fs:SetShadowOffset(1, -1)
		fs:SetShadowColor(0, 0, 0, 0.9)
	end
end

-- the chat's font (the open tab's window's -- each window has its size in the game's tab menu -- or `from`'s: its
-- face, size and flags), at a share of its size. On the paper the chat's parchment face and size (the Fonts module's
-- Chat On Parchment, as the painted chat's windows wear it there) without an outline (the parchment ink rule): the
-- same with the reskin on or off -- without the painted cover the game's windows are not on paper (one look)
-- (2.1.117, the Design Standard: ChatGPT's chat roles -- docs/DESIGN-STANDARD.md, "Chat and speech bubbles") `role`:
-- what the text is ("ChatText", "ChatPlayerName", "ChatTimestamp" ...). While a look types the view (View.SetTyped:
-- Oldschool's painted chat) the text wears its role's face, at the chat's own size times the role's share of the
-- chat text's -- the player's chat size still sizes it all; without one, or for a role the look does not answer, the
-- chat's font at `scale` as ever.
function View.Font(fs, scale, from, role)
	local src = from or (type(View.tab) == "table" and View.tab) or ChatFrame1   -- (a channel's tab: General's)
	local ok, face, size, flags = pcall(src.GetFont, src)
	if not (ok and Plain(face) and Num(size)) then
		return
	end
	flags = Plain(flags) or ""
	if View.paper then
		flags = ""
		local fonts = MelloUI:GetModule("Fonts")
		if fonts and fonts.isEnabled and fonts.ChatWindowFont then
			local okP, pface, psize = pcall(fonts.ChatWindowFont, fonts, src, true)
			if okP and Plain(pface) and Num(psize) then
				face, size = pface, psize
			end
		end
	end
	if role and View.typed then
		local rface, share = View.typed(role)
		if rface then
			face, scale = rface, share
		end
	end
	-- (2.1.1: the chat's own faces for the other alphabets -- a Russian line in boxes else)
	MelloUI:SetFace(fs, face, size * (scale or 1), flags, _G.ChatFontNormal)
end

-- A text of the view that keeps a game font's size (a count, a round button's letter, the whisper window's names):
-- its role's face while a look types the view -- at `size`, else the role's own, else the size its font object
-- gives it -- and its font object's again without one. True while it wears the role's.
function View.Type(fs, role, object, size)
	local face, _, own
	if View.typed then
		face, _, own = View.typed(role)
	end
	if not face then
		fs:SetFontObject(object)
		return false
	end
	size = size or own
	if not size then
		fs:SetFontObject(object)
		local ok, _, at = pcall(fs.GetFont, fs)
		size = ok and Num(at) or 12
	end
	MelloUI:SetFace(fs, face, size, "")
	return true
end

-- The look that types the view: fn(role) -> the role's face, its size as a share of the chat text's, its own size
-- (nil: that text as the chat's font has it); nil for none. Every text of the view and of the whisper window again.
function View.SetTyped(fn)
	fn = type(fn) == "function" and fn or nil
	if View.typed == fn then
		return
	end
	View.typed = fn
	if View.FontChanged then
		View.FontChanged()
	end
end

-- (one look: nothing of the view follows the chat cover -- the painted kit, Oldschool's -- any more: the rims and
-- the title face are everyone's, the paper is the chat's Parchment alone, Chat.lua's M.ChatInked)

-- the round rims' kit (one look, the user's pick 9, 2026-10-15): the kit's roundslot rim for everyone, as the Quest
-- Tracker's marks and the Quest List's markers wear it, whatever the chat cover (until then only while it covered)
-- (0.25.0) the kit's rim only while Oldschool dresses the chat; else MelloUI's own buttons of its icon set (the
-- kit's roundslot rim for everyone until then)
function View.RimKit()
	return MelloUI.Widgets.KitFor("chat")
end

function View.KitRim(b)
	b:SetKit(View.RimKit())
end

--------------------------------------------------------------------------------
-- The lines: one ring of records per tab, made once and written over
--------------------------------------------------------------------------------

local function Buffer(frame)
	local buf = View.bufs[frame]
	if not buf then
		buf = { items = {}, count = 0, last = 0 }
		View.bufs[frame] = buf
	end
	return buf
end

-- the j-th newest record (0: the newest), or nil
local function Nth(buf, j)
	if j >= buf.count then
		return nil
	end
	return buf.items[((buf.last - 1 - j) % CAP) + 1]
end

local function ClassColour(guid)
	guid = Plain(guid)
	if type(guid) ~= "string" or guid == "" or type(GetPlayerInfoByGUID) ~= "function" then
		return nil
	end
	local ok, _, class = pcall(GetPlayerInfoByGUID, guid)
	class = ok and Plain(class)
	if class then
		return MelloUI.Colours.Class(class)
	end
	return nil
end

-- the channel in a run's header, as the Game Windows view shortens it (2.1.40; players, through the user: "reduce the
-- channel name to only Green G for guild, Blue P for Party, Orange R for Raid etc, using the games colours" -- the
-- user's pick "Follow Short Channel Tags"): with Short Channel Tags on its tag alone ("G", "[G]" without Hide
-- Brackets), off its name ("Guild", "Trade"); a channel with no tag its name; in the game's own colour of its chat type
-- (M.TagHex: the player's chat colours, a numbered channel's by its number `index`)
local function Tag(chatType, channel, index)
	local short, hex = nil, nil
	if M.ShortTag then
		short, hex = M.ShortTag(chatType, channel, index)
	end
	local name = TYPE_NAME[chatType] and W.Tr(TYPE_NAME[chatType])   -- (the chat type's name in the language in use: "Says", "Guild")
	if chatType == "CHANNEL" then
		name = type(channel) == "string" and channel:gsub("%s*%-.*$", "") or nil
	end
	local db = M.db
	local text = name
	if short and db and db.shortChannels then
		text = db.hideBrackets and short or ("[" .. short .. "]")
	end
	if not text then
		return nil
	end
	hex = hex or (M.TagHex and M.TagHex(chatType, index, nil))
	return hex and ("|cff" .. hex .. text .. "|r") or text
end

-- the message as the game's own line shows it: {star} and the like as their icons (its MessageFormatter's step)
local function Expand(msg, chatType, args)
	if Secret(msg) or type(msg) ~= "string" then
		return msg
	end
	local util, info = ChatFrameUtil, C_ChatInfo
	if not (util and util.GetChatCategory and util.CanChatGroupPerformExpressionExpansion and info
		and info.ReplaceIconAndGroupExpressions) then
		return msg
	end
	local okG, group = pcall(util.GetChatCategory, chatType)
	local okC, can = pcall(util.CanChatGroupPerformExpressionExpansion, okG and group or chatType)
	local ok, out = pcall(info.ReplaceIconAndGroupExpressions, msg, Plain(args[17]), not (okC and Plain(can)))
	return (ok and not Secret(out) and type(out) == "string") and out or msg
end

-- (2.1.8; BaQstein, 2026-11-05: Names on "Name and initial", the Minimal view's still "Pickles Mcdoom") a line's name
-- in the form Show Names As says, as it is drawn: the ring and the history keep the whole name (a run's key too), so the
-- setting reaches the lines already there. A player's link only: an NPC's second word is no surname, a Battle.net
-- friend's name no character's
function View.NameShown(rec)
	local text = rec.name
	if Secret(text) or type(text) ~= "string" then
		return text
	end
	local open, shown, close = text:match("^(|Hplayer:[^|]*|h)(.-)(|h)$")
	local style = shown and M.Whisper.NameStyle()
	if not style then
		return text
	end
	-- (the words this file puts before the name of a whisper you sent)
	local to = (type(rec.key) == "string" and rec.key:find("_INFORM:", 1, true) and shown:match("^To ")) or ""
	return open .. to .. M.Whisper.ShortPerson(shown:sub(#to + 1), style) .. close
end

-- (2.1.8) a line with no header (a friend come online, a roll): the player links in its words, in that form too
function View.BodyShown(rec)
	local text = View.Codes(View.Fake.Mark(rec.body))   -- (2.1.50: a disguised link marked, Fake Link Warning)
	local style = not rec.headed and not Secret(text) and type(text) == "string" and M.Whisper.NameStyle()
	return style and M.Whisper.ShortNames(text, style) or text
end

-- (2.1.75; a player on Discord wanted no line break between the name, the channel and the message; the user's pick A
-- of BuildData/output/chat_oneline_sketch, "Game order") with Chat's One Line Per Message, a headed line whole, as the
-- game's own chat writes it: its time (the palette's muted text), its channel's tag, its name (its class colour; on the
-- paper the names' ink after the class gem, as the header has them), a colon and its words, in ONE string, so a long
-- message wraps back to the left edge. nil when its name or words are secret (never joined to another string): that
-- line keeps its name over it. `fs`: the row's string (the gem's size).
local function Hex(r, g, b)
	return ("%02x%02x%02x"):format(math.floor((r or 1) * 255 + 0.5), math.floor((g or 1) * 255 + 0.5),
		math.floor((b or 1) * 255 + 0.5))
end
function View.OneLine(rec, fs)
	local name, words = View.NameShown(rec), View.BodyShown(rec)
	if Secret(name) or Secret(words) or type(name) ~= "string" or type(words) ~= "string" then
		return nil
	end
	local time, tag, gem = rec.time, rec.tag, ""
	local nameHex
	if View.paper then
		nameHex = Hex(Pal("text"))
		if rec.cr then
			gem = View.Gem(rec.cr, rec.cg, rec.cb, fs)
		end
	else
		nameHex = Hex(rec.nr or rec.r, rec.ng or rec.g, rec.nb or rec.b)
	end
	local head = ""
	if type(time) == "string" and time ~= "" then
		head = "|cff" .. Hex(Pal("mutedText")) .. time .. "|r "
	end
	if type(tag) == "string" and tag ~= "" then
		head = head .. tag .. " "
	end
	return View.Codes(head .. gem .. "|cff" .. nameHex .. name .. "|r: ") .. words
end

-- a line as the game added it (the Chat module's AddMessage post-hook)
function View.Line(frame, text, r, g, b, _, _, _, event, args)
	if not View.on then
		return
	end
	local buf = View.bufs[frame]
	if not buf then
		return   -- (a window not on the rail)
	end
	buf.last = buf.last % CAP + 1
	local rec = buf.items[buf.last]
	if not rec then
		rec = {}
		buf.items[buf.last] = rec
	end
	if buf.count < CAP then
		buf.count = buf.count + 1
	end
	r, g, b = Plain(r), Plain(g), Plain(b)
	rec.r, rec.g, rec.b = r or 1, g or 1, b or 1
	rec.body, rec.headed, rec.key, rec.name, rec.tag = text, false, nil, nil, nil
	rec.cr, rec.cg, rec.cb = nil, nil, nil
	rec.ct, rec.cn, rec.ci = nil, nil, nil
	rec.ts = time()
	rec.at, rec.time = GetTime(), View.Stamp(rec.ts)
	if type(event) == "string" and type(args) == "table" then
		local chatType = event:sub(10)   -- CHAT_MSG_<type>
		if HEADED[chatType] then
			local sender = args[2]
			rec.headed, rec.body = true, Expand(args[1], chatType, args)
			local name = Plain(sender)
			if type(name) == "string" then
				if chatType ~= "BN_WHISPER" and chatType ~= "BN_WHISPER_INFORM" and type(Ambiguate) == "function" then
					name = Ambiguate(name, "short")
				end
				rec.key = chatType .. ":" .. tostring(Plain(args[8]) or "") .. ":" .. name
				local shown = (chatType == "WHISPER_INFORM" or chatType == "BN_WHISPER_INFORM") and ("To " .. name) or name
				local lineID = Plain(args[11])
				if chatType:sub(1, 3) ~= "BN_" and chatType:sub(1, 8) ~= "MONSTER_" and type(sender) == "string" then
					shown = "|Hplayer:" .. sender .. ":" .. tostring(lineID or 0) .. ":" .. chatType .. "|h" .. shown .. "|h"
				end
				rec.name = shown
			else
				rec.name = sender   -- (secret: shown as it is, in the line's colour, never in a run)
			end
			local cr, cg, cb = ClassColour(args[12])
			rec.nr, rec.ng, rec.nb = cr or rec.r, cg or rec.g, cb or rec.b
			rec.cr, rec.cg, rec.cb = cr, cg, cb   -- (the gem's on the paper: nil, no gem)
			-- (2.1.40) its chat type and channel kept: its tag laid anew when the tags' settings or colours change
			rec.ct = chatType
			if chatType == "CHANNEL" then
				rec.cn, rec.ci = Plain(args[9]), Num(args[8])
			end
			rec.tag = Tag(rec.ct, rec.cn, rec.ci)
		end
	end
	if View.seeding then
		return
	end
	if frame ~= View.tab then
		View.unread[frame] = (View.unread[frame] or 0) + 1
		View.Counts()
		return
	end
	if View.offset > 0 or View.pixel > 0 then
		View.offset = math.min(View.offset + 1, buf.count - 1)   -- (scrolled back: the view holds still)
	end
	View.Soon()
end

-- (2.1.40) every kept line's tag and time laid anew: Short Channel Tags, Hide Brackets, Chat Timestamps or the game's
-- chat colours changed (Chat.lua); a line kept from before 2.1.40 keeps the tag it came with (no chat type of it)
function View.Restamp()
	for _, buf in pairs(View.bufs) do
		for _, rec in pairs(buf.items) do
			if rec.ct then
				rec.tag = Tag(rec.ct, rec.cn, rec.ci)
			end
			if rec.ts then
				rec.time = View.Stamp(rec.ts)
			end
		end
	end
	if View.on then
		View.Soon()
	end
end

-- (2.1.24, Copy Chat: ChatCopy.lua) a tab's records, oldest first, and its name; read on a click, never per line
function View.Records(key)
	local out, buf = {}, key and View.bufs[key]
	if buf then
		for j = buf.count - 1, 0, -1 do
			out[#out + 1] = Nth(buf, j)
		end
	end
	local t = key and View.tabs[key]
	return out, t and t.button and t.button.tabName or nil
end

--------------------------------------------------------------------------------
-- The history (0.23.1; the user, 2026-10-15: "the chat needs its history saved aswell as the whisper window"): each
-- tab's newest lines (SAVE_LINES; the combat log's none) kept over a logout or a /reload, per character
-- (MelloUIChatHistory, MelloUI.toc's), written at PLAYER_LOGOUT -- only while the view was on this session, else the
-- kept history stays as it was -- and laid back into a tab's ring as the tab is made, before the game's own lines of
-- this session. A SECRET line is never kept. A line's age comes back with it (its clock, `ts`: runs are not joined
-- across the gap).
--------------------------------------------------------------------------------

local function History()
	local hist = rawget(_G, "MelloUIChatHistory")
	if type(hist) ~= "table" then
		hist = {}
		_G.MelloUIChatHistory = hist
	end
	return hist
end
View.History = History   -- (the whisper window's)

-- the kept lines of `saveKey` laid into the ring of `bufKey` (oldest first)
local function Restore(bufKey, saveKey)
	local hist = rawget(_G, "MelloUIChatHistory")
	local list = type(hist) == "table" and type(hist.tabs) == "table" and hist.tabs[saveKey]
	if type(list) ~= "table" then
		return
	end
	local buf = Buffer(bufKey)
	local now, clock = GetTime(), time()
	for _, s in ipairs(list) do
		if type(s) == "table" and type(s.tx) == "string" then
			buf.last = buf.last % CAP + 1
			local rec = buf.items[buf.last]
			if not rec then
				rec = {}
				buf.items[buf.last] = rec
			end
			if buf.count < CAP then
				buf.count = buf.count + 1
			end
			rec.body, rec.r, rec.g, rec.b = s.tx, Num(s.r) or 1, Num(s.g) or 1, Num(s.b) or 1
			rec.headed, rec.key, rec.name, rec.tag, rec.time = s.h and true or false, s.k, s.n, s.tg, s.tm
			rec.ct, rec.cn, rec.ci = s.ct, s.cn, Num(s.ci)   -- (2.1.40: its tag laid anew from these; older: none)
			rec.ts = Num(s.ts)
			if rec.ts then
				rec.time = View.Stamp(rec.ts)   -- (2.1.40: in the Chat Timestamps of now)
			end
			rec.at = now - math.max(0, clock - (rec.ts or clock))
			rec.nr, rec.ng, rec.nb = Num(s.nr), Num(s.ng), Num(s.nb)
			rec.cr, rec.cg, rec.cb = Num(s.cr), Num(s.cg), Num(s.cb)
		end
	end
end

-- a line as kept (nil: a secret one, or none)
local function Kept(rec)
	if not rec or Secret(rec.body) or Secret(rec.name) or type(rec.body) ~= "string" then
		return nil
	end
	return { tx = rec.body, r = rec.r, g = rec.g, b = rec.b, h = rec.headed or nil, k = rec.key, n = rec.name,
		tg = rec.tag, tm = rec.time, ts = rec.ts, nr = rec.nr, ng = rec.ng, nb = rec.nb, cr = rec.cr, cg = rec.cg,
		cb = rec.cb, ct = rec.ct, cn = rec.cn, ci = rec.ci }
end

-- (2.1.117; the user, 2026-12-06: "lets add an option for restoring mroe messages - up to maybe 1000") the lines
-- each tab keeps over a logout: Chat's historyLines, else SAVE_LINES
local function SaveLines()
	local n = M.db and Num(M.db.historyLines) or SAVE_LINES
	return math.max(SAVE_MIN, math.min(SAVE_MAX, math.floor(n)))
end

-- every tab's newest lines (and the whisper window's conversations) into the history: at logout
function View.SaveHistory()
	if not View.frame then
		return   -- (the view never on this session: the kept history as it was)
	end
	local hist = History()
	local tabs = {}
	local log = rawget(_G, "COMBATLOG")
	for bufKey, t in pairs(View.tabs) do
		local buf = View.bufs[bufKey]
		if buf and t.key and bufKey ~= log then
			local list = {}
			for j = math.min(buf.count, SaveLines()) - 1, 0, -1 do
				local kept = Kept(Nth(buf, j))
				if kept then
					list[#list + 1] = kept
				end
			end
			tabs[t.key] = list
		end
	end
	hist.tabs = tabs
	local WV = View.Whispers
	if WV and WV.Save then
		WV.Save(hist)
	end
end

-- the game's own lines a tab starts with (as lines alone: their events are gone)
local function Seed(frame)
	local ok, n = pcall(frame.GetNumMessages, frame)
	n = ok and Plain(n)
	if type(n) ~= "number" then
		return
	end
	View.seeding = true
	for j = math.max(1, n - SEED + 1), n do
		local okM, text, r, g, b = pcall(frame.GetMessageInfo, frame, j)
		if okM then
			View.Line(frame, text, r, g, b)   -- (a secret line shown as it is)
		end
	end
	View.seeding = false
end

--------------------------------------------------------------------------------
-- The rows: laid by anchors, newest at the foot
--------------------------------------------------------------------------------

local function RowFonts(row)
	View.Font(row.body, nil, nil, "ChatText")
	View.Font(row.name, nil, nil, "ChatPlayerName")
	View.Font(row.tag, 0.85, nil, "ChatChannelLabel")
	View.Font(row.time, 0.85, nil, "ChatTimestamp")
end

local function Row(k)
	local row = View.rows[k]
	if not row then
		local area = View.area
		row = {}
		row.body = area:CreateFontString(nil, "OVERLAY")
		row.name = area:CreateFontString(nil, "OVERLAY")
		row.tag = area:CreateFontString(nil, "OVERLAY")
		row.time = area:CreateFontString(nil, "OVERLAY")
		for _, fs in ipairs({ row.body, row.name, row.tag, row.time }) do
			fs:SetJustifyH("LEFT")
			fs:SetJustifyV("TOP")
		end
		row.body:SetWordWrap(true)
		row.body:SetSpacing(1)
		row.time:SetJustifyH("RIGHT")
		View.rows[k] = row
		RowFonts(row)
	end
	return row
end

-- the chat's font again on every row (and the whisper window's bubbles): its size changed, or the view came on
function View.Fonts()
	for _, row in ipairs(View.rows) do
		RowFonts(row)
	end
	-- the rail's names (the Chat Size slider's) and the tabs' spacing with them
	for _, t in pairs(View.tabs) do
		View.Font(t.label, 1, ChatFrame1, "ChatTabLabel")
		if t.button and t.button.countText then
			View.Type(t.button.countText, "ChatUnreadCount", "MelloUIFont_GameFontNormalSmall")
		end
	end
	if View.whisperTab then
		View.Font(View.whisperTab.label, 1, ChatFrame1, "ChatTabLabel")
		local b = View.whisperTab.button
		if b and b.countText then
			View.Type(b.countText, "ChatUnreadCount", "MelloUIFont_GameFontNormalSmall")
		end
	end
	-- (the row's round buttons: a channel's letter)
	if View.buttons then
		for _, b in ipairs(View.buttons) do
			if b.label then
				View.Type(b.label, "ChatButtonLetter", "MelloUIFont_GameFontNormal")
			end
		end
	end
	if View.FitRail then
		View.FitRail()
	end
	if View.PlaceRail then
		View.PlaceRail()
	end
	local WV = View.Whispers
	if WV and WV.Fonts then
		WV.Fonts()
	end
end

local function HideRow(row)
	row.body:Hide()
	row.name:Hide()
	row.tag:Hide()
	row.time:Hide()
end

-- a string's height, nil when it cannot be read (secret)
local function Height(fs)
	local ok, h = pcall(fs.GetStringHeight, fs)
	return ok and Num(h) or nil
end
View.Height = Height   -- (the whisper window's bubbles)

local function SameRun(newer, older)
	return newer and older and newer.headed and older.headed and newer.key ~= nil and newer.key == older.key
		and (newer.at - older.at) < RUN_SECONDS
end

function View.Lay()
	View.pending = false
	local buf = View.tab and View.bufs[View.tab]
	local area = View.area
	if not (buf and area) then
		return
	end
	local okW, width = pcall(area.GetWidth, area)
	width = okW and Num(width) or 300
	local prev, prevX, gap = nil, 0, 0
	local k = 0
	local j = View.offset
	local oneMode = M.db and M.db.oneLine and true or false   -- (2.1.75: One Line Per Message)
	while k < LAY do
		local rec = Nth(buf, j)
		if not rec then
			break
		end
		k = k + 1
		local row = Row(k)
		local one = oneMode and rec.headed and View.OneLine(rec, row.body) or nil
		local x = (rec.headed and not one) and INDENT or 0
		local body = row.body
		body:ClearAllPoints()
		if prev then
			body:SetPoint("BOTTOMLEFT", prev, "TOPLEFT", x - prevX, gap)
		else
			body:SetPoint("BOTTOMLEFT", area, "BOTTOMLEFT", x, View.FOOT - View.pixel)   -- (the glide's push: View.Glide)
			View.firstX = x
		end
		body:SetWidth(math.max(40, width - x - 4))
		pcall(body.SetText, body, one or View.BodyShown(rec))
		View.ChatColour(body, rec.r, rec.g, rec.b)
		View.Shadow(body)
		body:Show()
		local older = Nth(buf, j + 1)
		if one then
			-- (2.1.75) one line: no header; the same speaker's lines close together, the rest a little apart
			row.name:Hide()
			row.tag:Hide()
			row.time:Hide()
			prev, prevX = body, x
			if SameRun(rec, older) then
				gap = GAP_LINE
			else
				gap = GAP_ONE
			end
			if k == 1 then
				View.firstTop = 0
			end
		elseif rec.headed and not SameRun(rec, older) then
			-- the run's first line: its header over it
			local name, tag, time = row.name, row.tag, row.time
			name:ClearAllPoints()
			name:SetPoint("BOTTOMLEFT", body, "TOPLEFT", -x, GAP_LINE)
			local text = View.NameShown(rec)
			if View.paper and rec.cr and not Secret(text) and type(text) == "string" then
				text = View.Gem(rec.cr, rec.cg, rec.cb, name) .. text
			end
			pcall(name.SetText, name, text)
			if View.paper then
				View.Colour(name, "text")   -- (the names' ink, as the chat's on its paper; the class in the gem)
			else
				View.InkColour(name, rec.nr or rec.r, rec.ng or rec.g, rec.nb or rec.b)
			end
			View.Shadow(name)
			name:Show()
			tag:ClearAllPoints()
			tag:SetPoint("BOTTOMLEFT", name, "BOTTOMRIGHT", 6, 1)
			tag:SetText(View.Codes(rec.tag) or "")
			View.Colour(tag, "text")
			View.Shadow(tag)
			tag:SetShown(rec.tag ~= nil)
			time:ClearAllPoints()
			time:SetPoint("BOTTOMRIGHT", body, "TOPRIGHT", 0, GAP_LINE + 1)
			time:SetText(rec.time or "")
			View.Colour(time, "text")
			View.Shadow(time)
			time:Show()
			prev, prevX, gap = name, 0, GAP_RUN
			if k == 1 then
				View.firstTop = Height(name)
				View.firstTop = View.firstTop and (View.firstTop + GAP_LINE)
			end
		else
			row.name:Hide()
			row.tag:Hide()
			row.time:Hide()
			prev, prevX = body, x
			if SameRun(rec, older) then
				gap = GAP_LINE
			elseif not rec.headed and older and not older.headed then
				gap = GAP_PLAIN   -- (the game's notices, loot, prints: one under the other)
			else
				gap = oneMode and GAP_ONE or GAP_RUN   -- (2.1.75: one-line messages above a notice, a little apart)
			end
			if k == 1 then
				View.firstTop = 0
			end
		end
		if k == 1 then
			-- the newest laid row's height with its gap (nil: secret, the glide guesses it)
			local bh = Height(body)
			View.firstH = (bh and View.firstTop) and (bh + View.firstTop + gap) or nil
		end
		j = j + 1
	end
	if k == 0 then
		View.firstH = nil
	end
	-- (the top stop's: the topmost laid line, and whether it is the oldest kept)
	View.topRegion, View.oldestLaid = prev, k > 0 and Nth(buf, j) == nil
	for i = k + 1, #View.rows do
		HideRow(View.rows[i])
	end
	View.LineBar(buf, k, prev)
end

-- A bar of the chat's own windows (MelloUI's thin one, W.ThinScrollBar) over a list laid from its foot: its range
-- 0 .. top (none: hidden), at `value`, its thumb `share` of it; a thumb the mouse holds is left where it is. The
-- whisper window's two bars (ChatWhispers.lua: WV.Bar is this) and the view's own lines' (below).
function View.Bar(bar, top, value, share)
	if not bar then
		return
	end
	top = math.max(0, top or 0)
	local okD, dragging = pcall(bar.IsDraggingThumb, bar)
	bar.laying = true
	bar:SetMinMaxValues(0, top)
	if not (okD and dragging == true) then
		bar:SetValue(math.max(0, math.min(top, value or 0)))   -- (dragged: the thumb is the mouse's)
	end
	bar.laying = false
	if top > 0 then
		local okB, bh = pcall(bar.GetHeight, bar)
		bh = okB and Num(bh) or 100
		bar.thumb:SetHeight(math.max(12, bh * math.min(1, share or 1)))
	end
	bar:SetShown(top > 0)
end

-- (2.1.89; a player on Discord, 2026-11-25: "can we have a scroll bar in the chat window?") The lines' own bar at the
-- view's right edge, as the whisper window's talk has: shown while the open tab's lines run past the window, the
-- newest at its foot; dragged, the lines follow (its OnValueChanged, in the view's build). Set at each lay: the
-- topmost laid line over the lines' top, or lines not laid (a secret one unread: guessed from the window's height).
function View.LineBar(buf, k, prev)
	local bar, area = View.lineBar, View.area
	if not (bar and area) then
		return
	end
	local okT, areaTop = pcall(area.GetTop, area)
	local okP, prevTop = pcall(prev and prev.GetTop or area.GetTop, prev or area)
	areaTop, prevTop = okT and Num(areaTop), okP and Num(prevTop)
	local okH, areaH = pcall(area.GetHeight, area)
	local inView = math.max(1, (okH and Num(areaH) or 120) / View.scroller.estimate())
	local past = k < buf.count or (areaTop and prevTop and prevTop > areaTop)
		or (not (areaTop and prevTop) and buf.count > inView)
	local top = past and math.max(1, math.ceil(buf.count - inView)) or 0
	View.Bar(bar, top, top - View.offset, inView / math.max(1, buf.count))
end

-- laid again on the next frame (a burst of lines once)
function View.Soon()
	if View.pending then
		return
	end
	View.pending = true
	C_Timer.After(0, View.Lay)
end

--------------------------------------------------------------------------------
-- Smooth scrolling (the chat's Smooth Scrolling; the user, 2026-10-15: "dont forget smooth scrolling on the chat and
-- whisper window"). A list laid by anchors from its foot -- the view's lines, the whisper window's bubbles -- glides
-- by pixels: its newest laid line pushed down past the foot, the next older line taken on (its offset one more) once
-- that line has gone by its own height (read while it is plain; a SECRET line's guessed from the font: the list then
-- settles a little at that line). Off (Smooth Scrolling off, Reduce Motion): line by line, as before.
--   scroller = { owner, count(), lay(), shift(), estimate(), room() }; owner.offset (lines from the newest),
--   owner.pixel (how far down), owner.firstH (its lay's newest line's height with its gap, nil when unknown),
--   owner.topRegion / owner.oldestLaid (its lay's topmost region; true when that is the oldest line kept)
--   View.Glide(scroller, lines)   lines older (+) or newer (-)
--   View.TopStop(scroller)        the top stop (below), after a jump (a bar dragged)
-- The top stop: scrolled to the oldest line, it stops with that line's top at the list's top -- no empty room over
-- it (the user, 2026-10-15: "make sure that we also have a scroll bar here on the whisper window, to not miss chats":
-- dragged to its top, the window showed the oldest line alone at its foot). Read only while the tops are plain.
--------------------------------------------------------------------------------

local GLIDE_TIME = 0.2

-- the newest laid line gone by: the next older one takes its place; back below it: the newer one again
local function Rebase(s)
	local o = s.owner
	for _ = 1, 60 do
		if o.pixel <= 0 then
			break
		end
		if o.offset >= s.count() - 1 then
			o.pixel, s.target, s.from = 0, 0, 0   -- (the oldest at the foot: no further)
			break
		end
		local h = o.firstH or s.estimate()
		if o.pixel < h then
			break
		end
		o.offset = o.offset + 1
		o.pixel, s.target, s.from = o.pixel - h, s.target - h, s.from - h
		s.lay()
	end
	for _ = 1, 60 do
		if o.pixel >= 0 or o.offset <= 0 then
			break
		end
		o.offset = o.offset - 1
		s.lay()
		local h = o.firstH or s.estimate()
		o.pixel, s.target, s.from = o.pixel + h, s.target + h, s.from + h
	end
	if o.offset <= 0 and o.pixel < 0 then
		o.pixel, s.target, s.from = 0, math.max(0, s.target), math.max(0, s.from)
	end
end

-- the empty room over a list's oldest line (px), while its oldest line is laid and the tops can be read; nil else
function View.Room(o, holder)
	if not (o.oldestLaid and o.topRegion) then
		return nil
	end
	local okH, ht = pcall(holder.GetTop, holder)
	local okR, rt = pcall(o.topRegion.GetTop, o.topRegion)
	ht, rt = okH and Num(ht), okR and Num(rt)
	if not (ht and rt) then
		return nil
	end
	return ht - rt
end

-- room over the oldest line: the list pulled up -- its push taken back, else a newer line taken on at the foot --
-- until the oldest line's top is at the list's top (pushed down by what then runs over), or all of it fits
local function TopStop(s)
	local o = s.owner
	for _ = 1, 60 do
		local room = s.room()
		if not room or room <= 0.5 then
			return
		end
		if o.pixel > 0 then
			local cut = math.min(o.pixel, room)
			o.pixel = o.pixel - cut
			s.target, s.from = math.min(s.target, o.pixel), math.min(s.from, o.pixel)
			s.shift()
		elseif o.offset > 0 then
			o.offset = o.offset - 1
			s.lay()
			local after = s.room()
			if after and after < 0 then
				o.pixel = -after
				s.target, s.from = o.pixel, o.pixel
				s.shift()
				return
			end
		else
			return   -- (all of it fits: the newest at the foot)
		end
	end
end
View.TopStop = TopStop

local GlideStep = function(s, u)
	local q = 1 - u
	s.owner.pixel = s.from + (s.target - s.from) * (1 - q * q * q)
	Rebase(s)
	s.shift()
	TopStop(s)
end

function View.Glide(s, lines)
	local o = s.owner
	local Anim = MelloUI.Anim
	if not (M.db and M.db.smoothScroll ~= false) or Anim.reduceMotion then
		Anim:Stop(s, "drive")
		o.pixel, s.target, s.from = 0, 0, 0
		o.offset = math.max(0, math.min(o.offset + lines, math.max(0, s.count() - 1)))
		s.lay()
		TopStop(s)
		return
	end
	s.from = o.pixel
	s.target = (Anim:IsRunning(s, "drive") and s.target or o.pixel) + lines * s.estimate()
	if o.offset <= 0 and s.target < 0 then
		s.target = 0
	end
	Anim:Drive(s, GlideStep, GLIDE_TIME, "linear")
end

-- a glide under way ended, the list at its newest line (a tab switched, the view laid anew)
function View.Settle(s)
	MelloUI.Anim:Stop(s, "drive")
	s.owner.pixel, s.target, s.from = 0, 0, 0
end

-- the view's lines: a line's height guessed from the open tab's font
View.scroller = {
	owner = View, target = 0, from = 0,
	count = function()
		local buf = View.tab and View.bufs[View.tab]
		return buf and buf.count or 0
	end,
	lay = function()
		View.Lay()
	end,
	shift = function()
		local row = View.rows[1]
		if row and row.body:IsShown() then
			row.body:SetPoint("BOTTOMLEFT", View.area, "BOTTOMLEFT", View.firstX or 0, View.FOOT - View.pixel)
		end
	end,
	estimate = function()
		local src = (type(View.tab) == "table" and View.tab) or ChatFrame1
		local ok, _, size = pcall(src.GetFont, src)
		return ((ok and Num(size)) or 14) * 1.25 + GAP_LINE
	end,
	room = function()
		return View.Room(View, View.area)
	end,
}

function View.Scroll(delta)
	if not (View.tab and View.bufs[View.tab]) then
		return
	end
	View.Glide(View.scroller, delta * (IsShiftKeyDown() and 10 or 3))
end

--------------------------------------------------------------------------------
-- Fake Link Warning (2.1.50; the user, 2026-11-13, of a whisper whose "[Gloomshroud Armor]" was a Community invite,
-- its click in the Chat View an Action Blocked error: "I would rather Shield my users to spot such links in some way so
-- that they cant be scammed"; the user's pick B of BuildData/output/fake_link_sketch: the words kept in grey, a red
-- FAKE LINK after them -- the game's text draws no strike, so grey alone)
-- The words on an invite link are the sender's own. The game writes its own as CLUB_INVITE_HYPERLINK_TEXT ("[Join:
-- %s]") and a finder link as CLUB_FINDER_LINK_GUILD / _COMMUNITY (ItemRef.lua); a link of those kinds with other
-- words is a disguise. It becomes an addon link of MelloUI's (Fake.PREFIX), which the game's own click handler in
-- every window answers by opening nothing (ItemRefHandlersShared: the AddOn link), its words grey and FAKE LINK after
-- them; the pointer on it shows what it really is (Fake.Card). Item, spell and quest links the game checks itself.
-- A real invite clicked in MelloUI's own chat is never handed to the game: the game keeps an invite's answer from
-- addons (C_Club.GetLastTicketResponse, ADDON_ACTION_FORBIDDEN in the user's /mellobug, 2026-11-13) and the listener
-- it makes in that click stays MelloUI's until a /reload. One line says where invites open instead.
-- One check for every window: the Chat View's lines (View.BodyShown), the whisper window's bubbles, the game's chat
-- windows (Chat.lua's rewrite after AddMessage, its hover hooks) and the whisper popup. A line is read only when it
-- has a club link in it; a secret line never.
--------------------------------------------------------------------------------

View.Fake = {
	PREFIX = "addon:MelloUI:fake:",
	TAG = "FAKE LINK",
	-- the kinds judged, each with the game's own words for it (its global strings, made into patterns at the first
	-- such line: made)
	KINDS = { clubTicket = { "CLUB_INVITE_HYPERLINK_TEXT" },
		clubFinder = { "CLUB_FINDER_LINK_GUILD", "CLUB_FINDER_LINK_COMMUNITY" } },
	WHAT = { clubTicket = "A Community invite", clubFinder = "A guild or community finder link" },
	MAGIC = "[%^%$%(%)%%%.%[%]%*%+%-%?]",
	made = {},
	TEXT = {
		title = "Fake link",
		dressed = "%s dressed up as \"%s\".",
		hidden = "%s with words that hide what it is.",
		why = "Links like this pull you into spam and scam communities. MelloUI won't open it.",
		reportHere = "Report the sender: Report at the top of this window.",
		report = "Report the sender: right-click their name, then Report.",
		invite = "Invites open from Guild & Communities. Ask the sender to invite you there.",
	},
}

do
	local Fake = View.Fake

	-- words with their colour codes out (the brackets kept)
	function Fake.Plain(s)
		s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
		return s
	end

	-- a link's words as they read: colour codes out, one pair of brackets off
	function Fake.Words(s)
		s = Fake.Plain(s)
		return s:match("^%[(.*)%]$") or s
	end

	-- the game's words for a kind as patterns, its name (the "%s") any words
	function Fake.Patterns(kind)
		local list = Fake.made[kind]
		if list then
			return list
		end
		list = {}
		for _, name in ipairs(Fake.KINDS[kind]) do
			local fmt = rawget(_G, name)
			local before, after
			if type(fmt) == "string" and not Secret(fmt) then
				before, after = Fake.Words(fmt):match("^(.-)%%[%d%$]*s(.*)$")
			end
			if before then
				list[#list + 1] = "^" .. (before:gsub(Fake.MAGIC, "%%%0")) .. ".+" .. (after:gsub(Fake.MAGIC, "%%%0")) .. "$"
			end
		end
		Fake.made[kind] = list
		return list
	end

	-- whether a link carries the game's own words for its kind (a kind not judged, or a client without the game's
	-- words: true -- never a warning on a guess)
	function Fake.Honest(kind, words)
		local list = Fake.KINDS[kind] and Fake.Patterns(kind)
		if not list or #list == 0 then
			return true
		end
		for i = 1, #list do
			if words:find(list[i]) then
				return true
			end
		end
		return false
	end

	-- (gsub's) a disguised link made MelloUI's, its words grey and the tag after them; nil keeps a real one
	function Fake.Unmask(kind, _, shown)
		if Fake.Honest(kind, Fake.Words(shown)) then
			return nil
		end
		return "|H" .. Fake.PREFIX .. kind .. "|h" .. Fake.grey .. Fake.Plain(shown) .. "|r " .. Fake.red .. W.Tr(Fake.TAG)
			.. "|r|h"
	end

	-- whether a line has a link to judge while the warning is on (a secret line is never read)
	function Fake.Has(text)
		if Secret(text) or type(text) ~= "string" then
			return false
		end
		return text:find("|Hclub", 1, true) ~= nil and M.isEnabled and M.db and M.db.fakeLinks and true or false
	end

	-- a line with every disguised link in it made harmless and marked; any other line as it came
	function Fake.Mark(text)
		if not Fake.Has(text) then
			return text
		end
		Fake.grey, Fake.red = MelloUI:PaletteCode("mutedText"), "|cff" .. MelloUI.Meaning.fakeLink.hex
		return (text:gsub("|H(club%a+):([^|]*)|h(.-)|h", Fake.Unmask))
	end

	-- the card under the pointer on a marked link: what it really is (false: not one of MelloUI's)
	function Fake.Card(owner, link, text)
		if Secret(link) or type(link) ~= "string" or link:sub(1, #Fake.PREFIX) ~= Fake.PREFIX then
			return false
		end
		local what = W.Tr(Fake.WHAT[link:sub(#Fake.PREFIX + 1)] or "A link")
		local name = not Secret(text) and type(text) == "string" and text:match("^|c%x%x%x%x%x%x%x%x(.-)|r")
		name = name and Fake.Words(name) or ""
		local P, red = MelloUI.Palette, MelloUI.Meaning.fakeLink
		local whispers = M.Whispers
		GameTooltip:SetOwner(owner, "ANCHOR_CURSOR")
		GameTooltip:SetText(W.Tr(Fake.TEXT.title), red[1], red[2], red[3])
		GameTooltip:AddLine(name ~= "" and W.Tr(Fake.TEXT.dressed):format(what, name) or W.Tr(Fake.TEXT.hidden):format(what),
			P.text[1], P.text[2], P.text[3], true)
		GameTooltip:AddLine(W.Tr(Fake.TEXT.why), P.text[1], P.text[2], P.text[3], true)
		GameTooltip:AddLine(W.Tr((whispers and owner == whispers.talk) and Fake.TEXT.reportHere or Fake.TEXT.report),
			P.text[1], P.text[2], P.text[3], true)
		GameTooltip:Show()
		Fake.owner = owner
		return true
	end

	-- the game's chat windows (Chat.lua's hover hooks): the card on a marked link, and away again
	function Fake.Enter(frame, link, text)
		Fake.Card(frame, link, text)
	end

	function Fake.Leave(frame)
		if Fake.owner == frame then
			Fake.owner = nil
			if GameTooltip:IsOwned(frame) then
				GameTooltip:Hide()
			end
		end
	end

	-- a click in MelloUI's own chat: a marked link opens nothing (its card shows), a real invite says where invites
	-- open; true when the click was taken here
	function Fake.Click(owner, link, text)
		if link:sub(1, #Fake.PREFIX) == Fake.PREFIX then
			Fake.Card(owner, link, text)
			return true
		end
		if link:sub(1, 11) == "clubTicket:" and not IsModifiedClick() then
			MelloUI:Announce(W.Tr(Fake.TEXT.invite), "info")
			return true
		end
		return false
	end
end

--------------------------------------------------------------------------------
-- Links: a click is the game's (SetItemRef), an item or a spell shows its tooltip under the pointer. (0.25.0) A map
-- pin's link (anyone's shared pin: the game's own worldmap link) opens on MelloUI's map while it is on -- your pin
-- set there, Route on its way -- never the game's map; a modified click stays the game's (Shift: into the chat line).
-- (2.1.50) A marked link and a real invite are Fake Link Warning's (View.Fake.Click, above)
--------------------------------------------------------------------------------

local LinkClick = Perf.Shared("OnHyperlinkClick on the chat view", function(owner, link, text, button)
	if Secret(link) or type(link) ~= "string" then
		return
	end
	if View.Fake.Click(owner, link, text) then
		return
	end
	if button == "LeftButton" and link:sub(1, 9) == "worldmap:" and not (IsShiftKeyDown() or IsControlKeyDown()) then
		local map = MelloUI:GetModule("Map")
		if map and map.isEnabled and map.OpenPinLink then
			local ok, opened = pcall(map.OpenPinLink, map, link)
			if ok and opened then
				return
			end
		end
	end
	-- (2.1.81; the controller player's 2.1.79 report, 2026-11-24: the game's player menu and its chat line, opened by a
	-- click on a name here, written into the Gamepad UI's window manager, navigation and binding stack as MelloUI_Chat's
	-- -- the next window's close was forbidden) In the Gamepad UI the game's link handler is not run from MelloUI's
	-- code: every kind of link ends in a window, a menu or the chat line of the game's (a name: its menu or a whisper;
	-- an item: ShowUIPanel(ItemRefTooltip)), which its pad UI takes in the caller's run. The hover's tooltip stays
	if MelloUI.Safe.GamepadUI() then
		return
	end
	if type(SetItemRef) == "function" then
		pcall(SetItemRef, link, text, button, ChatFrame1)
	end
end, "script")

local LinkEnter = Perf.Shared("OnHyperlinkEnter on the chat view", function(owner, link, text)
	if Secret(link) or type(link) ~= "string" then
		return
	end
	if View.Fake.Card(owner, link, text) then
		return   -- (2.1.50: a marked link's card)
	end
	local kind = link:match("^(%a+):")
	if not (kind and TIP_LINKS[kind]) then
		return
	end
	GameTooltip:SetOwner(owner, "ANCHOR_CURSOR")
	if pcall(GameTooltip.SetHyperlink, GameTooltip, link) then
		GameTooltip:Show()
	else
		GameTooltip:Hide()
	end
end, "script")

local LinkLeave = Perf.Shared("OnHyperlinkLeave on the chat view", function(owner)
	if GameTooltip:IsOwned(owner) then
		GameTooltip:Hide()
	end
end, "script")

function View.Links(frame)
	pcall(frame.SetHyperlinksEnabled, frame, true)
	Perf.SetScript(frame, "OnHyperlinkClick", LinkClick)
	Perf.SetScript(frame, "OnHyperlinkEnter", LinkEnter)
	Perf.SetScript(frame, "OnHyperlinkLeave", LinkLeave)
end

--------------------------------------------------------------------------------
-- The rail: the game's chat windows by name, the channels you made (/join), Whispers -- in the order you drag them
-- to (kept per character: Chat's viewOrder; a new one comes in just above Whispers), scrolled by the wheel or by its
-- bar when they do not all fit (MelloUI's thin bar, W.ThinScrollBar), the names in the chat's font (the Chat Size
-- slider's) and each tab as tall as that font needs; the open one lit (the user, 2026-10-15: "i want new channels to
-- appear here, click draging could rearange them, and it the list gets too big, you get a scroll bar ... and the
-- channel names also need their font to scale with the slider")
--------------------------------------------------------------------------------

local WHISPERS_KEY = "whispers"

-- (0.25.0, the user's chat sheets: MelloUI's icon set) a window's tab by its name: the chat's buttons of the set
-- (W.GlyphButton shows them whole; in Oldschool's look their glyphs, W.GLYPH_OF)
local function GlyphFor(name)
	name = type(name) == "string" and name:lower() or ""
	if name:find("combat") then
		return "chat_combat"
	elseif name:find("loot") then
		return "chat_loot"
	elseif name:find("guild") then
		return "chan_guild"
	elseif name:find("whisper") then
		return "chat_whispers"
	elseif name:find("trade") then
		return "chat_channels"
	end
	return "chat_general"
end

-- a count on a button's rim (a dark disc, the number in gold), on a frame of its own so it can pop in
local function Count(b)
	if not b.countText then
		local holder = CreateFrame("Frame", nil, b)
		holder:SetSize(13, 13)
		holder:SetPoint("CENTER", b, "TOPRIGHT", -3, -3)
		holder:SetFrameLevel(b:GetFrameLevel() + 6)
		local disc = holder:CreateTexture(nil, "OVERLAY", nil, 5)
		disc:SetTexture(ROUND_MASK)
		disc:SetAllPoints(holder)
		W.Paint(disc, "innerPanel", "vertex", 0.95)
		local fs = holder:CreateFontString(nil, "OVERLAY", "MelloUIFont_GameFontNormalSmall")
		fs:SetPoint("CENTER", holder, "CENTER", 0, 0)
		W.Paint(fs, "selectedTrim", "text")
		View.Type(fs, "ChatUnreadCount", "MelloUIFont_GameFontNormalSmall")
		b.countFrame, b.countDisc, b.countText = holder, disc, fs
	end
	return b.countFrame, b.countText
end

function View.SetCount(b, n)
	local holder, fs = Count(b)
	View.CountHome(b)
	local show = n and n > 0
	holder:SetShown(show)
	fs:SetShown(show)
	if show then
		fs:SetText(n > 99 and "99" or n)
	end
	return show
end

-- (lk-12) a count's place: on its tab's top right corner while the tabs are the game's along the top (the round
-- button hidden there), on the round button's rim else
function View.CountHome(b)
	local holder = b.countFrame
	if not holder then
		return
	end
	local t = b.entry
	local top = View.topLaid and t and t.hit
	local owner = top or b
	if holder:GetParent() ~= owner then
		holder:SetParent(owner)
	end
	holder:ClearAllPoints()
	if top then
		holder:SetPoint("CENTER", top, "TOPRIGHT", View.TOP.countX, View.TOP.countY)
	else
		holder:SetPoint("CENTER", b, "TOPRIGHT", -3, -3)
	end
	holder:SetFrameLevel(owner:GetFrameLevel() + 6)
end

-- a tab's name in the chat's font (General's: the Chat Size slider's, the game's size of its window)
local function LabelFont(label)
	View.Font(label, 1, ChatFrame1, "ChatTabLabel")
end

local function Label(parent)
	local label = parent:CreateFontString(nil, "OVERLAY", "MelloUIFont_GameFontHighlight")
	label:SetJustifyH("LEFT")
	label:SetWordWrap(false)
	LabelFont(label)
	return label
end

-- one tab's height on the rail: its round button's, or its name's line when the chat's font is bigger
local function Step()
	local ok, _, size = pcall(ChatFrame1.GetFont, ChatFrame1)
	size = ok and Num(size) or 14
	return math.max(ICON + 8, math.floor(size + 14))
end

local function InFight()
	return InCombatLockdown() and true or false
end

-- the rail folded to its icons (railIcons; never with the tabs along the top)
local function Folded()
	return not View.topLaid and M.db ~= nil and M.db.railIcons == true
end

-- the rail's width now, and a tab's strip on it (its round button and, unfolded, its name)
-- (2.1.117: unfolded as wide as its names need while a look types them in its own face, View.FitRail)
local function RailW()
	return Folded() and RAIL_ICONS_W or (RAIL_W + (View.railMore or 0))
end
View.RailW = RailW

local function HitW()
	return math.max(ICON + 4, RailW() - 18)
end

-- fn now, or once the fight is over (true: it waits)
local function WhenCalm(fn, key)
	if InFight() then
		MelloUI.Kit:WhenOutOfCombat(fn, key)
		return true
	end
	return false
end

local drag = { t = nil, slot = nil }
local justDragged = false   -- (a drag's release is no click)

local TabClick = Perf.Shared("OnClick on a chat view tab", function(f, button)
	local t = f.entry
	if justDragged or not t then
		return
	end
	if button == "RightButton" then
		if t.kind == "channel" and View.ChannelMenu then
			View.ChannelMenu(t)   -- (a window's: the game's menu, its stand-in; below)
		end
		return
	end
	if t.bufKey ~= View.tab then
		MelloUI:PlayUISound("tab")
	end
	View.Select(t.bufKey)
end, "script")

local TabEnter = Perf.Shared("OnEnter on a chat view tab", function(f)
	local t = f.entry
	if not t then
		return
	end
	if t.gameTab and not InFight() and View.PlaceStands then
		View.PlaceStands()   -- (no stand-in over it: the chat moved since)
	end
	local b = t.button
	b:LockHighlight()   -- (its round light: the strip takes the mouse)
	local tip = t.kind == "channel" and W.Tr(TEXT.channelTip):format(t.number)
		or W.Tr(b.tabTip or TEXT.tabTip)
	W.ShowTooltip(f, b.tabName or "", tip)
end, "script")

local TabLeave = Perf.Shared("OnLeave on a chat view tab", function(f)
	local t = f.entry
	if t then
		t.button:UnlockHighlight()
	end
	W.TipLeave(f)
end, "script")

local WhispersClick = Perf.Shared("OnClick on the chat view's Whispers tab", function(_, button)
	local WV = View.Whispers
	if WV and not justDragged and button ~= "RightButton" then
		MelloUI:PlayUISound("tab")
		WV.Toggle()
	end
end, "script")

--------------------------------------------------------------------------------
-- Dragging a tab: it follows the pointer up and down the rail, a gold line where it will land; let go, the rail is
-- in the new order, kept. Not in a fight (the windows' stand-ins cannot follow it there).
--------------------------------------------------------------------------------

-- the gap the pointer is at (0: before the first tab, #order: after the last) and its depth below the rail's top
local function DropSlot(rail, step)
	local okC, cx, cy = pcall(GetCursorPosition)
	local okS, s = pcall(rail.GetEffectiveScale, rail)
	local okT, top = pcall(rail.GetTop, rail)
	cy, s, top = okC and Num(cy), okS and Num(s), okT and Num(top)
	if View.topLaid then
		-- (lk-12: the tabs along the top -- the gap left of the first tab whose middle is right of the pointer, and the
		-- pointer's x in the row)
		local okL, left = pcall(rail.GetLeft, rail)
		cx, left = okC and Num(cx), okL and Num(left)
		if not (cx and s and left and s > 0) then
			return nil
		end
		local x = cx / s - left
		local slot = 0
		for i, o in ipairs(View.order) do
			if o ~= drag.t and o.topX and o.topX + o.topW / 2 < x then
				slot = i
			end
		end
		return slot, x
	end
	if not (cy and s and top and s > 0) then
		return nil
	end
	local y = top - cy / s
	local slot = math.floor((y - 4) / step + 0.5) + View.railOffset
	return math.max(0, math.min(#View.order, slot)), y
end

local DragMove = Perf.Shared("OnUpdate on the chat view's rail while a tab is dragged", function(rail)
	local t = drag.t
	if not t then
		rail:SetScript("OnUpdate", nil)
		return
	end
	local step = Step()
	local slot, y = DropSlot(rail, step)
	if not slot then
		return
	end
	drag.slot = slot
	local line = View.dropLine
	line:ClearAllPoints()
	if View.topLaid then
		-- (the tab follows the pointer along the row, a gold line upright in the gap it will land in)
		t.hit:ClearAllPoints()
		t.hit:SetPoint("BOTTOMLEFT", rail, "BOTTOMLEFT", y - (t.topW or 0) / 2, 0)
		local before = View.order[slot]
		local at = (slot > 0 and before and before.topX) and (before.topX + before.topW) or 0
		line:SetSize(2, View.TOP.art)
		line:SetPoint("BOTTOMLEFT", rail, "BOTTOMLEFT", at, 0)
		line:Show()
		return
	end
	t.button:ClearAllPoints()
	t.button:SetPoint("TOPLEFT", rail, "TOPLEFT", 6, -(y - ICON / 2))
	line:SetHeight(2)
	line:SetPoint("TOPLEFT", rail, "TOPLEFT", 4, -(4 + (slot - View.railOffset) * step) + 1)
	line:SetPoint("RIGHT", rail, "RIGHT", -8, 0)
	line:Show()
end, "script")

local function ClearDragged()
	justDragged = false
end

function View.DragStart(t)
	if InFight() or not (t and View.rail) or drag.t then
		return
	end
	drag.t, drag.slot = t, nil
	justDragged = true
	t.button:SetAlpha(0.75)
	t.hit:SetAlpha(View.topLaid and 0.75 or 1)   -- (lk-12: a game tab dragged along the top)
	Perf.SetScript(View.rail, "OnUpdate", DragMove)
end

function View.DragStop()
	local t, slot = drag.t, drag.slot
	if not t then
		return
	end
	drag.t, drag.slot = nil, nil
	View.rail:SetScript("OnUpdate", nil)
	View.dropLine:Hide()
	t.button:SetAlpha(1)
	t.hit:SetAlpha(1)
	local order = View.order
	local from
	for i, o in ipairs(order) do
		if o == t then
			from = i
		end
	end
	if slot and from then
		table.remove(order, from)
		if slot >= from then
			slot = slot - 1
		end
		table.insert(order, slot + 1, t)
		local keys = {}
		for i, o in ipairs(order) do
			keys[i] = o.key
		end
		if M.db then
			M.db.viewOrder = keys   -- (kept per character: Chat's keep list)
		end
		MelloUI:PlayUISound("tab")
	end
	View.PlaceRail()
	C_Timer.After(0, ClearDragged)
end

local TabDragStart = Perf.Shared("OnDragStart on a chat view tab", function(f)
	View.DragStart(f.entry)
end, "script")

local TabDragStop = Perf.Shared("OnDragStop on a chat view tab", function()
	View.DragStop()
end, "script")

-- a tab of the rail: its round button, its name, and one strip over both that takes the mouse -- a click, a right
-- click, a drag on the name as on the button (the user, 2026-10-15: "these text should also be clickable like the
-- icons"); a window's stand-in lies over that strip
local function NewTab(glyph, kind, bufKey)
	local rail = View.rail
	local b = W.GlyphButton(rail, ICON, glyph)
	b:EnableMouse(false)   -- (the strip takes the mouse; its light lit from there)
	local hit = CreateFrame("Button", nil, rail)
	hit:SetPoint("TOPLEFT", b, "TOPLEFT", -2, 2)
	hit:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", -2, -2)
	hit:SetWidth(HitW())   -- (to the rail's right, short of its bar)
	hit:SetFrameLevel(b:GetFrameLevel() + 3)
	hit:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	hit:RegisterForDrag("LeftButton")
	local t = { button = b, label = Label(rail), hit = hit, kind = kind, bufKey = bufKey }
	b.entry, hit.entry = t, t
	Perf.SetScript(hit, "OnClick", kind == "whispers" and WhispersClick or TabClick)
	Perf.SetScript(hit, "OnEnter", TabEnter)
	Perf.SetScript(hit, "OnLeave", TabLeave)
	Perf.SetScript(hit, "OnDragStart", TabDragStart)
	Perf.SetScript(hit, "OnDragStop", TabDragStop)
	View.KitRim(b)
	if bufKey then
		View.tabs[bufKey] = t
	end
	return t
end
View.NewTab = NewTab   -- (Build's Whispers tab)

--------------------------------------------------------------------------------
-- (the row's Channels and Friends the same way: their stand-ins' left click the game's own button's)
-- A right click on a tab: the game's own menu for that window (Rename, Create New Window on General, Close, Lock,
-- Font Size, Settings -- which chat and channels it shows --, Edit Mode on General), exactly as on the game's tab.
-- Opened from MelloUI's code it would run tainted, and so would what it changes: the chat's windows, which a SECRET
-- line then fails on (the whisper popup's note). So a secure stand-in lies over each tab: a SecureActionButtonTemplate
-- button whose right click is the game's own press of that window's tab (its "click" action: SecureTemplates.lua,
-- the game's code, the player's click behind it), its left click ours (PostClick), its hover the tab's, its drag the
-- tab's. The stand-ins sit on UIParent, laid at the tabs' places out of combat only (a secure frame cannot move in a
-- fight; laid on our frames, they would make those restricted in combat too); in a fight the rail does not scroll or
-- reorder, and a change of the windows waits for its end. Laid as the reminders' overlay is
-- (Reminders.OverlayPlace: by measure on UIParent, never anchored to ours).
--------------------------------------------------------------------------------

local stand = {}   -- [our tab button] = its stand-in

local StandPost = Perf.Shared("PostClick on a chat view tab's stand-in", function(p, button, down)
	if down or justDragged then
		return   -- (both phases come: the secure action's own on the game's setting; ours on the release)
	end
	local b = p.owner
	local t = b and b.entry
	if p.which == "2" and button == "LeftButton" and t and t.bufKey then
		if t.bufKey ~= View.tab then
			MelloUI:PlayUISound("tab")
		end
		View.Select(t.bufKey)
	end
end, "script")

local StandEnter = Perf.Shared("OnEnter on a chat view tab's stand-in", function(p)
	local b = p.owner
	if not b then
		return
	end
	if not InFight() then
		View.PlaceStands()   -- (the chat moved since: laid again before a click)
	end
	b:LockHighlight()
	if p.which == "2" then
		local entry = b.entry
		local tip = entry and entry.kind == "channel" and W.Tr(TEXT.channelTip):format(entry.number)
			or W.Tr(b.tabTip or TEXT.tabTip)
		W.ShowTooltip(b, b.tabName or "", tip)
	else
		local body = W.Tr(b.tipText or "")
		if b.tipArg1 then
			body = body:format(W.Tr(b.tipArg1):lower(), b.tipArg2)
		end
		W.ShowTooltip(b, W.Tr(b.tipTitle or ""), body)
	end
end, "script")

local StandLeave = Perf.Shared("OnLeave on a chat view tab's stand-in", function(p)
	local b = p.owner
	if b then
		b:UnlockHighlight()
		W.TipLeave(b)
	end
end, "script")

local StandDragStart = Perf.Shared("OnDragStart on a chat view tab's stand-in", function(p)
	local b = p.owner
	if p.which == "2" and b then
		View.DragStart(b.entry)
	end
end, "script")

-- a button's stand-in, made out of combat (nil in a fight: made after it): `which` "2", a tab's (its right click
-- the game's tab's), "1" a row button's (its click the game's own button's: Channels, Friends)
local function Stand(b, target, which)
	local p = stand[b]
	if p or InFight() or not target then
		return p
	end
	p = CreateFrame("Button", nil, UIParent, "SecureActionButtonTemplate")
	p:SetFrameStrata(View.frame:GetFrameStrata())
	p:SetFrameLevel(View.frame:GetFrameLevel() + 40)
	-- (both phases, as every secure button of ours: with the game's "act on key down" on, a button registered for the
	-- release alone never runs its secure action -- the user, 2026-10-15: "i still cant right click on the channel")
	p:RegisterForClicks("AnyUp", "AnyDown")
	p:SetAttribute("type" .. which, "click")
	p:SetAttribute("clickbutton" .. which, target)
	p.owner, p.which = b, which
	Perf.SetScript(p, "PostClick", StandPost)
	Perf.SetScript(p, "OnEnter", StandEnter)
	Perf.SetScript(p, "OnLeave", StandLeave)
	if which == "2" then
		p:RegisterForDrag("LeftButton")
		Perf.SetScript(p, "OnDragStart", StandDragStart)
		Perf.SetScript(p, "OnDragStop", TabDragStop)
	end
	stand[b] = p
	return p
end

-- every tab's stand-in at its tab's place while the tab shows, hidden else (out of combat; after a fight)
function View.PlaceStands()
	if WhenCalm(View.PlaceStands, "Chat view: the tabs' right click") then
		return
	end
	for _, t in pairs(View.tabs) do
		Stand(t.button, t.gameTab, "2")
	end
	for _, b in ipairs(View.buttons or {}) do
		Stand(b, b.gameButton, "1")
	end
	for _, b in ipairs(View.Log and View.Log.tabs or {}) do
		Stand(b, b.gameButton, "1")   -- (2.1.46: the combat log's filters, the game's buttons pressed)
	end
	local place = MelloUI.Reminders and MelloUI.Reminders.OverlayPlace
	for b, p in pairs(stand) do
		local over = (b.entry and b.entry.hit) or b   -- (a tab's strip: its name too)
		local shown = View.on and over:IsVisible() and place ~= nil and place(p, over) and true or false
		p:SetShown(shown)
	end
end

--------------------------------------------------------------------------------
-- Laying the rail out
--------------------------------------------------------------------------------

local placed = {}   -- [tab] = true while laid this pass (reused)

-- the rail's tabs placed from its scroll (the wheel over the rail, its bar): those out of it hidden
function View.PlaceRail()
	local rail = View.rail
	if not rail then
		return
	end
	if View.topLaid then
		return View.PlaceTop()
	end
	local step = Step()
	local okH, height = pcall(rail.GetHeight, rail)
	height = okH and Num(height) or 120
	local n = #View.order
	local fits = math.max(1, math.floor((height - 4) / step))
	View.railOffset = math.max(0, math.min(View.railOffset, n - fits))
	local named, hitW = not Folded(), HitW()
	wipe(placed)
	for idx, t in ipairs(View.order) do
		placed[t] = true
		local slot = idx - 1 - View.railOffset
		local shown = slot >= 0 and slot < fits
		if t ~= drag.t then   -- (the one dragged follows the pointer)
			t.button:ClearAllPoints()
			t.button:SetPoint("TOPLEFT", rail, "TOPLEFT", 6, -(4 + slot * step + (step - ICON) / 2))
		end
		if t.topArt then
			View.UnTop(t)   -- (lk-12: back from the game's tabs along the top)
		end
		t.label:ClearAllPoints()
		t.label:SetPoint("LEFT", t.button, "RIGHT", 6, 0)
		t.label:SetPoint("RIGHT", rail, "RIGHT", -8, 0)
		t.button:SetShown(shown or t == drag.t)
		t.label:SetShown((shown or t == drag.t) and named)
		t.hit:SetWidth(hitW)
		t.hit:SetShown(shown or t == drag.t)
	end
	for _, t in pairs(View.tabs) do
		if not placed[t] then
			t.button:Hide()
			t.label:Hide()
			t.hit:Hide()
		end
	end
	-- the bar: shown while they do not all fit, its thumb the share in view
	local bar, long = View.bar, n > fits
	if bar then
		View.railLaying = true
		bar:SetMinMaxValues(0, math.max(0, n - fits))
		bar:SetValue(View.railOffset)
		View.railLaying = false
		if long then
			local okB, bh = pcall(bar.GetHeight, bar)
			bh = okB and Num(bh) or height
			bar.thumb:SetHeight(math.max(12, bh * fits / n))
		end
		bar:SetShown(long)
	end
	View.Lit()
	View.PlaceStands()
end

-- (lk-12, stage 5) The tabs along the view's top as the game's chat tabs (View.TOP), in the rail's order: each as wide
-- as its name and its room (never under the least), its name on its middle and the art's foot, its count on its top
-- right; a tab that would pass the row's end hidden (as one scrolled out of the rail). The strip that takes the mouse
-- is the tab itself, its name drawn on it (the art under the name); the round button stands down. Laid again with the
-- rail (a window, a channel, a drag, a font)
function View.TabArt(t)
	local art = t.topArt
	if not art then
		art = MelloUI.Skin.ChatTab(t.hit)
		t.topArt = art
	end
	for _, group in ipairs({ art.ground, art.lit }) do
		for _, piece in ipairs(group) do
			piece:Show()
		end
	end
	return art
end

function View.PlaceTop()
	local rail, T = View.rail, View.TOP
	local tab = MelloUI.Skin.CHAT_TAB
	local okW, width = pcall(rail.GetWidth, rail)
	width = okW and Num(width) or 300
	local x = 0
	wipe(placed)
	for _, t in ipairs(View.order) do
		placed[t] = true
		View.TabArt(t)
		local label = t.label
		if label:GetParent() ~= t.hit then
			label:SetParent(t.hit)
		end
		label:ClearAllPoints()
		label:SetPoint("CENTER", t.hit, "CENTER", 0, tab.labelY)
		local okS, sw = pcall(label.GetStringWidth, label)
		local w = math.max(T.least, math.ceil((okS and Num(sw) or 0) + 2 * T.pad))
		local shown = x == 0 or x + w <= width
		if t ~= drag.t then
			t.hit:ClearAllPoints()
			t.hit:SetPoint("BOTTOMLEFT", rail, "BOTTOMLEFT", x, 0)
		end
		t.hit:SetSize(w, tab.height)
		t.topX, t.topW = x, w
		t.button:Hide()
		label:SetShown(shown or t == drag.t)
		t.hit:SetShown(shown or t == drag.t)
		View.CountHome(t.button)
		x = x + w + T.gap
	end
	for _, t in pairs(View.tabs) do
		if not placed[t] then
			t.button:Hide()
			t.label:Hide()
			t.hit:Hide()
		end
	end
	if View.bar then
		View.bar:Hide()
	end
	View.Lit()
	View.PlaceStands()
end

-- a tab back on the rail (Modern, Oldschool): the game's art hidden, its name on the rail again, its strip over its
-- round button, its count on the button's rim
function View.UnTop(t)
	local art = t.topArt
	for _, group in ipairs({ art.ground, art.on, art.lit }) do
		for _, piece in ipairs(group) do
			piece:Hide()
		end
	end
	art.glow:Hide()
	if t.label:GetParent() ~= View.rail then
		t.label:SetParent(View.rail)
	end
	local hit, b = t.hit, t.button
	hit:ClearAllPoints()
	hit:SetPoint("TOPLEFT", b, "TOPLEFT", -2, 2)
	hit:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", -2, -2)
	hit:SetWidth(HitW())
	t.topX, t.topW = nil, nil
	View.CountHome(b)
end

-- the wheel over the rail, its bar: not in a fight (the stand-ins cannot follow); nothing to scroll along the top
function View.ScrollRail(delta)
	if InFight() or View.topLaid then
		return
	end
	View.railOffset = View.railOffset - delta
	View.PlaceRail()
end

-- the channels you made (the Channels window's custom ones: GetChannelDisplayInfo's category), fn(name, number)
-- (2.1.75; a player on Discord: a channel "GIFM1456" on the rail "out of nowhere") whether one of the game's chat
-- windows shows a channel (its channel list, read: the game's own chat shows a channel's lines only in a window that
-- lists it, matched as it matches them, without case). Addons join channels of their own to talk to each other and
-- keep them out of every window, so no line of theirs ever shows; a channel the player joins (/join puts it in the
-- chat window) or adds to a window keeps its tab.
local function InAWindow(name)
	local want = name:lower()
	for i = 1, tonumber(rawget(_G, "NUM_CHAT_WINDOWS")) or 10 do
		local f = _G["ChatFrame" .. i]
		local list = type(f) == "table" and rawget(f, "channelList")
		if type(list) == "table" then
			for _, v in pairs(list) do
				if type(v) == "string" and not Secret(v) and v:lower() == want then
					return true
				end
			end
		end
	end
	return false
end

View.InAWindow = InAWindow   -- (2.1.75: Chat's Tab Switches Channel leaves the same channels out)

local function CustomChannels(fn)
	local count, info = rawget(_G, "GetNumDisplayChannels"), rawget(_G, "GetChannelDisplayInfo")
	if type(count) ~= "function" or type(info) ~= "function" then
		return
	end
	local okN, n = pcall(count)
	n = okN and Num(n) or 0
	for i = 1, n do
		local ok, name, header, _, number, _, _, category = pcall(info, i)
		name, number = ok and Plain(name), ok and Num(number)
		if ok and not Plain(header) and Plain(category) == "CHANNEL_CATEGORY_CUSTOM" and type(name) == "string"
			and name ~= "" and number and InAWindow(name) then
			fn(name, number)
		end
	end
end

-- the rail in the kept order: the known ones by it, a new one just above Whispers
local function Sort(order)
	local saved = M.db and M.db.viewOrder
	if type(saved) ~= "table" then
		return
	end
	local rank = {}
	for i, key in ipairs(saved) do
		rank[key] = i
	end
	local newAt = (rank[WHISPERS_KEY] or (#saved + 1)) - 0.5
	for i, t in ipairs(order) do
		t.rank = rank[t.key] or (newAt + i / 1000)
	end
	table.sort(order, function(a, b)
		return a.rank < b.rank
	end)
end

function View.Rail()
	if #View.order > 0 and WhenCalm(View.Rail, "Chat view: the rail") then
		return   -- (laid again after the fight: the stand-ins with it)
	end
	local order = View.order
	wipe(order)
	local maxWindows = tonumber(rawget(_G, "NUM_CHAT_WINDOWS")) or 10
	Windows(function(f, i)
		local name, shown, docked = WindowInfo(i)
		if type(name) == "string" and name ~= "" and (i == 1 or shown or docked) then
			local key = i <= maxWindows and ("w:" .. i) or ("t:" .. name)
			local t = View.tabs[f]
			if not t then
				t = NewTab(GlyphFor(name), "window", f)
				t.gameTab = rawget(_G, "ChatFrame" .. i .. "Tab")
				-- its font changed (its size in the game's tab menu, MelloUI's Chat Size, a Font Style): the rows
				hooksecurefunc(f, "SetFont", View.FontChanged)
				-- (2.1.58) the game's ring puts its pad navigation on a chat window: the view takes the controller (below)
				if type(f.SetGamepadFocus) == "function" then
					hooksecurefunc(f, "SetGamepadFocus", View.PadFocus)
				end
				if not View.bufs[f] then
					Buffer(f)
					if f ~= rawget(_G, "COMBATLOG") then
						Restore(f, key)   -- (the history kept over the last logout first)
					end
					Seed(f)
				end
			end
			t.key = key
			t.button.tabName, t.button.tabTip = name, TEXT.tabTip
			t.label:SetText(name)
			order[#order + 1] = t
		end
	end)
	CustomChannels(function(name, number)
		local key = "c:" .. name:lower()
		local t = View.tabs[key]
		if not t then
			t = NewTab("chat_channels", "channel", key)
			Buffer(key)
			Restore(key, key)
		end
		t.key, t.channel, t.number = key, name, number
		t.button.tabName, t.button.tabTip = name, TEXT.channelTip
		t.label:SetText(name)
		order[#order + 1] = t
	end)
	order[#order + 1] = View.whisperTab
	Sort(order)
	-- the open tab still there? (its window closed, its channel left, or none open yet: the first)
	local still = false
	for _, t in ipairs(order) do
		still = still or (t.bufKey ~= nil and t.bufKey == View.tab)
	end
	if not still then
		View.offset = 0
		View.Settle(View.scroller)
		View.tab = nil
		for _, t in ipairs(order) do
			if not View.tab and t.bufKey then
				View.tab = t.bufKey
			end
		end
		View.Ground()
	end
	View.FitRail()
	View.PlaceRail()
	View.Counts()
end

local railPending = false
local function RailNow()
	railPending = false
	if View.on then
		View.Rail()
	end
end

-- the rail again on the next frame (a channel joined or left: a burst of events once)
function View.RailSoon()
	if not railPending then
		railPending = true
		C_Timer.After(0, RailNow)
	end
end

local function Lit(t, on)
	local key = on and "selectedTrim" or "text"
	if View.framed then
		-- (2.1.117) the rail on the skin's frame's stone (View.SetFramed): its names in their own colours, not the ink
		t.label:SetTextColor(Pal(key))
	else
		View.Colour(t.label, key)
	end
	View.Shadow(t.label, View.framed)
	W.Paint(t.button.icon, key, "vertex")
	if View.topLaid then
		-- (lk-12: a game tab along the top: its selected art, no mark on a divider)
		if t.topArt then
			t.topArt.Select(on)
		end
		return false
	end
	if on and t.button:IsShown() then
		View.mark:ClearAllPoints()
		View.mark:SetPoint("TOP", t.button, "TOP", 0, 0)
		View.mark:SetPoint("BOTTOM", t.button, "BOTTOM", 0, 0)
		View.mark:SetPoint("LEFT", View.divider, "LEFT", -1, 0)
		return true
	end
	return false
end

function View.Lit()
	if not View.frame then
		return
	end
	local WV = View.Whispers
	local marked = false
	for _, t in ipairs(View.order) do
		local on
		if t.kind == "whispers" then
			on = WV ~= nil and WV.open
		else
			on = t.bufKey == View.tab
		end
		marked = Lit(t, on) or marked
	end
	View.mark:SetShown(marked)
end

function View.Counts()
	for key, t in pairs(View.tabs) do
		View.SetCount(t.button, key ~= View.tab and View.unread[key] or 0)
	end
end

-- the Whispers tab's count: every unread whisper while the window is closed; `pop` a new one -- the count pops in
-- and the rim lights once (Reduce Motion: shown at once, no light)
function View.WhisperCount(pop)
	local t = View.whisperTab
	local WV = View.Whispers
	if not (t and WV) then
		return
	end
	local shown = View.SetCount(t.button, (not WV.open) and WV.Total() or 0)
	if not (pop and shown) then
		return
	end
	local Anim = MelloUI.Anim
	if Anim.reduceMotion then
		return
	end
	Anim:Pop(t.button.countFrame, 0.25, 6)
	-- (lk-12: a game tab along the top lights with the game's own new-message glow)
	local glow = (View.topLaid and t.topArt) and t.topArt.glow or t.glow
	glow:SetAlpha(0.9)
	glow:Show()
	Anim:To(glow, "alpha", 0, 0.7, "outQuad")
end

-- a tab open: a window's lines, a channel's
function View.Select(key)
	if not View.tabs[key] then
		return
	end
	View.tab, View.offset = key, 0
	View.Settle(View.scroller)
	View.unread[key] = 0
	View.Ground()   -- (ch-02: the box at the open window's background)
	View.Lit()
	View.Counts()
	View.Fonts()   -- (each window its own size)
	View.Log.Show()   -- (2.1.46: the combat log's filters over its lines)
	View.Lay()
end

function View.FontChanged()
	if View.on then
		View.Fonts()
		View.Soon()
	end
end

--------------------------------------------------------------------------------
-- A channel you made: its lines on its own tab, from the game's channel event (all of them come there, whichever
-- window shows them); the rail again as you join or leave one
--------------------------------------------------------------------------------

local chanEvents
local args = {}   -- one event's arguments (reused: no table per line)

local OnChannel = Perf.Shared("OnEvent of the chat view's channels", function(_, event, ...)
	if event ~= "CHAT_MSG_CHANNEL" then
		View.RailSoon()   -- (joined, left, a channel list changed)
		return
	end
	local base = Plain((select(9, ...)))
	if type(base) ~= "string" or not View.on then
		return   -- (a secret name keys nothing: the line is still in its window)
	end
	local key = "c:" .. base:lower()
	if not View.tabs[key] then
		return
	end
	args[1], args[2], args[3], args[4], args[5], args[6], args[7], args[8], args[9], args[10], args[11], args[12],
		args[13], args[14], args[15], args[16], args[17] = ...
	-- its colour the game's: the channel's own (CHANNEL<n>), else every channel's
	local index = Num(args[8])
	local info = ChatTypeInfo and ((index and ChatTypeInfo["CHANNEL" .. index]) or ChatTypeInfo.CHANNEL)
	local r, g, b
	if info and Num(info.r) then
		r, g, b = info.r, info.g, info.b
	end
	View.Line(key, nil, r, g, b, nil, nil, nil, event, args)
end, "script")

function View.ListenChannels(on)
	if on and not chanEvents then
		chanEvents = CreateFrame("Frame")
		Perf.SetScript(chanEvents, "OnEvent", OnChannel)
	end
	if not chanEvents then
		return
	end
	if on then
		chanEvents:RegisterEvent("CHAT_MSG_CHANNEL")
		chanEvents:RegisterEvent("CHAT_MSG_CHANNEL_NOTICE")
		chanEvents:RegisterEvent("CHANNEL_UI_UPDATE")
	else
		chanEvents:UnregisterAllEvents()
	end
end

--------------------------------------------------------------------------------
-- The row of buttons: who you speak to, then Channels, Friends, the fight history, the settings
--------------------------------------------------------------------------------

-- (2.1.81: never in the Gamepad UI -- the game's chat line opened from MelloUI's code is taken by its pad UI in
-- MelloUI's run; LinkClick, above)
local function Open(slash)
	local open = ChatFrameUtil and ChatFrameUtil.OpenChat
	if type(open) == "function" and not MelloUI.Safe.GamepadUI() then
		open(slash, ChatFrame1)
	end
end

-- a channel's tab, right-clicked: speak in it, leave it (asked first: MelloUI:Confirm). MelloUI's own menu: nothing
-- of the game's chat is driven from it (the game's /join and /leave do the rest)
function View.ChannelMenu(t)
	-- (2.1.81: the game's menu is not opened from MelloUI's code in the Gamepad UI; LinkClick, above)
	if MelloUI.Safe.GamepadUI() or not (MenuUtil and MenuUtil.CreateContextMenu and t.channel and t.number) then
		return
	end
	MenuUtil.CreateContextMenu(t.button, function(_, root)
		root:CreateTitle(t.channel)
		root:CreateButton(W.Tr(TEXT.speakIn):format(t.channel), function()
			Open("/" .. t.number .. " ")
		end)
		root:CreateButton(W.Tr(TEXT.leave):format(t.channel), function()
			MelloUI:Confirm({
				text = W.Tr(TEXT.leaveAsk):format(t.channel),
				accept = W.Tr(TEXT.leave):format(t.channel),
				onAccept = function()
					local leave = rawget(_G, "LeaveChannelByName")
					if type(leave) == "function" then
						pcall(leave, t.channel)
					end
				end,
			})
		end)
	end)
end

local PickClick = Perf.Shared("OnClick on a chat view pick", function(b)
	Open(b.slash)
end, "script")

local ButtonEnter = Perf.Shared("OnEnter on a chat view button", function(b)
	local body = W.Tr(b.tipText or "")
	if b.tipArg1 then
		body = body:format(W.Tr(b.tipArg1):lower(), b.tipArg2)
	end
	W.ShowTooltip(b, W.Tr(b.tipTitle or ""), body)
end, "script")

local ACTIONS = {
	{ "channels", "Channels", "The chat channels you are in, the ones you made with /join too: join, leave, invite.",
		game = "ChatFrameChannelButton", function()
		local toggle = rawget(_G, "ToggleChannelFrame")
		if type(toggle) == "function" then
			toggle()
		end
	end },
	{ "friends", "Friends", "Your friends list.", game = "QuickJoinToastButton", function()
		local toggle = rawget(_G, "ToggleFriendsFrame")
		if type(toggle) == "function" then
			toggle()
		end
	end },
	{ "chart", "Fight History", "The damage meter's fights.", function()
		local meter = MelloUI:GetModule("Meter")
		if meter and type(meter.ToggleHistory) == "function" then
			meter.ToggleHistory()
		end
	end },
	{ "cog", "Chat Settings", "MelloUI's chat settings.", function()
		MelloUI:OpenConfig("chatpanel")
	end },
}

local ActionClick = Perf.Shared("OnClick on a chat view button", function(b)
	pcall(b.action)   -- (the windows it opens play their own sounds)
end, "script")

-- (0.25.0, the user's chat sheets) the row's buttons of MelloUI's icon set: a channel's letter button, and the
-- actions' (the letter drawn on a disc, and the widget glyphs, until then; still so in Oldschool's look)
local ROW_ART = { S = "chan_say", P = "chan_party", R = "chan_raid", I = "chan_instance", G = "chan_guild",
	Y = "chan_yell", W = "chan_whisper", E = "chan_emote", channels = "chat_channels", friends = "chat_friends",
	chart = "chat_history", cog = "chat_settings" }

local function ButtonRow(frame)
	View.buttons = {}
	local n = #PICKS + #ACTIONS
	for i = 1, n do
		local pick, act = PICKS[i], ACTIONS[i - #PICKS]
		local b = W.GlyphButton(frame, LETTER, act and act[1] or nil)
		if pick then
			local letter = b:CreateFontString(nil, "OVERLAY", "MelloUIFont_GameFontNormal")
			letter:SetPoint("CENTER", b, "CENTER", 0, 0)
			local info = ChatTypeInfo and ChatTypeInfo[pick[3]]
			if info and Num(info.r) then
				letter:SetTextColor(info.r, info.g, info.b)
			end
			letter:SetText(pick[1])
			View.Type(letter, "ChatButtonLetter", "MelloUIFont_GameFontNormal")
			b.label = letter
			b.slash, b.tipTitle, b.tipText = pick[2], pick[4], pick[5]
			Perf.SetScript(b, "OnClick", PickClick)
		else
			b.action, b.tipTitle, b.tipText = act[4], act[2], act[3]
			-- (the game's own button, pressed through a stand-in when the game has it: PlaceStands)
			b.gameButton = act.game and rawget(_G, act.game) or nil
			Perf.SetScript(b, "OnClick", ActionClick)
		end
		Perf.SetScript(b, "OnEnter", ButtonEnter)
		Perf.SetScript(b, "OnLeave", W.TipLeave)
		b:SetGlyph(ROW_ART[pick and pick[1] or act[1]])
		View.KitRim(b)
		View.buttons[i] = b
	end
end

local function PlaceButtons()
	local frame = View.frame
	local okW, width = pcall(frame.GetWidth, frame)
	width = okW and Num(width) or 400
	local n = #View.buttons
	local step = (width - 20) / n
	for i, b in ipairs(View.buttons) do
		b:ClearAllPoints()
		b:SetPoint("CENTER", frame, "BOTTOMLEFT", 10 + step * (i - 0.5), ROW_H / 2)
	end
end

-- every round button's rim: View.RimKit's (the icon set's own, the kit's only under Oldschool's painted chat)
function View.Rims()
	local Kit = View.RimKit()
	for _, t in pairs(View.tabs) do
		t.button:SetKit(Kit)
	end
	if View.whisperTab then
		View.whisperTab.button:SetKit(Kit)
	end
	for _, b in ipairs(View.buttons or {}) do
		b:SetKit(Kit)
	end
end

--------------------------------------------------------------------------------
-- The frame, and the game's chat out of sight under it
--------------------------------------------------------------------------------

-- the line you type in: its height while it shows, the lines rising over it
function View.Fit()
	local area, frame = View.area, View.frame
	if not area then
		return
	end
	local lift = 0
	if View.on then
		Windows(function(f)
			local box = f.editBox
			if box and box:IsShown() then
				local okH, h = pcall(box.GetHeight, box)
				lift = math.max(lift, (okH and Num(h)) or BOX_LIFT)
			end
		end)
	end
	area:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -12, ROW_H + 10 + lift + View.framePad.foot)
end

-- (2.1.37) the fold handle: its arrow pointing the way a click folds the rail, its tooltip saying so
function View.FoldLook()
	local fold = View.fold
	if fold then
		W.FlatDir(fold.arrow, Folded() and "right" or "left")
		-- (2.1.117: a skin's frame draws the handle itself -- View.SetFramed's pad.fold)
		local own = not (View.framed and View.framePad.fold)
		W.FlatShown(fold.plate, own)
		W.FlatShown(fold.arrow, own)
	end
end

local FoldClick = Perf.Shared("OnClick on the chat view's fold handle", function()
	MelloUI:PlayUISound("tick")
	MelloUI:NotifySettingChanged("Chat", "railIcons", not (M.db and M.db.railIcons == true))
	MelloUI:RefreshConfig()
end, "script")

local FoldEnter = Perf.Shared("OnEnter on the chat view's fold handle", function(f)
	if not (View.framed and View.framePad.fold) then
		W.FlatState(f.plate, true)
	end
	local folded = Folded()
	W.ShowTooltip(f, W.Tr(folded and TEXT.unfold or TEXT.fold), W.Tr(folded and TEXT.unfoldTip or TEXT.foldTip))
end, "script")

local FoldLeave = Perf.Shared("OnLeave on the chat view's fold handle", function(f)
	if not (View.framed and View.framePad.fold) then
		W.FlatState(f.plate, false)
	end
	W.TipLeave(f)
end, "script")

-- (2.1.117) The rail's room for its names. While a look types the rail's names in its own face (View.typed: the
-- Design Standard's tab label, larger than the view's own), the rail is as wide as its longest name needs, up to
-- RAIL_MORE over its own width (a longer name ends in dots as before); the frame, the line you type in and the
-- whisper window's people follow. Asked when the names or their face change (View.Rail, View.Fonts); in a fight
-- once it is over. True: the width changed.
local RAIL_MORE, RAIL_NAME = 48, RAIL_W - 54   -- (RAIL_NAME: a name's room on the rail, PlaceRail's anchors, less 4 of air)

function View.FitRail()
	local more = 0
	if View.frame and View.typed and not View.topLaid and View.typed("ChatTabLabel") then
		for _, t in ipairs(View.order) do
			local ok, w = pcall(t.label.GetUnboundedStringWidth, t.label)
			more = math.max(more, (ok and Num(w) or 0) - RAIL_NAME)
		end
		more = math.min(RAIL_MORE, math.ceil(more))
	end
	if more == (View.railMore or 0) or WhenCalm(View.FitRail, "Chat view: the rail's width") then
		return false
	end
	View.railMore = more
	View.LayFrame()
	if View.on then
		View.PlaceEditBoxes(true)
	end
	local WV = View.Whispers
	if WV and WV.Width then
		WV.Width()
	end
	return true
end

-- the rail folded or unfolded (railIcons changed): the frame laid again, the tabs, the line you type in. In a fight
-- once it is over (the tabs' stand-ins cannot follow there)
function View.SetFolded()
	if not View.frame or WhenCalm(View.SetFolded, "Chat view: the rail folded") then
		return
	end
	View.LayFrame()
	View.PlaceRail()
	if View.on then
		View.PlaceEditBoxes(true)
	end
end

-- (lk-12, stage 5) the frame's parts as the skin has them: the rail down the left (Modern, Oldschool), or the game's
-- chat tabs along the view's top over it (Default: View.topLaid) with the lines across the whole width, no divider and
-- no mark, the box's edges down (the game's chat box has none; its gold rim stands down there too: Rims:OwnEdge)
function View.LayFrame()
	local frame, rail, area = View.frame, View.rail, View.area
	if not (frame and rail and area) then
		return
	end
	local Skin = rawget(MelloUI, "Skin")
	local top = (type(Skin) == "table" and Skin.ChatTab and Skin.IsDefault()) and true or false
	View.topLaid = top
	rail:ClearAllPoints()
	if top then
		rail:SetPoint("BOTTOMLEFT", frame, "TOPLEFT", View.TOP.inset, 0)
		rail:SetPoint("BOTTOMRIGHT", frame, "TOPRIGHT", -View.TOP.inset, 0)
		rail:SetHeight(Skin.CHAT_TAB.height)
	else
		rail:SetPoint("TOPLEFT", frame, "TOPLEFT", 4, -4)
		rail:SetPoint("BOTTOMRIGHT", frame, "BOTTOMLEFT", RailW() - 2, ROW_H + 4)
	end
	local rw = RailW()
	area:SetPoint("TOPLEFT", frame, "TOPLEFT", top and View.TOP.inset or (rw + 16), -(12 + View.Log.Inset()))
	View.divider:ClearAllPoints()
	View.divider:SetPoint("TOPLEFT", frame, "TOPLEFT", rw, -8)
	View.divider:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", rw, ROW_H + 4)
	if View.bar then
		View.bar:ClearAllPoints()
		View.bar:SetPoint("TOPLEFT", frame, "TOPLEFT", rw - 5, -8)
		View.bar:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", rw - 5, ROW_H + 4)
	end
	if View.fold then
		View.fold:SetShown(not top)
		View.FoldLook()
	end
	-- (2.1.117) in a skin's frame (View.SetFramed) its lines stand for these: no edge, divider or row line of the view's
	local own = not top and not View.framed
	View.divider:SetShown(own)
	if top then
		View.mark:Hide()
	end
	for _, edge in ipairs(frame.panelEdges or {}) do
		edge:SetShown(own)
	end
	if View.hair then
		View.hair:SetShown(not View.framed)
	end
end

-- (2.1.117; the user's pick HUD A of docs/plans/hud-trade-oldschool.md) a frame of the skin's own round the view --
-- Oldschool's Book frame, laid by MelloUI_Oldschool's ChatPanel.lua on the view's own frame: its stone under the rail
-- and the button row, the paper between -- the view's own edge, divider and row line stand down, the rail's names keep
-- their colours (they lie on the frame's stone, not on the paper).
-- `pad` (a painted frame's own room, units; without it the view's): boxL / boxR / boxB -- the line you type in, in
-- from the rail's edge and from the view's right, and over the button row; foot -- what the lines' foot stands higher;
-- fold -- true: the frame draws the fold handle itself (the view's plate and arrow stand down); bar -- the lines'
-- scroll bar further in from the view's right and top (onto the frame's page); outL / outT / outR / outB -- what the
-- frame draws past the view's sides (View.DrawnRect counts them: the plate, the snapping, the screen's clamp)
View.framePad = { boxL = 4, boxR = 4, boxB = 2, foot = 0, fold = false, bar = 0, outL = 0, outT = 0, outR = 0, outB = 0 }

-- the lines' scroll bar inside the view's right edge, over the lines' foot
function View.LayBar()
	local bar, frame = View.lineBar, View.frame
	if bar and frame then
		local P = View.framePad
		bar:ClearAllPoints()
		bar:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -(4 + P.bar), -(12 + P.bar))
		bar:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -(4 + P.bar), ROW_H + 10 + P.foot)
	end
end

function View.SetFramed(on, pad)
	on = on and true or false
	local P = View.framePad
	local boxL, boxR, boxB = on and pad and pad.boxL or 4, on and pad and pad.boxR or 4, on and pad and pad.boxB or 2
	local foot, fold = on and pad and pad.foot or 0, (on and pad and pad.fold) and true or false
	local bar = on and pad and pad.bar or 0
	local outL, outT = on and pad and pad.outL or 0, on and pad and pad.outT or 0
	local outR, outB = on and pad and pad.outR or 0, on and pad and pad.outB or 0
	local reach = P.outL == outL and P.outT == outT and P.outR == outR and P.outB == outB
	local same = P.boxL == boxL and P.boxR == boxR and P.boxB == boxB and P.foot == foot and P.fold == fold
		and P.bar == bar
	if not reach then
		-- (the frame's reach past the view: its plate and its clamp on the screen again -- the Book frame's left rail
		-- stood past the screen's edge in the test game, the chat at its place by the edge)
		P.outL, P.outT, P.outR, P.outB = outL, outT, outR, outB
		if View.alerts.on then
			View.Alerts()   -- (the alert stack over the frame's top)
		end
		if View.on then
			MelloUI:Fire("drawn", "chat")
		end
	end
	if (View.framed or false) == on and same then
		return
	end
	local turned = (View.framed or false) ~= on
	View.framed = on
	P.boxL, P.boxR, P.boxB, P.foot, P.fold, P.bar = boxL, boxR, boxB, foot, fold, bar
	if turned then
		View.LayFrame()
		View.Lit()
	else
		View.FoldLook()
	end
	if not same then
		View.LayBar()
		View.Fit()
		if View.on and View.PlaceEditBoxes and not InCombatLockdown() then
			View.PlaceEditBoxes(true)
		end
	end
end

--------------------------------------------------------------------------------
-- The combat log under the view (2.1.46; sh4dd0w, Discord, 2026-11-11: the Combat Log tab "only displayed some useless
-- information such as crafts", live hits and heals never showed, and "closing the Blizzard combat-log filters window
-- then dumped a bunch of fight lines"; the user: "Fix all of it now, also the 2 missing log tabs").
-- Blizzard_CombatLog has the engine send its fight lines only while its window shows: its OnHide turns them off
-- (C_CombatLog.SetFilteredEventsEnabled(false)), its OnShow on again with a refilter of the whole log. The view keeps
-- the game's windows out of sight and the dock on another tab, so no fight line ever came. While the view is on:
--   * the lines kept on: the engine's switch put back on after the game turns it off (a post-hook on the switch;
--     nothing of the game's window shown, moved or written), the game's own state given back when the view goes off
--   * a refilter (a filter picked, the filters window closed): the log's copy emptied with the game's window (its
--     Clear), the replayed lines passed by while it runs, and read again from the game's window when it is over --
--     no backlog dumped as new lines
--   * the game's quick filters (its buttons over its log: "My Actions", "What happened to me?" and any the player
--     made) as a row of tabs over the lines while the Combat Log tab is open, the one in use lit; each pressed through
--     a secure stand-in on the game's own button (its OnClick, the game's code, runs untainted: the tabs' right click)
-- Nothing at login: hooked as the view is built, the row made the first time the Combat Log tab opens.
--------------------------------------------------------------------------------

local Log = { busy = false, keep = false, tabs = {}, H = 26, GAP = 4 }
View.Log = Log
TEXT.logFilterTip = "The game's combat log filter: what the Combat Log tab shows."

function Log.Frame()
	return rawget(_G, "COMBATLOG")
end

-- the engine's fight lines on while the view is (the game's own state otherwise: on while its window shows)
function Log.Keep(on)
	local CL = rawget(_G, "C_CombatLog")
	local api = CL and CL.SetFilteredEventsEnabled
	local log = Log.Frame()
	if type(api) ~= "function" or not log then
		return
	end
	Log.keep = on and true or false
	local okS, shown = pcall(log.IsShown, log)
	local want = Log.keep or (okS and shown == true)
	Log.setting = true
	pcall(api, want and true or false)
	Log.setting = false
end

-- the game turned them off (its window hidden by the dock): on again while the view is on
function Log.Switched(enabled)
	if Log.keep and not Log.setting and enabled ~= true then
		Log.Keep(true)
	end
end

-- the log's copy emptied (the game's window cleared: a refilter's start, the entries cleared)
function Log.Cleared()
	local buf = View.bufs[Log.Frame()]
	if buf then
		buf.count, buf.last = 0, 0
	end
	if View.on and View.tab == Log.Frame() then
		View.Lay()
	end
end

function Log.Started()
	Log.busy = true
	Log.Progress(0)
end

-- a refilter over: the copy read again from the game's window, the filter in use lit
function Log.Finished()
	Log.busy = false
	Log.Progress(1)   -- (the bar away)
	local log = Log.Frame()
	if not (log and View.bufs[log]) then
		return
	end
	Log.Cleared()
	if View.on then
		Seed(log)
		if View.tab == log then
			View.Lay()
		end
		Log.Refresh()
	end
end

-- hooked once, as the view is built (Blizzard_CombatLog loads with the chat; its filters' functions when it does)
function Log.Hook()
	local log = Log.Frame()
	local CL = rawget(_G, "C_CombatLog")
	if not Log.switchHooked and CL and type(CL.SetFilteredEventsEnabled) == "function" then
		Log.switchHooked = true
		hooksecurefunc(CL, "SetFilteredEventsEnabled", Log.Switched)
	end
	if log and not Log.clearHooked and log.Clear then
		Log.clearHooked = true
		hooksecurefunc(log, "Clear", Log.Cleared)
	end
	local ER = rawget(_G, "EventRegistry")
	if not Log.refilterHooked and ER and ER.RegisterCallback then
		Log.refilterHooked = true
		ER:RegisterCallback("OnCombatLogRefilterStarted", Log.Started, Log)
		ER:RegisterCallback("OnCombatLogRefilterUpdate", function(_, progress)
			Log.Progress(progress)
		end, Log)
		ER:RegisterCallback("OnCombatLogRefilterFinished", Log.Finished, Log)
	end
	-- (a filter picked: every pick goes through the engine's ApplyFilterSettings -- the game's own update of its
	-- buttons is called through a local of its file, out of a hook's reach; a group joined or left: by name)
	if not Log.filterHooked and CL and type(CL.ApplyFilterSettings) == "function" then
		Log.filterHooked = true
		hooksecurefunc(CL, "ApplyFilterSettings", function()
			Log.Refresh()
		end)
	end
	if not Log.buttonsHooked and type(rawget(_G, "Blizzard_CombatLog_Update_QuickButtons")) == "function" then
		Log.buttonsHooked = true
		hooksecurefunc("Blizzard_CombatLog_Update_QuickButtons", function()
			Log.Refresh()
		end)
	end
end

-- the game's quick filter buttons as it shows them (CombatLogQuickButtonFrameButton<n>, made by its filters)
local gameFilters = {}
function Log.GameButtons()
	wipe(gameFilters)
	for i = 1, 20 do
		local gb = rawget(_G, "CombatLogQuickButtonFrameButton" .. i)
		if not gb then
			break
		end
		local okS, shown = pcall(gb.IsShown, gb)
		if okS and shown == true then
			gameFilters[#gameFilters + 1] = gb
		end
	end
	return gameFilters
end

-- the filter in use (the game's: its saved filters' current one; nil while a temporary one is)
function Log.Current()
	local filters = rawget(_G, "Blizzard_CombatLog_Filters")
	local settings = rawget(_G, "Blizzard_CombatLog_CurrentSettings")
	if type(filters) ~= "table" or (type(settings) == "table" and settings.isTemp) then
		return nil
	end
	return Num(filters.currentFilter)
end

-- a tab of the row (made once, used again)
local function LogTab(i)
	local tab = Log.tabs[i]
	if tab then
		return tab
	end
	tab = CreateFrame("Button", nil, Log.row)
	local fs = tab:CreateFontString(nil, "OVERLAY", "MelloUIFont_GameFontHighlight")
	tab:SetFontString(fs)
	tab.Text = fs
	W.FlatTab(tab)
	tab.tipText = TEXT.logFilterTip
	tab:SetScript("OnEnter", function(self)
		W.ShowTooltip(self, self.tipTitle or "", W.Tr(self.tipText))
	end)
	tab:SetScript("OnLeave", W.TipLeave)
	Log.tabs[i] = tab
	return tab
end

-- the row as the game's filters stand: its names, the one in use lit, each tab's stand-in on the game's button
function Log.Refresh()
	local row = Log.row
	if not (row and row:IsShown()) then
		return
	end
	local current = Log.Current()
	local list = Log.GameButtons()
	local x = 0
	for i, gb in ipairs(list) do
		local tab = LogTab(i)
		local okT, name = pcall(gb.GetText, gb)
		name = okT and Plain(name)
		tab:SetText(type(name) == "string" and name or "")
		tab.tipTitle = tab:GetText()
		W.TabFit(tab, 10)
		tab:ClearAllPoints()
		tab:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", x, 0)
		local okW, w = pcall(tab.GetWidth, tab)
		x = x + ((okW and Num(w)) or 60) + Log.GAP
		local okI, id = pcall(gb.GetID, gb)
		tab:SetSelected(current ~= nil and okI and Num(id) == current)
		tab:Show()
		if tab.gameButton ~= gb then
			tab.gameButton = gb
			local p = stand[tab]
			if p and not InFight() then
				p:SetAttribute("clickbutton1", gb)
			end
		end
	end
	for i = #list + 1, #Log.tabs do
		Log.tabs[i]:Hide()
	end
	View.PlaceStands()
end

-- the row shown while the Combat Log tab is open (the lines under it), else away
function Log.Show()
	local log = Log.Frame()
	local want = View.on and log ~= nil and View.tab == log and #Log.GameButtons() > 0
	if want and not Log.row then
		local row = CreateFrame("Frame", nil, View.frame)
		row:SetHeight(Log.H)
		-- (2.1.51; the user's screenshots: the row over the first lines) made hidden: a new frame is shown, so its first
		-- show read as no change and the frame was never laid with the lines under it
		row:Hide()
		Log.row = row
		Log.MakeBar(row)
	end
	local row = Log.row
	if not row then
		return
	end
	local was = row:IsShown()
	row:SetShown(want)
	if want then
		row:ClearAllPoints()
		local x = View.topLaid and View.TOP.inset or (RailW() + 16)
		row:SetPoint("TOPLEFT", View.frame, "TOPLEFT", x, -8)
		row:SetPoint("TOPRIGHT", View.frame, "TOPRIGHT", -12, -8)
		Log.Refresh()
	else
		View.PlaceStands()
	end
	if was ~= want then
		View.LayFrame()   -- (the lines under the row, or up to the top again)
	end
end

-- (2.1.51; the user: "the default one has a Progress bar when loading, the Minimal one does not") a refilter's
-- progress under the filters' row, as the game's bar over its buttons: the on-screen line's bar (Core/Notice.lua) --
-- a dark track, the Bar Texture's fill with soft ends in the palette's gold -- shown from the refilter's start to its
-- end, in the gap between the row and the lines. Made with the row (the Combat Log tab's first open)
Log.BAR_H, Log.BAR_GAP = 4, 2
function Log.MakeBar(row)
	local track = CreateFrame("Frame", nil, row)
	W.Panel(track, { on = true, alpha = 0.85 })
	track:SetPoint("TOPLEFT", row, "BOTTOMLEFT", 0, -Log.BAR_GAP)
	track:SetPoint("TOPRIGHT", row, "BOTTOMRIGHT", 0, -Log.BAR_GAP)
	track:SetHeight(Log.BAR_H)
	track:Hide()
	local fill = CreateFrame("StatusBar", nil, track)
	fill:SetPoint("TOPLEFT", track, "TOPLEFT", 1, -1)
	fill:SetPoint("BOTTOMRIGHT", track, "BOTTOMRIGHT", -1, 1)
	fill:SetStatusBarTexture(W.BarFill())
	W.SoftEnds(fill)   -- (every bar's ends soft: the user, 2026-10-16)
	fill:SetMinMaxValues(0, 1)
	fill:SetValue(0)
	W.Paint(fill:GetStatusBarTexture(), "selectedTrim", "vertex")
	-- a Bar Texture chosen or switched: the fill dressed again
	W.OnBarTexture(nil, function()
		fill:SetStatusBarTexture(W.BarFill())
		W.Paint(fill:GetStatusBarTexture(), "selectedTrim", "vertex")
	end, Log)
	Log.track, Log.fill = track, fill
end

-- the refilter's share done (0 to 1, the game's OnCombatLogRefilterUpdate); the bar away once it is over
function Log.Progress(share)
	local fill = Log.fill
	if not fill then
		return
	end
	share = Num(share) or 0
	fill:SetValue(share < 0 and 0 or share > 1 and 1 or share)
	Log.track:SetShown(Log.busy and true or false)
end

-- how far the lines stand under the frame's top for the row (0 while it is away)
function Log.Inset()
	return (Log.row and Log.row:IsShown()) and (Log.H + Log.GAP) or 0
end

local function Build()
	if View.frame then
		return
	end
	local frame = CreateFrame("Frame", "MelloUIChatView", UIParent)
	frame:SetFrameStrata(ChatFrame1:GetFrameStrata())
	frame:SetFrameLevel(ChatFrame1:GetFrameLevel() + 5)
	frame:SetPoint("TOPLEFT", ChatFrame1, "TOPLEFT", -PAD, PAD + 2)
	frame:SetPoint("BOTTOMRIGHT", ChatFrame1, "BOTTOMRIGHT", PAD, -(ROW_H + PAD))
	W.Panel(frame, { on = true, alpha = 0.82, rim = "chat" })   -- (1.2.0: the gold rim, MelloUI.Rims)
	-- its empty parts take the click: nothing reaches the game's hidden chat under it (the user, 2026-10-15: a click
	-- on the rail "randomly selects somebody from chat for me to whisper him" -- a hidden line's player link)
	frame:EnableMouse(true)
	View.frame = frame
	-- the rail: clipped, the wheel scrolls its tabs; its divider, the open tab's mark on it
	local rail = CreateFrame("Frame", nil, frame)
	rail:SetPoint("TOPLEFT", frame, "TOPLEFT", 4, -4)
	rail:SetPoint("BOTTOMRIGHT", frame, "BOTTOMLEFT", RailW() - 2, ROW_H + 4)
	rail:SetClipsChildren(true)
	rail:EnableMouseWheel(true)
	rail:SetScript("OnMouseWheel", function(_, delta)
		View.ScrollRail(delta)   -- (not in a fight: the tabs' stand-ins cannot move there)
	end)
	rail:SetScript("OnSizeChanged", function()
		View.PlaceRail()
	end)
	View.rail = rail
	local divider = W.HairSolid(frame, "ARTWORK")
	divider:SetWidth(1)
	divider:SetPoint("TOPLEFT", frame, "TOPLEFT", RailW(), -8)
	divider:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", RailW(), ROW_H + 4)
	View.divider = divider
	local mark = W.Solid(frame, "OVERLAY", "selectedTrim")
	mark:SetWidth(3)
	View.mark = mark
	-- the rail's bar (shown while its tabs do not all fit) and the line a dragged tab lands on
	local bar = W.ThinScrollBar(frame, 3)
	bar:SetPoint("TOPLEFT", frame, "TOPLEFT", RailW() - 5, -8)
	bar:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", RailW() - 5, ROW_H + 4)
	bar:Hide()
	bar:SetScript("OnValueChanged", function(self, value)
		if View.railLaying then
			return
		end
		if InCombatLockdown() then
			View.railLaying = true
			self:SetValue(View.railOffset)   -- (held in a fight: the tabs' stand-ins cannot move)
			View.railLaying = false
			return
		end
		View.railOffset = math.floor((Num(value) or 0) + 0.5)
		View.PlaceRail()
	end)
	View.bar = bar
	-- (2.1.37) the fold handle on the rail's edge, halfway down: icons only, or the names again
	local fold = CreateFrame("Button", nil, frame)
	fold:SetSize(14, 30)
	fold:SetFrameLevel(frame:GetFrameLevel() + 8)
	fold:SetPoint("CENTER", divider, "CENTER", 0, 0)
	fold.plate = W.FlatOver(fold, "button")
	local arrow = CreateFrame("Frame", nil, fold)
	arrow:SetPoint("CENTER")
	arrow:SetSize(12, 12)
	fold.arrow = W.FlatOver(arrow, "arrow", { dir = "left", glyph = true })
	Perf.SetScript(fold, "OnClick", FoldClick)
	Perf.SetScript(fold, "OnEnter", FoldEnter)
	Perf.SetScript(fold, "OnLeave", FoldLeave)
	View.fold = fold
	local drop = W.Solid(rail, "OVERLAY", "selectedTrim")
	drop:SetHeight(2)
	drop:Hide()
	View.dropLine = drop
	-- the Whispers tab: the whisper window (ChatWhispers.lua), its count and its one light
	local wt = View.NewTab("chat_whispers", "whispers", nil)
	local wb = wt.button
	wt.key = WHISPERS_KEY
	wb.tabName, wb.tabTip = W.Tr(TEXT.whispers), TEXT.whispersTip
	local glow = wb:CreateTexture(nil, "OVERLAY", nil, 7)
	glow:SetTexture(ROUND_MASK)
	glow:SetBlendMode("ADD")
	glow:SetSize(ICON * 1.7, ICON * 1.7)
	glow:SetPoint("CENTER", wb, "CENTER", 0, 0)
	W.Paint(glow, "selectedTrim", "vertex")
	glow:SetAlpha(0)
	wt.label:SetText(W.Tr(TEXT.whispers))
	wt.glow = glow
	View.whisperTab = wt
	-- the row's hairline
	local hair = W.HairSolid(frame, "ARTWORK")
	hair:SetHeight(1)
	hair:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 8, ROW_H)
	hair:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -8, ROW_H)
	hair:SetShown(not View.framed)
	View.hair = hair
	-- the lines' holder: clips, takes the wheel and the links
	local area = CreateFrame("Frame", nil, frame)
	area:SetPoint("TOPLEFT", frame, "TOPLEFT", RailW() + 16, -12)
	area:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -12, ROW_H + 10)
	area:SetClipsChildren(true)
	area:EnableMouseWheel(true)
	area:SetScript("OnMouseWheel", function(_, delta)
		View.Scroll(delta)
	end)
	View.Links(area)
	area:SetScript("OnSizeChanged", function()
		View.Soon()
		PlaceButtons()
	end)
	View.area = area
	-- (2.1.89) the lines' bar, in the room right of them (View.LineBar): dragged or its track clicked, the lines
	-- follow -- the glide ended, the view at that line, its oldest line's top at the window's top (the top stop)
	local lineBar = W.ThinScrollBar(frame, 4, 10)
	lineBar:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -4, -12)
	lineBar:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -4, ROW_H + 10)
	lineBar:Hide()
	lineBar:SetScript("OnValueChanged", function(self, value)
		local buf = View.tab and View.bufs[View.tab]
		if self.laying or not buf then
			return
		end
		local _, top = self:GetMinMaxValues()
		View.Settle(View.scroller)
		View.offset = math.max(0, math.min(buf.count - 1, math.floor((Num(top) or 0) - (Num(value) or 0) + 0.5)))
		View.Lay()
		View.TopStop(View.scroller)   -- (at its top: the oldest line's top at the window's top)
	end)
	View.lineBar = lineBar
	ButtonRow(frame)
	PlaceButtons()
	-- (lk-12) no gold rim under Default (the game's chat box); the frame laid for the skin, and again at a switch
	local Rims = rawget(MelloUI, "Rims")
	if type(Rims) == "table" and Rims.OwnEdge then
		Rims:OwnEdge(frame)
	end
	View.LayFrame()
	local Skin = rawget(MelloUI, "Skin")
	if type(Skin) == "table" and Skin.Follow then
		Skin.Follow(View, View.SkinFollow)
	end
	-- the combat log adds its lines through its own window, which the Chat module's hook leaves out
	local log = rawget(_G, "COMBATLOG")
	if log and log.AddMessage then
		hooksecurefunc(log, "AddMessage", function(f, text, r, g, b)
			if View.on and not Log.busy then
				View.Line(f, text, r, g, b)
			end
		end)
	end
	-- (2.1.46) its lines kept coming while the view is on, a refilter read again, its filters as tabs (Log)
	Log.Hook()
	-- a window made, renamed, closed or docked (the game's tab menu: the stand-ins' right click): the rail again
	-- (after a fight: the stand-ins)
	local function WindowsChanged()
		if View.on and not WhenCalm(View.Apply, "Chat view: the windows") then
			View.Apply()
		end
	end
	for _, fn in ipairs({ "FCF_OpenNewWindow", "FCF_Close", "FCF_PopInWindow", "FCF_SetWindowName", "FCF_DockFrame",
		"FCF_UnDockFrame" }) do
		if type(rawget(_G, fn)) == "function" then
			hooksecurefunc(fn, WindowsChanged)
		end
	end
	-- (ch-02) a window's Background in its tab's menu (the stand-ins' right click: the game's colour picker), live: the box
	if type(rawget(_G, "FCF_SetWindowAlpha")) == "function" then
		hooksecurefunc("FCF_SetWindowAlpha", View.WindowAlpha)
	end
	-- the history written as the game logs out or reloads (the view on this session)
	local logout = CreateFrame("Frame")
	logout:RegisterEvent("PLAYER_LOGOUT")
	Perf.SetScript(logout, "OnEvent", function()
		local began = debugprofilestop()
		pcall(View.SaveHistory)
		if MelloUI.Perf and MelloUI.Perf.LogoutStep then
			MelloUI.Perf.LogoutStep("Chat view: the history kept", debugprofilestop() - began)
		end
	end)
	-- a new palette, the chat's parchment switched, the kit put on or taken off the chat: the look again
	local function Restyle()
		if View.on then
			View.Style()
			View.Soon()
		end
	end
	MelloUI:On("palette", Restyle, "Chat view")
	MelloUI:On("parchment", function(which)
		if which == "chat" then
			Restyle()
		end
	end, "Chat view parchment")
	-- (the configurator walk, 2026-11-04: Look > Fonts' Chat text changed the game's windows, the view's lines kept
	-- theirs -- the Fonts module sets the windows' font objects, which no SetFont hook sees) any font change: the rows
	MelloUI:On("fonts", View.FontChanged, "Chat view fonts")
	MelloUI:On("language", function()
		local tab = View.whisperTab
		if tab then
			tab.label:SetText(W.Tr(TEXT.whispers))
			tab.button.tabName, tab.button.tabTip = W.Tr(TEXT.whispers), TEXT.whispersTip
		end
		if View.on then
			View.Rail()
			View.PlaceRail()
			Log.Refresh()
		end
	end, "Chat view language")
	local Kit = MelloUI.Kit
	if Kit and Kit.OnCover then
		Kit:OnCover(function(group)
			if group == "chat" then
				Restyle()
			end
		end)
	end
end

-- (ch-02) the chat window whose background the box shows, and its id: the open tab's (each window its own, as the
-- game's dock shows them); General's for a channel's tab or a window past the numbered ones (no opacity kept for it)
function View.BoxWindow()
	local key = View.tab
	local t = key and View.tabs[key]
	if t and t.kind == "window" and type(key) == "table" and key.GetID then
		local ok, id = pcall(key.GetID, key)
		id = ok and Num(id)
		if id and id >= 1 and id <= (tonumber(rawget(_G, "NUM_CHAT_WINDOWS")) or 10) then
			return key, id
		end
	end
	return rawget(_G, "ChatFrame1"), 1
end

-- the panel's ground, from the chat's Background (None: clear) and Background Opacity
local function PanelAlpha()
	local db = M.db
	if M.Background and M.Background(db) == "none" then
		return 0
	end
	if db and db.windowAlphaOn and Num(db.windowAlpha) then
		return db.windowAlpha
	end
	-- (lk-12: the game's see-through chat box under Default -- its own chat window's alpha, as the game draws it)
	local Skin = rawget(MelloUI, "Skin")
	local _, id = View.BoxWindow()
	local alpha = View.topLaid and type(Skin) == "table" and Skin.ChatAlpha and Skin.ChatAlpha(id)
	if alpha then
		return alpha
	end
	return 0.82
end

-- (ch-02; the user, 2026-10-29: the background opacity set in the game's own sliders "does not update the background
-- opacity in real time") the box's ground at its alpha: View.Style's, and again as that alpha's source changes -- the
-- open tab, the game's Background picker on the shown window, MelloUI's own Background Opacity (Chat.lua)
function View.Ground()
	local frame = View.frame
	if frame and frame.panelFill then
		-- (2.1.32) a SharedMedia background picked in the Dark look's place (Chat.lua, M.Dark.File) at the same alpha
		local file = M.Dark and M.Dark.File and M.Dark.File()
		if file then
			MelloUI.Painter.Unpaint(frame.panelFill, "fill")
			MelloUI.SharedMedia.Lay(frame.panelFill, file, PanelAlpha())
		else
			MelloUI.SharedMedia.Unlay(frame.panelFill)
			W.Paint(frame.panelFill, "innerPanel", "fill", PanelAlpha())
		end
	end
end

local groundPending = false
local function GroundNow()
	groundPending = false
	if View.on then
		View.Ground()
	end
end

-- the game set a chat window's background opacity (FCF_SetWindowAlpha: its Background picker live as the slider moves,
-- its Cancel putting the old value back, a reset, MelloUI's own Background Opacity -- every window in a row): the box's
-- ground again on the next frame, once, when that window is the one it shows (read again then: the game saved it)
function View.WindowAlpha(f)
	if View.on and not groundPending and f ~= nil and f == View.BoxWindow() then
		groundPending = true
		C_Timer.After(0, GroundNow)
	end
end

-- the look: the paper or the dark panel, the rims, every colour
function View.Style()
	local frame = View.frame
	if not frame then
		return
	end
	-- (the chat's Parchment, the reskin on or off: Chat.lua's M.ChatInked)
	local paper = M.ChatInked and M.ChatInked() or false
	local turned = (View.paper and true or false) ~= paper
	View.paper = paper
	local Kit = MelloUI.Kit
	if paper and not View.sheet and Kit and Kit.ParchmentSheet then
		View.sheet = Kit:ParchmentSheet(frame, frame, { rect = frame, margin = 3 })
	end
	if View.sheet then
		View.sheet:SetShown(paper)
	end
	View.Ground()
	-- the paper switched: the fonts again (its face, no outline; View.Font) -- the painted chat's windows tell it by
	-- their own font's change, the view on its own paper by nobody else
	if turned then
		View.Fonts()
	end
	View.Rims()
	View.Lit()
	local WV = View.Whispers
	if WV and WV.Restyle then
		WV.Restyle()
	end
end

local saved = {}   -- [edit box] = { level, points }: how the view found it
local boxHooked = {}

local FitBox = Perf.Shared("OnShow / OnHide of a chat edit box (the chat view)", function()
	if View.on then
		View.Fit()
		if View.Tongue then
			View.Tongue.Lay()   -- (2.1.91: the language switch comes with the line you type in)
		end
	end
end, "script")

-- (2.1.91) the box going: the language switch off it, whatever the box still answers about itself inside its own OnHide
local FitBoxGone = Perf.Shared("OnHide of a chat edit box (the chat view)", function(box)
	if View.on then
		View.Fit()
		if View.Tongue then
			View.Tongue.Lay(box)
		end
	end
end, "script")

-- (2.1.92; the user, 2026-11-27: "Clicking to change the language from Orcish does nothing") the game opens the line
-- you type in with Show, then SetFrameStrata("DIALOG") and Raise (ChatFrameUtil.ActivateChat): the language switch,
-- laid at the Show, stood under the risen line, which took its click. Laid again after each.
function View.BoxRaised()
	if View.on and View.Tongue then
		View.Tongue.Lay()
	end
end

-- the line you type in: over the lines' foot, above the view; put back as it was when the view goes
local function PlaceEditBoxes(on)
	Windows(function(f)
		local box = f.editBox
		if not box then
			return
		end
		pcall(box.SetIgnoreParentAlpha, box, on)
		local was = saved[box]
		if on then
			if not was then
				was = { level = box:GetFrameLevel(), points = {} }
				for p = 1, box:GetNumPoints() do
					was.points[p] = { box:GetPoint(p) }
				end
				saved[box] = was
			end
			box:SetFrameLevel(View.frame:GetFrameLevel() + 20)
			box:ClearAllPoints()
			-- (2.1.117: in a skin's painted frame its own room, View.SetFramed's pad)
			local P = View.framePad
			box:SetPoint("BOTTOMLEFT", View.frame, "BOTTOMLEFT", (View.topLaid and 0 or RailW()) + P.boxL, ROW_H + P.boxB)
			box:SetPoint("BOTTOMRIGHT", View.frame, "BOTTOMRIGHT", -P.boxR, ROW_H + P.boxB)
			if not boxHooked[box] then
				boxHooked[box] = true
				Perf.HookScript(box, "OnShow", FitBox)
				Perf.HookScript(box, "OnHide", FitBoxGone)
				hooksecurefunc(box, "SetFrameStrata", View.BoxRaised)
				hooksecurefunc(box, "Raise", View.BoxRaised)
			end
		elseif was then
			box:SetFrameLevel(was.level)
			box:ClearAllPoints()
			for _, pt in ipairs(was.points) do
				box:SetPoint(unpack(pt))
			end
			saved[box] = nil
		end
	end)
	if not on and M.SetEditBoxOnTop then
		M.SetEditBoxOnTop(M.db and M.db.editBoxTop)   -- (the Chat module's own place again)
	end
end
View.PlaceEditBoxes = PlaceEditBoxes   -- (2.1.37: the rail folded, View.SetFolded)

-- (lk-12) MelloUI.Skin's follower: a Default / Modern switch lays the frame again for the skin (the tabs along the top,
-- or the rail), the line you type in, the box's alpha and the lines with it
function View.SkinFollow()
	if not View.frame then
		return
	end
	View.LayFrame()
	if View.on then
		PlaceEditBoxes(true)
		View.PlaceRail()
		View.Fit()
		View.Style()
		View.Soon()
	end
end

local COLUMN = { "ChatFrameMenuButton", "ChatFrameChannelButton", "QuickJoinToastButton", "MelloUIFightHistoryButton",
	"ChatFrameToggleVoiceDeafenButton", "ChatFrameToggleVoiceMuteButton" }

-- the Fader's chat fade on the view while the game's windows are out of sight under it (Fader.lua ChatFrames)
local function Regather()
	local Fader = MelloUI.Fader
	if Fader and Fader.Regather then
		Fader:Regather("chat")
	end
end

local held = {}   -- [game frame] = { alpha, mouse, wheel }: how the view found it, given back as it was

-- a game frame out of sight: alpha 0, no mouse (its own state noted the first time)
local function Hold(f, wheel)
	if not (f and f.SetAlpha) then
		return
	end
	if not held[f] then
		local okA, a = pcall(f.GetAlpha, f)
		local okM, m = pcall(f.IsMouseEnabled, f)
		local h = { alpha = okA and Num(a) or 1, mouse = okM and Plain(m) }
		-- (2.1.29) its clicks and the pointer kept apart where the client tells them apart: a window that takes only
		-- the pointer (Copy Chat's hover) gets no clicks back -- EnableMouse(true) gave it both, and a top-level chat
		-- window taking clicks rises over what is beside it
		if f.IsMouseClickEnabled and f.IsMouseMotionEnabled then
			local okC, c = pcall(f.IsMouseClickEnabled, f)
			local okO, o = pcall(f.IsMouseMotionEnabled, f)
			h.clicks, h.motion = okC and Plain(c), okO and Plain(o)
		end
		if wheel then
			local okW, w = pcall(f.IsMouseWheelEnabled, f)
			h.wheel = okW and Plain(w)
			local okL, l = pcall(f.GetHyperlinksEnabled, f)
			h.links = okL and Plain(l)
		end
		held[f] = h
	end
	f:SetAlpha(0)
	f:EnableMouse(false)
	if wheel then
		pcall(f.EnableMouseWheel, f, false)
		if held[f].links ~= nil then
			pcall(f.SetHyperlinksEnabled, f, false)   -- (its lines' links answer clicks without the mouse otherwise)
		end
	end
end

local function Let(f)
	local h = f and held[f]
	if not h then
		return
	end
	held[f] = nil
	f:SetAlpha(h.alpha)
	if h.clicks ~= nil and h.motion ~= nil and f.SetMouseClickEnabled then
		pcall(f.SetMouseClickEnabled, f, h.clicks)
		pcall(f.SetMouseMotionEnabled, f, h.motion)
	elseif h.mouse ~= nil then
		f:EnableMouse(h.mouse)
	end
	if h.wheel ~= nil then
		pcall(f.EnableMouseWheel, f, h.wheel)
	end
	if h.links ~= nil then
		pcall(f.SetHyperlinksEnabled, f, h.links)
	end
end

--------------------------------------------------------------------------------
-- The language you speak, switched from the view (2.1.91; the user, 2026-11-27: "Where is the button in chat to switch
-- the ingame language?", "I mean to speak darnassian, orcish etc"; pick B of BuildData/output/chat_language_sketch:
-- the language's name on the line you type in is the button)
--
-- The game's Language list is in its own chat menu, opened by its own button (ChatFrameMenuButton, a dropdown button:
-- it opens on the press itself, so no secure stand-in's click opens it), and the view holds that button out of sight
-- with the rest of the column. The language is never set from MelloUI's code: the edit box's languageID would be
-- MelloUI's, and the game reads it with every line sent. So the game's own button is the one pressed. While the view
-- is on, the line you type in shows and the language's name stands on it (Chat.lua's Speak label: a character who
-- speaks more than one), the button lies on that name -- invisible (its window is at alpha 0), with the mouse, over
-- the box -- and the menu it opens is the game's own, hung from there. Its place, size, level and layer are noted the
-- first time and given back when the view goes; while no name shows it only loses the mouse. Under the pointer the
-- name gets a wash and says what the click does (post-hooks of the button's OnEnter / OnLeave, once). Not in the
-- Gamepad UI: the game's pad chat menu has the list.
--------------------------------------------------------------------------------

do
	local Tongue = { was = nil, on = false, label = nil, hooked = false, sticky = false, PAD = 4, LIFT = 10,
		STRATA = "FULLSCREEN" }
	View.Tongue = Tongue

	local function Button()
		return rawget(_G, "ChatFrameMenuButton")
	end

	-- the name, its box, its width and its inset while the switch can stand on it; nil else
	function Tongue.Where()
		if not View.on or MelloUI.Safe.GamepadUI() or not M.SpokenName then
			return nil
		end
		local label, box, width, inset = M.SpokenName()
		if not (label and box and box.IsVisible and box:IsVisible()) then
			return nil
		end
		width = Num(width)
		if not (width and width > 0) then
			return nil
		end
		return label, box, width, Num(inset) or 0
	end

	local Enter = Perf.Shared("OnEnter on the game's chat menu button (the chat view's language switch)", function()
		local label = Tongue.on and Tongue.label
		if not label then
			return
		end
		if not label.wash then
			label.wash = label:CreateTexture(nil, "BACKGROUND")
			W.Paint(label.wash, "hover", "fill", 0.35)
		end
		label.wash:ClearAllPoints()
		label.wash:SetPoint("TOPLEFT", label.text, "TOPLEFT", -Tongue.PAD, 2)
		label.wash:SetPoint("BOTTOMRIGHT", label.text, "BOTTOMRIGHT", Tongue.PAD, -2)
		label.wash:Show()
		W.ShowTooltip(label, TEXT.language, TEXT.languageTip, nil, "ANCHOR_TOP")
	end, "script")

	local Leave = Perf.Shared("OnLeave on the game's chat menu button (the chat view's language switch)", function()
		local label = Tongue.label
		if label and label.wash then
			label.wash:Hide()
		end
		if label and GameTooltip:GetOwner() == label then
			GameTooltip:Hide()
		end
	end, "script")

	-- (2.1.92; the user in game, after the button stood on top -- their /fstack -- and the click still opened nothing)
	-- a click outside the line you type in takes its focus, and an empty line then closes (the game's
	-- ShouldDeactivateChatOnEditFocusLost): the name and the switch went with it before the menu could open. The game
	-- keeps the line's focus for a frame registered for that (ChatFrameUtil.RegisterForStickyFocus, as its dressing
	-- room's dropdown is) that says so -- a dropdown button does while the mouse is on it or on its menu
	-- (DropdownButtonMixin:HasStickyFocus). Its own chat menu button registered while the switch stands on the name, its
	-- own answer asked; let go with the switch
	function Tongue.Sticky(on)
		local util, gm = rawget(_G, "ChatFrameUtil"), Button()
		if not (type(util) == "table" and gm and type(util.RegisterForStickyFocus) == "function"
			and type(util.UnregisterForStickyFocus) == "function") then
			return
		end
		on = on and true or false
		if on ~= Tongue.sticky then
			Tongue.sticky = on
			pcall(on and util.RegisterForStickyFocus or util.UnregisterForStickyFocus, gm)
		end
	end

	-- (2.1.92; the user's probe at the press: the game handed it to ChatFrame1EditBox, the button above it and under
	-- the pointer all the same -- a line with the keyboard's focus takes every press inside its own rect) the line's
	-- clickable rect stops before the name while the switch stands on it (its hit rect's right inset: the name, its
	-- room and the inset it stands in), and is given back as it was with the switch
	function Tongue.Hit(box, right)
		local kept = Tongue.hit
		if kept and (not box or kept.box ~= box) then
			pcall(kept.box.SetHitRectInsets, kept.box, kept.l, kept.r, kept.t, kept.b)
			Tongue.hit, kept = nil, nil
		end
		if not (box and box.SetHitRectInsets and box.GetHitRectInsets) then
			return
		end
		if not kept then
			local ok, l, r, t, b = pcall(box.GetHitRectInsets, box)
			if not ok then
				return
			end
			kept = { box = box, l = Num(l) or 0, r = Num(r) or 0, t = Num(t) or 0, b = Num(b) or 0 }
			Tongue.hit = kept
		end
		pcall(box.SetHitRectInsets, box, kept.l, math.max(kept.r, right), kept.t, kept.b)
	end

	-- the game's button on the name while one shows, without the mouse else (`gone`: a box hiding right now)
	function Tongue.Lay(gone)
		local gm = Button()
		if not gm then
			return
		end
		local label, box, width, inset = Tongue.Where()
		if label and gone ~= nil and box == gone then
			label = nil
		end
		if not label then
			if Tongue.on then
				Tongue.on = false
				gm:EnableMouse(false)
				Tongue.Sticky(false)
				Tongue.Hit(nil)
				Leave()
			end
			return
		end
		if not Tongue.was then
			local was = { level = gm:GetFrameLevel(), strata = gm:GetFrameStrata(), points = {} }
			local okS, w, h = pcall(gm.GetSize, gm)
			was.w, was.h = okS and Num(w) or 32, okS and Num(h) or 32
			for p = 1, gm:GetNumPoints() do
				was.points[p] = { gm:GetPoint(p) }
			end
			Tongue.was = was
		end
		if not Tongue.hooked then
			Tongue.hooked = true
			Perf.HookScript(gm, "OnEnter", Enter)
			Perf.HookScript(gm, "OnLeave", Leave)
		end
		local okH, height = pcall(box.GetHeight, box)
		height = okH and Num(height) or BOX_LIFT
		-- (the button's column is drawn at another scale than the box: the name's measures, the box's, in the button's)
		local okB, boxScale = pcall(box.GetEffectiveScale, box)
		local okG, own = pcall(gm.GetEffectiveScale, gm)
		boxScale, own = okB and Num(boxScale), okG and Num(own)
		local k = (boxScale and own and own > 0) and boxScale / own or 1
		-- (2.1.92; the user in game: the click still did nothing) a layer above every chat line's, whatever lifts the box
		-- (its own DIALOG and Raise, its top-level rise on a click) or stands at its level: only the name's room
		gm:SetFrameStrata(Tongue.STRATA)
		gm:SetFrameLevel(math.min(box:GetFrameLevel() + Tongue.LIFT, 10000))
		gm:ClearAllPoints()
		gm:SetPoint("RIGHT", box, "RIGHT", (-inset + Tongue.PAD) * k, 0)
		gm:SetSize((width + 2 * Tongue.PAD) * k, height * k)
		gm:EnableMouse(true)
		-- (2.1.92; the user in game: the hover reached it -- the name's wash, /fstack -- and a press did not: its clicks
		-- and its motion each switched on where the client tells them apart, whatever left one off)
		if gm.SetMouseClickEnabled and gm.SetMouseMotionEnabled then
			pcall(gm.SetMouseClickEnabled, gm, true)
			pcall(gm.SetMouseMotionEnabled, gm, true)
		end
		Tongue.on, Tongue.label = true, label
		Tongue.Sticky(true)
		Tongue.Hit(box, inset + width + Tongue.PAD)
	end

	-- the view going: the button as the game had it (its alpha and mouse are Let's, after this)
	function Tongue.Back()
		local gm, was = Button(), Tongue.was
		Leave()
		Tongue.was, Tongue.on, Tongue.label = nil, false, nil
		Tongue.Sticky(false)
		Tongue.Hit(nil)
		if not (gm and was) then
			return
		end
		gm:SetFrameStrata(was.strata)
		gm:SetFrameLevel(was.level)
		gm:SetSize(was.w, was.h)
		gm:ClearAllPoints()
		for _, pt in ipairs(was.points) do
			gm:SetPoint(unpack(pt))
		end
	end
end

-- (2.1.92; the user in game, 2026-11-27: the language's name and the view's scroll bar took no click -- "there might be
-- some invisible layer on top of it") a held window's own controls are frames of their own: its scroll bar (with the
-- bar's arrows, track and thumb), its scroll-to-bottom button, its resize grip and its click-anywhere button (the IM
-- style's, over the whole window). Unseen with the window they still took the mouse -- along the view's right edge and
-- its bottom corner, over it once the game raises the window (a chat window is top-level). Held and let go with it
local CONTROLS = { "ScrollBar", "ScrollToBottomButton", "ResizeButton", "clickAnywhereButton" }
-- a control's children and theirs, `depth` steps down (the bar's arrows and track, the track's thumb): no table made
local function ControlKids(Do, depth, ...)
	for i = 1, select("#", ...) do
		local k = select(i, ...)
		Do(k)
		if depth > 1 then
			ControlKids(Do, depth - 1, k:GetChildren())
		end
	end
end
local function Controls(f, Do)
	for _, key in ipairs(CONTROLS) do
		local c = rawget(f, key)
		if type(c) == "table" and c.EnableMouse then
			Do(c)
			ControlKids(Do, 2, c:GetChildren())
		end
	end
end
View.CONTROLS = CONTROLS   -- (the tests')

local function HideGame(on)
	if on then
		View.hiding = true   -- (first: the Fader lets the game's windows go, ChatPanel's no-fade stands aside)
		Regather()
	end
	local Do = on and Hold or Let
	Windows(function(f, i)
		Do(f, true)
		Controls(f, Do)   -- (2.1.92)
		Do(rawget(_G, "ChatFrame" .. i .. "Tab"))
	end)
	Do(rawget(_G, "GeneralDockManager"))
	for _, name in ipairs(COLUMN) do
		Do(rawget(_G, name))
	end
	if not on then
		View.hiding = false   -- (last: the game's windows back as they were before the Fader takes them again)
		Regather()
	end
end

--------------------------------------------------------------------------------
-- The controller in the view (2.1.58; a player's feedback, TheLastAlliance, 2026-11-17: "Selecting Chat from the
-- gamepad ring menu leaves the default yellow Blizzard UI selection chevron stuck on the chat border, and there is no
-- controller navigation/support within the chat frame itself ... consider binding LB / RB to cycle through the
-- vertical chat tab icons on the left side (and/or allowing D-pad scrolling)"; the user: "Yes, build it")
--
-- The game's ring puts the game's own pad navigation on the selected chat window (its SetGamepadFocus: the
-- FrameControlsManager takes the frame, the pointer on its edit box) -- a window this view has replaced. While the
-- game's focus stands on a chat window the view has the controller, through MelloUI's one pad system (a part of the
-- view shown for exactly that long, MelloUI.Gamepad's G.Own over the game's):
--   LB / RB        the tab before / after the open one, round the rail (the Whispers tab passed: it opens a window)
--   D-pad up/down  the lines, a wheel step a press, again while held; the right stick scrolls them too
--   A, B           the game's own, untouched: A on its edit box, B its step back out of the chat
-- The game's pointer is unseen meanwhile (MelloUI.Gamepad, as over every MelloUI window holding the pad). The focus
-- gone from the chat (the game's B, another window, the Gamepad UI off): the controller given back. Nothing of the
-- game's is written or called; one post-hook a chat window (View.Rail), nothing made before the first time.
--------------------------------------------------------------------------------
do
	local PT = {
		FIRST = 0.35, AGAIN = 0.1,   -- s: a held D-pad arm scrolls again
		STICK = 6,                    -- the right stick at full tilt: wheel steps a second
		DEAD = 0.2,                   -- its dead zone
	}
	local pad = { frame = nil, held = nil, wait = 0, turn = 0, coins = nil }
	View.pad = pad

	local function OnChat()
		local G = MelloUI.Gamepad
		local f = G and G.GameFocus and G.GameFocus()
		return f ~= nil and View.bufs[f] ~= nil
	end

	-- the tab before or after the open one (the Whispers tab passed), round the rail
	local function Turn(step)
		local order = View.order
		local n, at = #order, nil
		for i = 1, n do
			if order[i].bufKey ~= nil and order[i].bufKey == View.tab then
				at = i
			end
		end
		local i = at or (step > 0 and 0 or n + 1)
		for _ = 1, n do
			i = i + step
			if i < 1 then
				i = n
			elseif i > n then
				i = 1
			end
			local t = order[i]
			if t and t.kind ~= "whispers" and t.bufKey ~= nil and View.tabs[t.bufKey] then
				if t.bufKey ~= View.tab then
					MelloUI:PlayUISound("tab")
					View.Select(t.bufKey)
				end
				return
			end
		end
	end
	pad.Turn = Turn

	local function Press(name, down)
		if name == "PREV" or name == "NEXT" then
			if down then
				Turn(name == "PREV" and -1 or 1)
			end
		elseif name == "UP" or name == "DOWN" then
			if down then
				pad.held, pad.wait = name, PT.FIRST
				View.Scroll(name == "UP" and 1 or -1)
			elseif pad.held == name then
				pad.held = nil
			end
		end
	end

	-- each frame while the view has the controller: the game's focus still on a chat window (else given back), a
	-- held arm's repeat, the right stick
	local function Sticks(_, _, _, ry, dt)
		if not (View.on and OnChat()) then
			pad.Off()
			return
		end
		dt = tonumber(dt) or 0
		if pad.held then
			pad.wait = pad.wait - dt
			if pad.wait <= 0 then
				pad.wait = PT.AGAIN
				View.Scroll(pad.held == "UP" and 1 or -1)
			end
		end
		ry = tonumber(ry) or 0
		local a = math.abs(ry)
		if a > PT.DEAD then
			pad.turn = pad.turn + (ry < 0 and -1 or 1) * (a - PT.DEAD) / (1 - PT.DEAD) * PT.STICK * dt
			while pad.turn >= 1 do
				pad.turn = pad.turn - 1
				View.Scroll(1)
			end
			while pad.turn <= -1 do
				pad.turn = pad.turn + 1
				View.Scroll(-1)
			end
		else
			pad.turn = 0
		end
	end

	local function Make()
		local G = MelloUI.Gamepad
		local f = CreateFrame("Frame", nil, View.frame)
		f:SetSize(1, 1)
		f:EnableMouse(false)
		f:Hide()
		-- the prompts over the rail's top: LB and RB (the tabs), the D-pad (the lines)
		local coins, at = {}, nil
		for _, key in ipairs({ "PADLSHOULDER", "PADRSHOULDER", "DIRPAD" }) do
			local c = G.Coin()
			c:SetParent(f)
			if at then
				c:SetPoint("LEFT", at, "RIGHT", 4, 0)
			else
				c:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
			end
			c:SetFrameLevel(f:GetFrameLevel() + 2)
			coins[#coins + 1], at = { c, key }, c
		end
		pad.frame, pad.coins = f, coins
		G.Own(f, {
			over = true, walk = true, press = Press, sticks = Sticks,
			keys = { PADLSHOULDER = "PREV", PADRSHOULDER = "NEXT", PADDUP = "UP", PADDDOWN = "DOWN" },
		})
	end

	function pad.On()
		local G = MelloUI.Gamepad
		if not (View.on and View.frame and G and G.Own and G.On and G.On()) then
			return false
		end
		if not pad.frame then
			Make()
		end
		pad.held, pad.turn = nil, 0
		-- over the view's top left; with the tabs along the view's top (the Default skin) over the tab row (seen in the
		-- test client, 2026-11-17: laid on the frame's top there, the prompts stood on the first tabs)
		pad.frame:ClearAllPoints()
		if View.topLaid and View.rail then
			pad.frame:SetPoint("BOTTOMLEFT", View.rail, "TOPLEFT", 0, 2)
		else
			pad.frame:SetPoint("BOTTOMLEFT", View.frame, "TOPLEFT", 4, 2)
		end
		for _, c in ipairs(pad.coins) do
			G.SetCoin(c[1], c[2])   -- (the pad in use's faces)
			c[1]:Show()
		end
		pad.frame:Show()
		return true
	end

	function pad.Off()
		pad.held = nil
		if pad.frame and pad.frame:IsShown() then
			pad.frame:Hide()
		end
	end

	-- (a post-hook on each chat window's SetGamepadFocus, View.Rail) the game's focus put on a chat window
	function View.PadFocus()
		if View.on then
			pad.On()
		end
	end
end

function View.Wanted()
	return M.isEnabled and M.db ~= nil and M.db.view == "minimal"
end

-- What the view draws round the game's chat (1.2.0; the user, 2026-10-21: Edit Layout's Chat plate not the minimal
-- chat's size, "we had this issue on the minimap"): its frame laid round ChatFrame1, the rail and the row of buttons
-- in it. Edit Layout's plate of the dock takes it (UI Modifications' `box`), as the minimap's takes its DrawnRect.
-- Screen px; nil while the view is off (the game's chat is what shows then)
function View.DrawnRect()
	if not (View.on and View.frame) then
		return nil
	end
	local l, b, r, t = MelloUI.Safe.ScreenRect(View.frame)
	-- (2.1.117) with a skin's painted frame round the view: what it draws past the view's sides too (View.SetFramed)
	local P = View.framePad
	if l and (P.outL > 0 or P.outT > 0 or P.outR > 0 or P.outB > 0) then
		local ok, s = pcall(View.frame.GetEffectiveScale, View.frame)
		s = ok and Num(s) or 1
		l, b, r, t = l - P.outL * s, b - P.outB * s, r + P.outR * s, t + P.outT * s
	end
	return l, b, r, t
end

-- The alert stack on the view (2.1.117; the brain, 2026-12-09, from the shell's VM turn 16: the world refresh notice,
-- its minimize button, the play time alert and the Battle.net toast stood up to 18 units past the screen's left).
-- The game hangs its chat alert stack (ChatAlertFrame: BOTTOMLEFT on ChatFrame1ButtonFrame's TOPLEFT -1, 27, its
-- XML place; every alert lays itself on the stack) from its chat's button frame, which the view leaves standing left
-- of the chat. While the view is on, in every look, the stack hangs from the view's own top left (over the frame a
-- skin paints round it: View.framePad's outT); off, the game's place again (its anchors as the game last set them).
-- Out of combat only: in a fight, once it ends. A post-hook on the stack's SetPoint (the game sets it from its XML
-- alone; an addon may move it -- never per frame) keeps the new place as the game's and hangs it on the view again,
-- our own call passed by
View.alerts = { X = 6, Y = 4, home = nil, on = false, hooked = false, busy = false,
	moved = setmetatable({}, { __mode = "k" }) }

-- the stack's anchors as the game (or an addon) set them, to give back; none kept while any reads as a secret or
-- names the view
function View.AlertsKeep(stack)
	local okN, n = pcall(stack.GetNumPoints, stack)
	if not okN or type(n) ~= "number" or Secret(n) then
		return
	end
	local home = {}
	for i = 1, n do
		local ok, p, rel, rp, x, y = pcall(stack.GetPoint, stack, i)
		if not ok or Secret(p) or Secret(rel) or Secret(rp) or Secret(x) or Secret(y) or rel == View.frame then
			return
		end
		home[#home + 1] = { p, rel, rp, x, y }
	end
	View.alerts.home = home
end

function View.Alerts()
	local A, stack = View.alerts, _G.ChatAlertFrame
	if not (stack and stack.SetPoint and stack.ClearAllPoints) or WhenCalm(View.Alerts, "Chat view: the alert stack") then
		return
	end
	if not A.hooked then
		A.hooked = true
		hooksecurefunc(stack, "SetPoint", View.AlertsMoved)
		if type(stack.UpdateAnchors) == "function" then
			hooksecurefunc(stack, "UpdateAnchors", View.AlertsChain)
		end
	end
	if View.on and View.frame then
		if not A.on then
			View.AlertsKeep(stack)
			A.on = true
		end
		A.busy = true
		stack:ClearAllPoints()
		stack:SetPoint("BOTTOMLEFT", View.frame, "TOPLEFT", A.X, View.framePad.outT + A.Y)
		A.busy = false
	elseif A.on then
		A.on = false
		local home = A.home
		if home and #home > 0 then
			A.busy = true
			stack:ClearAllPoints()
			for _, p in ipairs(home) do
				stack:SetPoint(p[1], p[2], p[3], p[4], p[5])
			end
			A.busy = false
		end
	end
	View.AlertsChain()
end

-- (the VM's game, 2026-12-09: the Battle.net toast stayed 18 units past the screen's left) the stack lays the Friends
-- button first (QuickJoinToastButton, priority 0) and hangs the next alert -- the Battle.net toast -- on its top; with
-- Chat Buttons on, MelloUI_Chat keeps that button in the game's button column (Chat.lua's Social), which the view
-- leaves off the screen's left. While the view is on, an alert the stack hung on the Friends button standing off the
-- stack hangs where the stack's first alert stands (the stack's own justification); after each of the game's layouts
-- (an alert coming or going, never per frame: a post-hook on the stack's UpdateAnchors) and when the view comes on;
-- off, its anchors back where the game had them (until the game lays it again)
function View.AlertsChain()
	local A, stack, social = View.alerts, _G.ChatAlertFrame, _G.QuickJoinToastButton
	if not stack or WhenCalm(View.AlertsChain, "Chat view: the alert chain") then
		return
	end
	if not A.on then
		for f, m in pairs(A.moved) do
			local ok, _, rel = pcall(f.GetPoint, f, 1)
			if ok and not Secret(rel) and rel == stack then
				f:ClearAllPoints()
				f:SetPoint(m[1], m[2], m[3], m[4], m[5])
			end
			A.moved[f] = nil
		end
		return
	end
	local subs = rawget(stack, "alertFrameSubSystems")
	if not (social and social.GetPoint and type(subs) == "table") then
		return
	end
	local okS, _, home = pcall(social.GetPoint, social, 1)
	if not okS or Secret(home) or home == stack then
		return
	end
	local okJ, point, relPoint = pcall(stack.GetPointsForJustification, stack, stack)
	if not (okJ and type(point) == "string" and type(relPoint) == "string") then
		point, relPoint = "BOTTOMLEFT", "BOTTOMLEFT"
	end
	for _, sub in ipairs(subs) do
		local f = type(sub) == "table" and rawget(sub, "anchorFrame")
		if type(f) == "table" and f ~= social and f.GetPoint and f.SetPoint then
			local ok, p, rel, rp, x, y = pcall(f.GetPoint, f, 1)
			if ok and not (Secret(p) or Secret(rel) or Secret(rp) or Secret(x) or Secret(y)) and rel == social then
				A.moved[f] = { p, rel, rp, x, y }
				f:ClearAllPoints()
				f:SetPoint(point, stack, relPoint, 0, 0)
			end
		end
	end
end

-- (the post-hook) someone else set the stack's place: kept as the game's, the view's again
function View.AlertsMoved(stack)
	local A = View.alerts
	if A.busy or not A.on then
		return
	end
	View.AlertsKeep(stack)
	View.Alerts()
end

-- on, off, or laid again (the Chat module's Apply, a setting, a whisper window opened)
function View.Apply()
	local WV = View.Whispers
	if View.Wanted() then
		Build()
		local was = View.on
		View.on = true
		View.frame:Show()
		View.Rail()
		HideGame(true)
		PlaceEditBoxes(true)
		-- (2.1.91) the language switch: the game's chat buttons parented as the view needs them, the name on the line
		-- you type in shown under this view too (Chat.lua's Speak), the game's menu button on it
		if M.ChatButtonsAgain then
			M.ChatButtonsAgain()
		end
		View.Tongue.Lay()
		View.Fit()
		View.Fonts()
		View.Style()
		if not was then
			View.offset = 0
			View.Settle(View.scroller)
			if WV then
				WV.Listen(true)
			end
			View.ListenChannels(true)
			if M.WhisperModeAgain then
				M.WhisperModeAgain()   -- (whispers kept in the main chat, as for the popups)
			end
		end
		View.WhisperCount(false)
		Log.Keep(true)   -- (2.1.46: the combat log's fight lines kept coming under the view)
		Log.Show()
		View.Lay()
		View.Alerts()   -- (2.1.117: the game's alert stack on the view's top left)
		if not was then
			MelloUI:Fire("drawn", "chat")   -- (the dock's plate: View.DrawnRect)
		end
	elseif View.on then
		View.on = false
		if WV then
			WV.Hide()
			WV.Listen(false)
		end
		View.ListenChannels(false)
		if M.WhisperModeAgain then
			M.WhisperModeAgain()
		end
		View.pad.Off()   -- (2.1.58: the controller given back with the view)
		View.Tongue.Back()   -- (2.1.91: the game's chat menu button where the game had it, before its alpha and mouse)
		HideGame(false)
		if M.ChatButtonsAgain then
			M.ChatButtonsAgain()   -- (Chat Buttons' own say again, and the name as it says)
		end
		if M.Alpha then
			M.Alpha.Apply()   -- (2.1.78: the game's windows take Background Opacity now that they show: Alpha.Held)
		end
		PlaceEditBoxes(false)
		Log.Keep(false)   -- (the game's own again: on while its window shows)
		Log.Show()
		View.frame:Hide()
		View.PlaceStands()   -- (hidden with the view; after a fight)
		View.Alerts()   -- (the game's place for its alert stack again)
		MelloUI:Fire("drawn", "chat")
	end
	if M.Copy then
		M.Copy.Hook()   -- (2.1.24: Copy Chat's button on the view or on the game's windows; off: away)
	end
end
