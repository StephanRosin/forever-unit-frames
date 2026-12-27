local _, ns = ...

local Votes, Safe = ns.Community.Votes, ns.Secrets
local Sync = {}
ns.Community.VoteSync = Sync
local PREFIX = "FUFHearts1"
local JOIN_RETRY, QUERY_INTERVAL, BACKOFF = 120, 120, 15
local LOOKUP_INTERVAL = 2
local attach, confirmed
local nextLookup = 0
local book, scope, channel, ticker, registered, joined, nextJoin
local routes, status = {}, "waiting"
local sent, received, resultCode = 0, 0, nil

local function state(value)
    if status == value then return end
    status = value
    ns.Fire("COMMUNITY_SYNC")
end

function Sync.Status() return status end

local function blocked()
    return InCombatLockdown() or (C_ChatInfo.InChatMessagingLockdown and C_ChatInfo.InChatMessagingLockdown())
end

local function channelID()
    local id = Safe.Call(GetChannelName, channel)
    if type(id) == "number" and id > 0 then return id end
end

local function join(now)
    local id = channelID()
    if id or now < nextJoin then return id end
    nextJoin = now + JOIN_RETRY
    -- Never leave another channel or take the last slot. No permanent
    -- membership, no ordinary chat messages, even on a refused join.
    if not JoinTemporaryChannel or not GetChannelList or select("#", GetChannelList()) >= 19 * 3 then return end
    joined = true
    local ok, result = pcall(JoinTemporaryChannel, channel)
    if not ok or result == false then joined = nil end
    return channelID()
end

local function nextQuery(now)
    return now + QUERY_INTERVAL + math.random(0, 60)
end

local function route(kind, target, now)
    if not target then routes[kind] = nil; return end
    local r = routes[kind]
    if not r or r.target ~= target then
        -- A vote may predate the join, or have been made while offline.
        local dirty, queries = {}, {}
        for card in pairs(book.known) do
            queries[card] = now + math.random(1, 6)
            local key = card .. "." .. book.id
            if book.rows[key] then dirty[key] = true end
        end
        routes[kind] = { target = target, queue = {}, queued = {}, heard = {},
            dirty = dirty, queries = queries, retry = 0 }
    end
end

local function send(kind, r, msg, now)
    local target = kind == "CHANNEL" and r.target or nil
    local result = Safe.Call(C_ChatInfo.SendAddonMessage, PREFIX, scope .. msg, kind, target)
    if kind == "CHANNEL" then
        resultCode = tostring(result)
        if result == 0 or result == true then sent = sent + 1 end
    end
    if result == 0 or result == true then return true end
    r.retry = now + BACKOFF
    return false
end

-- One packet per tick across all routes. Local clicks have priority and
-- multiple changes to one heart coalesce into the latest revision.
local function transmit(now)
    for kind, r in pairs(routes) do
        local key = next(r.dirty)
        if key and now >= r.retry then
            if send(kind, r, "D" .. key .. ":" .. book.rows[key], now) then r.dirty[key] = nil end
            return
        end
    end
    -- Take the oldest due job across routes. Even a catalogue with
    -- more cards than ticks per interval must leave room for replies.
    local kind, route, card, due
    for k, r in pairs(routes) do
        if now >= r.retry then
            local reply = r.unsent and r.retry or r.reply
            if reply and reply <= now and (not due or reply < due) then
                kind, route, card, due = k, r, nil, reply
            end
            for key, at in pairs(r.queries) do
                if at <= now and (not due or at < due) then
                    kind, route, card, due = k, r, key, at
                end
            end
        end
    end
    if not route then return end
    if card then
        if send(kind, route, Votes.Summary(book, card), now) then
            route.queries[card] = nextQuery(now)
        end
    else
        local msg = route.unsent or Votes.Reply(book, route, now)
        if msg then
            if send(kind, route, msg, now) then route.unsent = nil else route.unsent = msg end
        end
    end
end

local function tick()
    if blocked() then return end
    local now = GetTime()
    -- A name-only login can precede the GUID even after entering the
    -- world. Reuse the transport timer until we know the realm group.
    if not confirmed and now >= nextLookup then
        nextLookup = now + LOOKUP_INTERVAL
        attach()
    end
    route("CHANNEL", join(now), now)
    route("GUILD", IsInGuild and IsInGuild(), now)
    local raid = IsInRaid()
    route("RAID", raid, now)
    route("PARTY", not raid and IsInGroup(), now)
    transmit(now)
    local main = routes.CHANNEL
    state(main and main.retry <= now and "on" or "waiting")
end

local function stop()
    if ticker then ticker:Cancel(); ticker = nil end
    routes = {}
    if joined and channel and LeaveChannelByName then Safe.Call(LeaveChannelByName, channel) end
    joined = nil
end

local function start()
    if ForeverUnitFramesDB.communitySyncOff then state("off"); return end
    if ticker or not book or not C_ChatInfo or not C_ChatInfo.SendAddonMessage then return end
    if not registered then
        local result = Safe.Call(C_ChatInfo.RegisterAddonMessagePrefix, PREFIX)
        -- Success and DuplicatePrefix both mean that we can receive.
        registered = result == 0 or result == 1 or result == true
        if not registered then return end
    end
    nextJoin = GetTime() + 4
    ticker = C_Timer.NewTicker(1, tick)
end

function Sync.Toggle()
    local db = ForeverUnitFramesDB
    if db.communitySyncOff then
        db.communitySyncOff = nil
        state("waiting")
        start()
    else
        db.communitySyncOff = true
        stop()
        state("off")
        -- Disabling messages must not cancel local realm resolution.
        if not confirmed then Sync.Ensure() end
    end
end

-- Forever can supply a realm name before (or without) a positive ID.
-- Keep the channel name short and independent of spaces and punctuation.
local function namedRealm()
    local name = Safe.Call(GetNormalizedRealmName)
    if type(name) ~= "string" or name == "" then name = Safe.Call(GetRealmName) end
    if type(name) ~= "string" or name == "" then return end
    name = name:lower():gsub("[%s%p]", "")
    if name == "" then return end
    local n = 5381
    for i = 1, #name do n = (n * 33 + name:byte(i)) % 4294967296 end
    return ("n%08x"):format(n)
end

-- Realm groups reported for Forever, December 2026. Only use confirmed
-- assignments. Unknown internal servers stay separate when no name exists.
-- Source: WuberAddon/wuber, 093468ea, Wuber/Core/Base.lua (server census).
local worlds = {}
local function servers(world, ...)
    for _, id in ipairs({ ... }) do worlds[id] = world end
end
servers("EUPvE", 6841, 6855, 6937, 6939, 6941, 6945, 6947, 6949)
servers("EUPvP", 6842, 6856, 6938, 6940, 6942, 6946, 6948, 6950)
servers("EURPPvP", 6943, 6951)
servers("USPvE", 6794, 6796, 6797, 6921, 6923, 6925, 6929, 6931, 6933)
servers("USPvP", 6798, 6800, 6801, 6922, 6924, 6926, 6930, 6932, 6934)
servers("USRP", 6928, 7055)
servers("USRPPvP", 6927, 6935)

-- Some builds return blank realm names and zero for both realm APIs.
-- Extract only the server number. Never persist or send a character GUID.
local function serverID()
    local guid = Safe.Call(UnitGUID, "player")
    if type(guid) == "string" then
        local server = guid:match("^Player%-(%d+)%-")
        if server and tonumber(server) > 0 then return tonumber(server) end
    end
    local native = tonumber(Safe.Call(GetNativeRealmID))
    if native and native > 0 then return native end
end

local realmName, server, world, side
attach = function()
    local id = tonumber(Safe.Call(GetRealmID))
    local faction = Safe.Call(UnitFactionGroup, "player")
    if faction ~= "Alliance" and faction ~= "Horde" then return end
    realmName = realmName or namedRealm()
    server = serverID() or server
    local carryChoices = side == faction and not confirmed
    confirmed = worlds[server] or worlds[id] or confirmed
    local realm = confirmed or realmName or server or (id and id > 0 and id)
    if not realm then return end
    world, side = realm, faction
    local suffix = faction:sub(1, 1)
    local key = realm .. suffix
    if scope ~= key .. ";" then
        stop()
        sent, received, resultCode = 0, 0, nil
        scope, channel = key .. ";", "FUFHearts" .. suffix .. realm
        local db = ForeverUnitFramesDB
        if type(db.communityVotes) ~= "table" then db.communityVotes = {} end
        local migrated = false
        local function migrate(previous)
            if not previous or db.communityVotes[key] then return end
            local prior = previous .. suffix
            if db.communityVotes[prior] then
                migrated = true
                db.communityVotes[key], db.communityVotes[prior] = db.communityVotes[prior], nil
            end
        end
        migrate(realmName)
        migrate(server)
        if id and id > 0 then migrate(id) end
        book = Votes.Open(db.communityVotes, key, migrated)
        Votes.Attach(book, carryChoices)
    end
    start()
end

-- Local diagnostics only. A successful send means enqueued by WoW.
-- The channel can also echo our own messages.
function Sync.Debug()
    ns.Print(("votes: server=%s realm=%s faction=%s ready=%s sync=%s"):format(
        server or "-", world or "-", side or "-", tostring(Votes.Ready()), status))
    ns.Print(("channel=%s slot=%s prefix=%s sent=%d received=%d result=%s"):format(
        channel or "-", channel and channelID() or "-", tostring(registered == true),
        sent, received, resultCode or "-"))
end

-- Retry only when a player has actually opened the gallery. The button
-- remains usable during login and does not depend on a chat connection.
local retry
function Sync.Ensure()
    if book and confirmed then return end
    attach()
    if confirmed or ticker or retry then return end
    retry = C_Timer.NewTicker(LOOKUP_INTERVAL, function()
        if not confirmed and not ticker then attach() end
        if confirmed or ticker then retry:Cancel(); retry = nil end
    end)
end

ns.On("PLAYER_LOGIN", attach)
ns.On("PLAYER_ENTERING_WORLD", attach)
ns.On("PLAYER_LOGOUT", function()
    if ticker then ticker:Cancel(); ticker = nil end
    if retry then retry:Cancel(); retry = nil end
end)

ns.Listen("COMMUNITY_VOTES", function(key)
    if key then
        for _, r in pairs(routes) do r.dirty[key] = true end
    end
end)

ns.On("CHAT_MSG_ADDON", function(_, prefix, msg, kind, sender, _, _, localID, name)
    if not ticker or Safe.Plain(prefix, "string") ~= PREFIX or blocked() then return end
    local r = routes[Safe.Plain(kind, "string")]
    if not r or not Safe.Plain(msg, "string") or #msg > 240 or msg:sub(1, #scope) ~= scope then return end
    if kind == "CHANNEL" and Safe.Number(localID) ~= r.target
        and (Safe.Plain(name, "string") or ""):lower() ~= channel:lower() then return end
    local now = GetTime()
    if kind == "CHANNEL" then received = received + 1 end
    local changed, identical = Votes.Receive(book, r, msg:sub(#scope + 1), now)
    -- One summary per group of peers in agreement is enough.
    if identical then r.queries[identical] = nextQuery(now) end
    if changed then ns.Fire("COMMUNITY_VOTES") end
end)

-- Limit chat filtering to the temporary channel we joined ourselves.
local function hide(_, _, _, _, _, _, _, _, _, _, name)
    return joined and (Safe.Plain(name, "string") or ""):lower() == channel:lower() or false
end
local filter = ChatFrame_AddMessageEventFilter or (ChatFrameUtil and ChatFrameUtil.AddMessageEventFilter)
if filter then
    for _, event in ipairs({ "CHAT_MSG_CHANNEL_NOTICE", "CHAT_MSG_CHANNEL_NOTICE_USER",
        "CHAT_MSG_CHANNEL_JOIN", "CHAT_MSG_CHANNEL_LEAVE", "CHAT_MSG_CHANNEL" }) do
        filter(event, hide)
    end
end
