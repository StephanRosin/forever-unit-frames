local _, ns = ...

-- One register per card and local installation within this realm/faction.
-- Odd revisions are hearts, even revisions are withdrawals. Keep both so
-- an old copy from a returning player cannot bring back a removed vote.
local Votes = {}
ns.Community.Votes = Votes
local MAX_ROWS, MAX_REV = 20000, 999999999
local PARTS, MAX_DATA = 16, 220
local active
-- Retain explicit choices across a provisional realm name -> server lookup.
-- A full book belongs to one scope and must never be merged wholesale.
local choices = {}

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
    if not card or (id == book.id and not own) then return end
    if type(rev) ~= "number" or rev < 1 or rev > MAX_REV or rev % 1 ~= 0 then return end
    local parts = book.known[card]
    if not parts then
        -- Keep our last revision through a temporary catalogue downgrade.
        -- Inactive rows do not participate in summaries or remote updates.
        if own and id == book.id then book.rows[key] = rev end
        return
    end
    local old = book.rows[key] or 0
    if rev <= old or (old == 0 and book.size >= MAX_ROWS and id ~= book.id) then return end
    local p = tonumber(id:sub(1, 1), 16) + 1
    local part = parts[p]
    if old == 0 then
        book.size = book.size + 1
        local keys = part.keys
        keys[#keys + 1] = key
    end
    local before = old > 0 and checksum(key, old) or 0
    part.sum = (part.sum - before + checksum(key, rev)) % 4294967296
    book.count[card] = (book.count[card] or 0) + rev % 2 - old % 2
    book.rows[key] = rev
    return true
end

function Votes.Open(saved, scope, migrating)
    local db = saved[scope]
    if type(db) ~= "table" then db = {} end
    if type(db.id) ~= "string" or #db.id ~= 16 or not db.id:match("^[0-9a-f]+$") then db.id = identity() end
    local book = { id = db.id, rows = {}, size = 0, count = {}, known = {} }
    for _, raid in ipairs({ false, true }) do
        for _, entry in ipairs(ns.Community.Filter(raid)) do
            local parts = {}
            for i = 1, PARTS do parts[i] = { sum = 0, keys = {} } end
            book.known[Votes.Key(entry)] = parts
        end
    end
    if type(db.rows) == "table" then
        for key, rev in pairs(db.rows) do
            -- A peer may use another identity in its final realm. Let
            -- peers announce their own rows there to avoid ghost votes.
            if not migrating or select(2, parse(key)) == book.id then
                apply(book, key, rev, true)
            end
        end
    end
    saved[scope] = { id = book.id, rows = book.rows }
    return book
end

function Votes.Attach(book, carryChoices)
    if active and not carryChoices then choices = {} end
    active = book
    -- Apply the requested state, not a second toggle, when login finally
    -- supplies a scope. Never transmit an unscoped vote.
    for card, wanted in pairs(choices) do
        local key = card .. "." .. book.id
        local rev = book.rows[key] or 0
        if (rev % 2 == 1) ~= wanted then apply(book, key, rev + 1, true) end
    end
    ns.Fire("COMMUNITY_VOTES", nil, true)
end

function Votes.Read(entry)
    local card = Votes.Key(entry)
    if not active then return choices[card] and 1 or 0, choices[card] == true end
    return active.count[card] or 0, (active.rows[card .. "." .. active.id] or 0) % 2 == 1
end

function Votes.Toggle(entry)
    local card = Votes.Key(entry)
    if not active then
        choices[card] = not choices[card]
        ns.Fire("COMMUNITY_VOTES", card)
        return true
    end
    local key = card .. "." .. active.id
    if apply(active, key, (active.rows[key] or 0) + 1, true) then
        choices[card] = active.rows[key] % 2 == 1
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

-- Summarise one card at a time. Clients with different catalogues can
-- compare their shared cards without continually replaying unknown votes.
function Votes.Summary(book, card)
    local parts, sums = book.known[card], {}
    for i = 1, PARTS do sums[i] = ("%08x"):format(parts[i].sum) end
    return "Q" .. card .. ":" .. table.concat(sums)
end

local function compare(book, route, msg, now)
    local card, sums = msg:match("^Q([ur]%d+):([0-9a-f]+)$")
    local parts = book.known[card]
    if not parts or #sums ~= 8 * PARTS then return end
    local identical = true
    for i, part in ipairs(parts) do
        local offset = 1 + (i - 1) * 8
        if tonumber(sums:sub(offset, offset + 7), 16) ~= part.sum then
            identical = false
            -- FIFO, one bounded snapshot per bucket. A new arrival may
            -- append finished buckets but can never jump the queue.
            if #part.keys > 0 and not route.queued[part] then
                route.queued[part] = true
                local q = route.queue
                q[#q + 1] = { part = part, index = 1, last = #part.keys, since = now }
            end
        end
    end
    if #route.queue > 0 and not route.reply then route.reply = now + 1 + math.random() * 6 end
    return false, identical and card or nil
end

function Votes.Receive(book, route, msg, now)
    if msg:sub(1, 1) == "Q" then return compare(book, route, msg, now) end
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
    local queue = route.queue
    while #queue > 0 do
        local cursor = queue[1]
        local keys, index = cursor.part.keys, cursor.index
        while index <= cursor.last do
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
        route.queued[cursor.part] = nil
        table.remove(queue, 1)
    end
    route.reply = nil
    if #msg > 1 then return msg end
end
