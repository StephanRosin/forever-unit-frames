-- Several independent Lua environments sharing a simulated addon channel.
-- Use the shipped transport, including its registration, pacing and filters.
local now, clients, packets = 0, {}, {}
local entry = { discussion = 18 }
local function client(realm, faction, db, name, guid)
    local c = { events = {}, faction = faction, realm = realm, saved = db or {}, calls = 0 }
    local ns = { Community = { Filter = function(raid) return raid and {} or {entry} end } }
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
        UnitGUID = function() return guid end,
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
        for _, c in ipairs(clients) do if c.tick then c.tick() end end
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
