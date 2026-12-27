-- Several independent Lua environments sharing a simulated addon channel.
-- Use the shipped transport, including its registration, pacing and filters.
local now, clients, packets = 0, {}, {}
local entry = { discussion = 18 }
local function client(realm, faction, db, name, guid, cards)
    local c = { events = {}, faction = faction, realm = realm, guid = guid, saved = db or {}, calls = 0, data = 0 }
    local ns = { Community = { Filter = function(raid) return raid and {} or cards or {entry} end } }
    function ns.On(event, fn) c.events[event] = fn end
    ns.Listen = ns.On
    function ns.Fire(event, ...)
        if c.events[event] then c.events[event](...) end
    end
    function c:receive(msg, kind, id)
        self.events.CHAT_MSG_ADDON("CHAT_MSG_ADDON", self.prefix, msg, kind or "CHANNEL", "Peer", "", 0, id or 4)
    end
    local env = setmetatable({
        ForeverUnitFramesDB = c.saved,
        GetRealmID = function() return c.realm end,
        GetNativeRealmID = function() return 0 end,
        UnitGUID = function() return c.guid end,
        GetNormalizedRealmName = function() return name end,
        GetRealmName = function() return name end,
        UnitFactionGroup = function() return c.faction end,
        GetTime = function() return now end,
        InCombatLockdown = function() return c.combat end,
        IsInGuild = function() return c.guild end,
        IsInRaid = function() return false end,
        IsInGroup = function() return false end,
        GetChannelList = function() if c.full then return unpack({}, 1, 57) end end,
        JoinTemporaryChannel = function(name) c.joined = name end,
        GetChannelName = function(name) return c.joined == name and 4 or 0 end,
        LeaveChannelByName = function(name)
            assert(c.joined == name)
            c.joined = nil
        end,
        C_Timer = { NewTicker = function(sec, fn)
            if sec == 2 then
                assert(not c.lookup)
                c.lookup = fn
                return { Cancel = function() c.lookup = nil end }
            end
            assert(sec == 1 and not c.tick)
            c.tick = fn
            return { Cancel = function() c.tick = nil end }
        end },
        C_ChatInfo = {
            InChatMessagingLockdown = function() return c.locked end,
            RegisterAddonMessagePrefix = function(prefix) c.prefix = prefix; return 0 end,
            SendAddonMessage = function(prefix, text, kind, id)
                assert(not c.locked and not c.combat and prefix == c.prefix)
                assert(#text <= 240 and c.last ~= now)
                assert((kind == "CHANNEL" and id == 4 and c.joined) or (kind == "GUILD" and c.guild))
                c.calls, c.last = c.calls + 1, now
                if c.throttle then return 3 end
                if text:find(";D", 1, true) then c.data = c.data + 1 end
                packets[#packets + 1] = { text = text, sender = c, kind = kind }
                return 0
            end,
        },
    }, { __index = _G })
    for _, path in ipairs({ "Core/Secrets.lua", "Community/Votes.lua", "Community/VoteSync.lua" }) do
        setfenv(assert(loadfile(ADDONDIR .. "/" .. path)), env)("ForeverUnitFrames", ns)
    end
    c.votes, c.sync = ns.Community.Votes, ns.Community.VoteSync
    c.events.PLAYER_LOGIN()
    c.events.PLAYER_ENTERING_WORLD()
    clients[#clients + 1] = c
    return c
end

local function advance(seconds)
    for i = 1, seconds do
        now = now + 1
        for _, c in ipairs(clients) do
            if c.lookup and now % 2 == 0 then c.lookup() end
            if c.tick then c.tick() end
        end
        for _, p in ipairs(packets) do
            for _, c in ipairs(clients) do
                if c.tick and ((p.kind == "CHANNEL" and c.joined == p.sender.joined)
                    or (p.kind == "GUILD" and c.guild == p.sender.guild)) then
                    c:receive(p.text, p.kind)
                end
            end
        end
        packets = {}
    end
end

local a, b = client(7, "Alliance"), client(7, "Alliance")
a.votes.Toggle(entry)
advance(6)
H.check("faction channel", a.joined, "FUFHeartsA7")
H.check("early vote delivered", b.votes.Read(entry), 1)
local foreign = "Du18.1234567812345678:1"
for _, msg in ipairs({"8A;" .. foreign, "7H;" .. foreign, H.M.Secret("secret")}) do b:receive(msg) end
b:receive("7A;" .. foreign, "WHISPER")
b:receive("7A;" .. foreign, "CHANNEL", 5)
H.check("ignore wrong routes, scopes and secrets", b.votes.Read(entry), 1)
a.combat = true
a.votes.Toggle(entry)
advance(10)
H.check("delay in combat", b.votes.Read(entry), 1)
a.combat, a.locked = false, true
advance(2)
H.check("chat lockdown", b.votes.Read(entry), 1)
a.locked, a.throttle = false, true
advance(1)
local attempts = a.calls
a.throttle = false
advance(12)
H.check("back off on throttle", a.calls, attempts)
advance(6)
H.check("retry removal", b.votes.Read(entry), 0)
a.votes.Toggle(entry)
advance(2)
a.events.PLAYER_LOGOUT()
local c = client(7, "Alliance")
advance(25)
H.check("late joiner receives offline vote via b", c.votes.Read(entry), 1)
c.sync.Toggle()
H.check("leaves only its own channel", c.joined, nil)
H.check("no timer while disabled", c.tick, nil)
c.votes.Toggle(entry)
advance(10)
H.check("no local changes shared while disabled", b.votes.Read(entry), 1)
c.sync.Toggle()
advance(10)
H.check("rejoining repairs changes", b.votes.Read(entry), 2)
local d = client(7, "Alliance")
d.full, d.guild, b.guild = true, "Guild", "Guild"
local e = client(7, "Horde")
e.guild = "Guild"
advance(40)
H.check("no join when channel slots full", d.joined, nil)
H.check("guild fallback", d.votes.Read(entry), 2)
H.check("faction separation through guild", e.votes.Read(entry), 0)
H.check("different faction channel", e.joined, "FUFHeartsH7")
local reloaded = client(7, "Alliance", a.saved)
H.checkTrue("identity survives reload", select(2, reloaded.votes.Read(entry)))
advance(30)
H.check("no duplicated vote after reload", b.votes.Read(entry), 2)
H.check("reloading also repairs missing votes", reloaded.votes.Read(entry), 2)

local named = client(0, "Alliance", {}, "Test Realm")
local numbered = client(12, "Alliance", {}, "TestRealm")
local other = client(0, "Alliance", {}, "Another Realm")
named.votes.Toggle(entry)
advance(12)
H.check("same channel with or without realm ID", named.joined, numbered.joined)
H.check("name-only player can vote", numbered.votes.Read(entry), 1)
H.check("separate name-only realms", other.votes.Read(entry), 0)

-- Forever can leave both names blank and return zero for both numeric
-- APIs. Characters of the same world can have different internal IDs.
local eu = client(0, "Alliance", {}, "", "Player-6941-0000ABCD")
local peer = client(0, "Alliance", {}, "", "Player-6947-0000FFFF")
local pvp = client(0, "Alliance", {}, "", "Player-6942-0000ABCD")
local horde = client(0, "Horde", {}, "", "Player-6941-0000FFFF")
local hidden = client(0, "Alliance", {}, "", H.M.Secret("Player-6941-0000FFFF"))
eu.votes.Toggle(entry)
advance(15)
H.check("realm from server number", eu.joined, "FUFHeartsAEUPvE")
H.check("same world reaches peers", peer.votes.Read(entry), 1)
H.check("separate rulesets", pvp.votes.Read(entry), 0)
H.check("separate factions", horde.votes.Read(entry), 0)
H.check("no unsafe access to GUID", hidden.joined, nil)
H.checkTrue("world saved", eu.saved.communityVotes and eu.saved.communityVotes.EUPvEA)

-- A late server lookup can select an existing book. Preserve the explicit
-- choice (including a withdrawal) under its own identity, not the temporary ID.
clients = {}
local function bookWith(rows)
    return { communityVotes = { EUPvEA = { id = "1111111111111111", rows = rows } } }
end
local ownKey = "u18.1111111111111111"
for _, rev in ipairs({ 1, 2 }) do
    local saved = bookWith({ [ownKey] = rev })
    local user = client(0, "Alliance", saved, "Test")
    user.votes.Toggle(entry)
    if rev == 1 then user.votes.Toggle(entry) end
    user.guid = "Player-6941-00001234"
    user.events.PLAYER_ENTERING_WORLD()
    H.check("late server preserves explicit choice", saved.communityVotes.EUPvEA.rows[ownKey], rev + 1)
    H.check("no duplicate from temporary ID", user.votes.Read(entry), (rev + 1) % 2)
    user.faction = "Horde"
    user.events.PLAYER_ENTERING_WORLD()
    H.check("do not carry a choice across factions", user.votes.Read(entry), 0)
end

-- Both players voted/synced by name before their server IDs arrived.
-- The second player must not carry a temporary peer ID across the move.
clients = {}
local voter = client(0, "Alliance", bookWith({ [ownKey] = 2 }), "Test")
local otherUser = client(0, "Alliance", {}, "Test")
voter.votes.Toggle(entry)
advance(10)
H.check("provisional vote arrived", otherUser.votes.Read(entry), 1)
voter.guid, otherUser.guid = "Player-6941-00001234", "Player-6947-00001235"
advance(20)
H.check("no further event required", voter.joined, "FUFHeartsAEUPvE")
H.check("new identity continues saved revision", voter.saved.communityVotes.EUPvEA.rows[ownKey], 3)
H.check("no duplicate after both migrate", otherUser.votes.Read(entry), 1)
voter.votes.Toggle(entry)
advance(20)
H.check("withdrawal clears the only vote", otherUser.votes.Read(entry), 0)

-- Turning off sharing should leave local realm lookup running.
clients = {}
local offline = client(0, "Alliance", bookWith({ [ownKey] = 2 }), "Test")
offline.votes.Toggle(entry)
offline.sync.Toggle()
offline.guid = "Player-6941-00001234"
advance(10)
H.check("lookup continues when sync off", offline.saved.communityVotes.EUPvEA.rows[ownKey], 3)
H.check("lookup stopped once confirmed", offline.lookup, nil)
H.check("no transmission while looking up", offline.calls, 0)
offline.events.PLAYER_LOGOUT()
local again = client(0, "Alliance", offline.saved, "Test", offline.guid)
H.checkTrue("offline vote survives reload", select(2, again.votes.Read(entry)))

-- A missing card may return after a change of addon version.
clients = {}
local user, observer = client(7, "Alliance"), client(7, "Alliance")
user.votes.Toggle(entry)
advance(10)
user.votes.Toggle(entry)
advance(10)
user.events.PLAYER_LOGOUT()
local older = client(7, "Alliance", user.saved, nil, nil, {})
advance(10)
older.events.PLAYER_LOGOUT()
local back = client(7, "Alliance", user.saved)
back.votes.Toggle(entry)
advance(10)
H.check("returning card continues at revision three", observer.votes.Read(entry), 1)

local function history(card, n)
    local rows = {}
    for i = 1, n do rows[("%s.%x%015x"):format(card, i % 16, i)] = 1 end
    return { communityVotes = { ["7A"] = { rows = rows } } }
end
clients = {}
local newer = client(7, "Alliance", history("u19", 1600), nil, nil, {entry, {discussion=19}})
local older = client(7, "Alliance")
advance(1800)
H.check("no replay for unknown cards", newer.data + older.data, 0)
older.votes.Toggle(entry)
advance(10)
H.check("shared card still works", newer.votes.Read(entry), 1)

-- Requests from new clients must not keep resetting the first buckets.
clients = {}
local source = client(7, "Alliance", history("u18", 3200))
local receiver = client(7, "Alliance")
for minute = 1, 30 do
    local visitor = client(7, "Alliance")
    advance(60)
    visitor.events.PLAYER_LOGOUT()
end
H.check("all buckets delivered despite churn", receiver.votes.Read(entry), 3200)
