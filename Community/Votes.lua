local _, ns = ...

-- One register per card and local installation within this realm/faction.
-- Odd revisions are hearts, even revisions are withdrawals. Keep both so
-- an old copy from a returning player cannot bring back a removed vote.
local Votes = {}
ns.Community.Votes = Votes
local MAX_ROWS, MAX_REV = 20000, 999999999
local PARTS, MAX_DATA = 16, 220
local active
local pending = {}

function Votes.Key(entry)
    return (entry.raid and "r" or "u") .. entry.discussion
end

local function identity()
    local function part() return math.random(0, 65535) end
    return ("%04x%04x%04x%04x"):format(part(), part(), part(), part())
end

local function parse(key)
    if type(key) ~= "string" or #key > 27 then return end
    local card, id = key:match("^([ur][1-9]%d*)%.([0-9a-f]+)$")
    if id and #id == 16 then return card, id end
end

-- A compact change detector per bucket. Only individual revisions ever
-- affect counts. Neither a peer's total nor its checksum is a vote.
local function checksum(key, rev)
    local n = 5381
    for i = 1, #key do n = (n * 33 + key:byte(i)) % 4294967296 end
    -- Weight revisions by their row so simultaneous withdrawals by
    -- different voters in one bucket still yield different summaries.
    return (n * (rev % 65536 + 1) + math.floor(rev / 65536)) % 4294967296
end

local function apply(book, key, rev, own)
    local card, id = parse(key)
    if not card or not book.known[card] or (id == book.id and not own) then return end
    if type(rev) ~= "number" or rev < 1 or rev > MAX_REV or rev % 1 ~= 0 then return end
    local old = book.rows[key] or 0
    if rev <= old or (old == 0 and book.size >= MAX_ROWS and id ~= book.id) then return end
    local p = tonumber(id:sub(1, 1), 16) + 1
    if old == 0 then
        book.size = book.size + 1
        local keys = book.parts[p]
        keys[#keys + 1] = key
    end
    local before = old > 0 and checksum(key, old) or 0
    book.sums[p] = (book.sums[p] - before + checksum(key, rev)) % 4294967296
    book.count[card] = (book.count[card] or 0) + rev % 2 - old % 2
    book.rows[key] = rev
    return true
end

function Votes.Open(saved, scope)
    local db = saved[scope]
    if type(db) ~= "table" then db = {} end
    if type(db.id) ~= "string" or #db.id ~= 16 or not db.id:match("^[0-9a-f]+$") then db.id = identity() end
    local book = { id = db.id, rows = {}, size = 0, count = {}, known = {}, sums = {}, parts = {} }
    for i = 1, PARTS do book.sums[i], book.parts[i] = 0, {} end
    for _, raid in ipairs({ false, true }) do
        for _, entry in ipairs(ns.Community.Filter(raid)) do book.known[Votes.Key(entry)] = true end
    end
    if type(db.rows) == "table" then
        for key, rev in pairs(db.rows) do apply(book, key, rev, true) end
    end
    saved[scope] = { id = book.id, rows = book.rows }
    return book
end

function Votes.Attach(book)
    active = book
    -- Apply the requested state, not a second toggle, when login finally
    -- supplies a scope. Never transmit an unscoped vote.
    for card, wanted in pairs(pending) do
        local key = card .. "." .. book.id
        local rev = book.rows[key] or 0
        if (rev % 2 == 1) ~= wanted then apply(book, key, rev + 1, true) end
    end
    pending = {}
    ns.Fire("COMMUNITY_VOTES")
end

function Votes.Read(entry)
    local card = Votes.Key(entry)
    if not active then return pending[card] and 1 or 0, pending[card] == true end
    return active.count[card] or 0, (active.rows[card .. "." .. active.id] or 0) % 2 == 1
end

function Votes.Toggle(entry)
    local card = Votes.Key(entry)
    if not active then
        pending[card] = not pending[card]
        ns.Fire("COMMUNITY_VOTES", card)
        return true
    end
    local key = card .. "." .. active.id
    if apply(active, key, (active.rows[key] or 0) + 1, true) then
        ns.Fire("COMMUNITY_VOTES", key)
        return true
    end
end

function Votes.Ready() return active ~= nil end

function Votes.Sort(entries, mode)
    local order, counts, filtered = {}, {}, {}
    for i, entry in ipairs(entries) do
        local count, mine = Votes.Read(entry)
        if mode ~= "mine" or mine then filtered[#filtered + 1] = entry end
        order[entry], counts[entry] = i, count
    end
    table.sort(filtered, function(a, b)
        if mode == "popular" and counts[a] ~= counts[b] then return counts[a] > counts[b] end
        if mode == "new" then return a.discussion > b.discussion end
        return order[a] < order[b]
    end)
    return filtered
end

-- Each route has its own pending replies. Peers hearing the same reply
-- cancel their copy. A missed packet is repaired by a later summary.
function Votes.Summary(book)
    local sums = {}
    for i = 1, PARTS do sums[i] = ("%08x"):format(book.sums[i]) end
    return "Q" .. table.concat(sums)
end

function Votes.Receive(book, route, msg, now)
    if msg:sub(1, 1) == "Q" then
        if #msg ~= 1 + 8 * PARTS or not msg:match("^Q[0-9a-f]+$") then return end
        local identical = true
        for i = 1, PARTS do
            local offset = 2 + (i - 1) * 8
            if tonumber(msg:sub(offset, offset + 7), 16) ~= book.sums[i] then
                identical = false
                if #book.parts[i] > 0 and not route.cursor[i] then
                    route.cursor[i] = { index = 1, since = now }
                end
            end
        end
        if next(route.cursor) and not route.reply then route.reply = now + 1 + math.random() * 6 end
        return false, identical
    end
    if msg:sub(1, 1) ~= "D" or #msg > MAX_DATA or not msg:match("^D[ur0-9a-f.,:]+$") then return end
    local changed = false
    for record in msg:sub(2):gmatch("[^,]+") do
        local key, raw = record:match("^([ur]%d+%.[0-9a-f]+):([1-9]%d*)$")
        if raw and #raw <= 9 then
            local rev = tonumber(raw)
            if apply(book, key, rev, false) then changed = true end
            if book.rows[key] == rev then route.heard[key] = now end
        end
    end
    return changed
end

function Votes.Reply(book, route, now)
    if not route.reply or now < route.reply then return end
    local msg = "D"
    for part, cursor in pairs(route.cursor) do
        local keys, index = book.parts[part], cursor.index
        while index <= #keys do
            local key = keys[index]
            if not route.heard[key] or route.heard[key] <= cursor.since then
                local item = key .. ":" .. book.rows[key]
                if #msg + #item + 1 > MAX_DATA then
                    cursor.index = index
                    route.reply = now + 2 + math.random() * 3
                    return msg
                end
                msg = msg .. (#msg == 1 and "" or ",") .. item
            end
            index = index + 1
        end
        route.cursor[part] = nil
    end
    route.reply = nil
    if #msg > 1 then return msg end
end
