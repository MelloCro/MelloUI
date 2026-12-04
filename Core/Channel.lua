--------------------------------------------------------------------------------
-- MelloUI - Channel (2.1.116; docs/plans/dungeon-call.md)
--
-- ONE hidden chat channel through which MelloUI players reach each other: the boat times (MelloUI_Map's
-- MapBoats.lua, 2.1.98) and Dungeon Call (MelloUI_DungeonCall). It was the boats' own; two users of it made it the
-- core's (one system per job). The channel is joined a while after the login while any feature wants it, and left
-- when none does; its notices ("Joined Channel: [MelloUI]") stay out of the chat; every addon message of a prefix a
-- feature listens to is handed to that feature, whatever way it came (the channel, a whisper, the party, the guild).
--
--   Channel.NAME                                   the channel's name
--   Channel.Want(owner, on[, joined])              a feature wants the channel, or no longer (owner: its name). The
--                                                  first want joins it T.JOIN_AFTER seconds after this file loaded
--                                                  (the login's own work first); joined() is called once it is there
--                                                  (at once when it already is). Left when no owner wants it
--   Channel.Id() -> number | nil                   the channel's number while joined
--   Channel.Listen(prefix, fn)                     fn(prefix, msg, kind, sender) for every addon message of `prefix`
--                                                  (a secret one never; fn nil: no longer). The prefix registered
--   Channel.Send(prefix, msg[, kind[, target]]) -> sent
--                                                  kind nil or "CHANNEL": on the channel (false while not joined);
--                                                  else the game's kind ("WHISPER" with the name as target, "PARTY",
--                                                  "RAID", "GUILD")
--   Channel.Group() -> "RAID" | "PARTY" | nil       the kind that reaches your group now
--
-- Nothing at login: the event frame is made at the first Listen or Want.
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = ns.MelloUI
local Perf = MelloUI.Perf:Scope("Channel")
local Safe = MelloUI.Safe
local Secret, Finite = Safe.IsSecret, Safe.Finite
local pairs, pcall, type, rawget, next = pairs, pcall, type, rawget, next

local Channel = {}
MelloUI.Channel = Channel

local T = {
	NAME = "MelloUI",
	JOIN_AFTER = 30,   -- seconds after the load the channel is joined at the earliest (the boats' T.JOIN_AFTER before)
}
Channel.T = T
Channel.NAME = T.NAME

local S = {
	loaded = GetTime and GetTime() or 0,
	wants = {},        -- [owner] = true
	joined = {},       -- [owner] = its joined() while it waits for the channel
	listen = {},       -- [prefix] = fn
	frame = nil,
	planned = false,   -- a join is planned
	filtered = false,  -- the channel's notices kept out of the chat
	count = { sent = 0, got = 0 },
}
Channel.S = S

function Channel.Id()
	local get = rawget(_G, "GetChannelName")
	if not get then
		return nil
	end
	local ok, id = pcall(get, T.NAME)
	id = ok and Finite(id) or nil
	return id and id > 0 and id or nil
end

function Channel.Group()
	if IsInRaid and IsInRaid() then
		return "RAID"
	elseif IsInGroup and IsInGroup() then
		return "PARTY"
	end
	return nil
end

local function OnEvent(_, _, prefix, msg, kind, sender)
	if Secret(prefix) or Secret(msg) or Secret(kind) or Secret(sender) then
		return
	end
	local fn = S.listen[prefix]
	if fn then
		S.count.got = S.count.got + 1
		fn(prefix, msg, kind, sender)
	end
end

local function Frame()
	local f = S.frame
	if not f then
		f = CreateFrame("Frame")
		Perf.SetScript(f, "OnEvent", OnEvent)
		S.frame = f
	end
	return f
end

-- the channel's own notices kept out of the chat
local function Notice(_, _, _, _, _, _, _, _, _, _, name)
	return not Secret(name) and name == T.NAME
end

local function Filter()
	if S.filtered then
		return
	end
	S.filtered = true
	local CU = rawget(_G, "ChatFrameUtil")
	local add = CU and CU.AddMessageEventFilter or rawget(_G, "ChatFrame_AddMessageEventFilter")
	if type(add) == "function" then
		pcall(add, "CHAT_MSG_CHANNEL_NOTICE", Notice)
	end
end

function Channel.Listen(prefix, fn)
	if type(prefix) ~= "string" then
		return
	end
	S.listen[prefix] = fn
	local f = Frame()
	if fn then
		local CI = rawget(_G, "C_ChatInfo")
		if CI and CI.RegisterAddonMessagePrefix then
			pcall(CI.RegisterAddonMessagePrefix, prefix)
		end
		f:RegisterEvent("CHAT_MSG_ADDON")
	elseif not next(S.listen) then
		f:UnregisterEvent("CHAT_MSG_ADDON")
	end
end

function Channel.Send(prefix, msg, kind, target)
	if type(prefix) ~= "string" or type(msg) ~= "string" then
		return false
	end
	if kind == nil or kind == "CHANNEL" then
		kind, target = "CHANNEL", Channel.Id()
		if not target then
			return false
		end
	end
	local CI = rawget(_G, "C_ChatInfo")
	if not (CI and CI.SendAddonMessage) then
		return false
	end
	local ok = pcall(CI.SendAddonMessage, prefix, msg, kind, target)
	if ok then
		S.count.sent = S.count.sent + 1
	end
	return ok
end

local function Joined()
	if not Channel.Id() then
		return
	end
	for owner, fn in pairs(S.joined) do
		S.joined[owner] = nil
		pcall(fn)
	end
end

local function Join()
	S.planned = false
	if not next(S.wants) then
		return
	end
	Filter()
	if not Channel.Id() then
		local join = rawget(_G, "JoinTemporaryChannel")
		if join then
			pcall(join, T.NAME)
		end
	end
	-- (the game joins at once; its number may come a moment later)
	Joined()
	if next(S.joined) then
		C_Timer.After(2, Joined)
	end
end

function Channel.Want(owner, on, joined)
	if type(owner) ~= "string" then
		return
	end
	if on then
		S.wants[owner] = true
		if type(joined) == "function" then
			S.joined[owner] = joined
		end
		Frame()
		if Channel.Id() then
			Filter()
			Joined()
		elseif not S.planned then
			S.planned = true
			local wait = T.JOIN_AFTER - ((GetTime and GetTime() or 0) - S.loaded)
			if wait > 0 then
				C_Timer.After(wait, Join)
			else
				Join()
			end
		end
		return
	end
	S.wants[owner], S.joined[owner] = nil, nil
	if not next(S.wants) and Channel.Id() then
		local leave = rawget(_G, "LeaveChannelByName")
		if leave then
			pcall(leave, T.NAME)
		end
	end
end
