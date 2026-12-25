local _, ns = ...

-- The buff watch: which of your class's group buffs (Raid/BuffData.lua)
-- the members of your raid or party miss or have running out, read out
-- of combat only and at most every THROTTLE seconds after a change (an
-- aura, the roster, the bags, the spell book, a setting), and in a group
-- every RESCAN seconds anyway (a buff runs out without an event). Solo
-- nothing is watched unless buffSolo says so (then only you, no pet); with
-- the raid frames off nothing is scanned. In
-- combat the last state stays. Members the client cannot see are left
-- out. Every value read from the client is checked with Secrets.IsSecret
-- before it is compared or used; while the client keeps auras secret
-- (C_Secrets.ShouldAurasBeSecret, or a watched spell's aura
-- ShouldSpellAuraBeSecret, or the query itself refuses or answers
-- secret) a buff is "unknown", never guessed.
--
-- The state (BuffWatch.state): entries, one per watched buff, each with
-- missing and expiring counts, unknown, and needs: who needs it, the
-- missing first, then the least time left; missingUnits: unit -> the
-- entry of the first watched buff the member misses; missingGUIDs: the
-- same by the member's GUID (where the client gives a plain one), which
-- the cells follow when units change hands. After each scan
-- RAID_BUFFS_CHANGED fires (the watch window, the smart buff key, the
-- cells).
local BuffWatch = {}
ns.RaidBuffWatch = BuffWatch

local Data, Secrets = ns.RaidBuffData, ns.Secrets

BuffWatch.THROTTLE = 0.5
BuffWatch.RESCAN = 5
BuffWatch.state = { entries = {}, missingUnits = {}, missingGUIDs = {} }
BuffWatch.scans = 0
-- False from a roster change to the next scan: the state's unit tokens
-- may name other members then, so it gives no cast (the rows and the
-- smart buff key cast nothing until the scan sets them again).
BuffWatch.armed = true
-- The filter the buffs are looked up with.
BuffWatch.FILTER = "HELPFUL"

local function general(key) return ns.RaidConfig.Get("general", key) end

-- Your class token, nil while it is unknown.
function BuffWatch.PlayerClass()
    local ok, _, token = pcall(UnitClass, "player")
    return ok and Secrets.Plain(token, "string") or nil
end

-- What is watched ------------------------------------------------------------------

-- An entry: id, single and group form (Data.Form; group nil when there
-- is none), the reagents, who it is for, and how its group form groups:
-- by raid group (GROUP) or by class (CLASS, the blessings, for the
-- classes in entry.classes).
local function entryOf(id, spells, who)
    local durations = spells.durations or {}
    local single = Data.Form(spells.single, durations.single)
    if not (single and single.id) then return nil end
    return { id = id, single = single, group = Data.Form(spells.group, durations.group), reagents = spells.reagents,
        who = who, by = "GROUP" }
end

-- Your class's buffs that the spell book knows and that are switched on,
-- in the table's order; a paladin's: one per blessing chosen for some
-- class.
function BuffWatch.Watched()
    local list, class = {}, BuffWatch.PlayerClass()
    if not class or not ns.RaidConfig.Profile() then return list end
    for _, buff in ipairs(Data.BUFFS) do
        if buff.class == class and general(buff.key) == true then
            list[#list + 1] = entryOf(buff.id, buff, buff.who)
        end
    end
    if class == "PALADIN" and general(Data.BLESSINGS_KEY) == true then
        for _, blessing in ipairs(Data.BLESSINGS) do
            local spells, classes = Data.BLESSING[blessing], {}
            local any = false
            for _, c in ipairs(Data.CLASSES) do
                if general("blessing" .. c) == blessing then classes[c], any = true, true end
                for _, role in ipairs(ns.Raid.BLESSING_ROLES[c] or {}) do
                    if general(ns.Raid.BlessingRoleKey(c, role)) == blessing then any = true end
                end
            end
            local entry = spells and any and entryOf("blessing" .. blessing, spells, "CLASSES")
            if entry then
                entry.blessing = blessing
                entry.by, entry.classes = "CLASS", classes
                list[#list + 1] = entry
            end
        end
    end
    return list
end

-- The members -------------------------------------------------------------------------

-- A plain, non-empty string, or nil.
local function token(v)
    v = Secrets.Plain(v, "string")
    if v ~= "" then return v end
    return nil
end

-- The role the group gave a unit ("TANK", "HEALER", "DAMAGER"), nil
-- when none or unknown.
local function groupRole(unit)
    local role = token(Secrets.Call(UnitGroupRolesAssigned, unit))
    if role ~= "NONE" then return role end
    return nil
end

local function isTank(unit, rosterRole)
    if rosterRole == "MAINTANK" then return true end
    if groupRole(unit) == "TANK" then return true end
    return Secrets.Call(GetPartyAssignment, "MAINTANK", unit) == true
end

-- A unit's GUID, nil when the client gives no plain one.
function BuffWatch.GUID(unit)
    return token(Secrets.Call(UnitGUID, unit))
end

-- Whether anyone is watched: in a group, or alone with buffSolo.
function BuffWatch.Active()
    return IsInGroup() or general("buffSolo") == true
end

-- The members: { unit, group (raid group; 1 in a party), class (token,
-- nil while unknown), tank, guid (nil while unknown) }; empty when not
-- Active.
function BuffWatch.Members()
    local list = {}
    if IsInRaid() then
        for i = 1, GetNumGroupMembers() do
            local unit = "raid" .. i
            local ok, _, _, subgroup, _, _, class, _, _, _, role = pcall(GetRaidRosterInfo, i)
            if ok and Secrets.Call(UnitExists, unit) == true then
                local group = Secrets.Plain(subgroup, "number")
                list[#list + 1] = { unit = unit, group = group, class = token(class),
                    tank = isTank(unit, token(role)), role = groupRole(unit), guid = BuffWatch.GUID(unit) }
            end
        end
    elseif BuffWatch.Active() then
        local units = { "player" }
        for i = 1, GetNumGroupMembers() - 1 do units[#units + 1] = "party" .. i end
        for _, unit in ipairs(units) do
            if Secrets.Call(UnitExists, unit) == true then
                local ok, _, class = pcall(UnitClass, unit)
                list[#list + 1] = { unit = unit, group = 1, class = ok and token(class) or nil,
                    tank = isTank(unit), role = groupRole(unit), guid = BuffWatch.GUID(unit) }
            end
        end
    end
    return list
end

-- A member's role for its blessing (Raid.BLESSING_ROLES), nil when it
-- cannot be told: the class's blessing then. Forms and auras are read
-- during the scan, out of combat; a secret answer is "cannot tell".
local POWER_RAGE, POWER_ENERGY = 1, 3
BuffWatch.RIGHTEOUS_FURY, BuffWatch.SHADOWFORM = 25780, 15473

local function hasAura(unit, spellID)
    local name = Secrets.Call(C_Spell.GetSpellName, spellID)
    if type(name) ~= "string" or name == "" then return false end
    local ok, aura = pcall(C_UnitAuras.GetAuraDataBySpellName, unit, name, BuffWatch.FILTER)
    return ok and not Secrets.IsSecret(aura) and aura ~= nil
end

local function roleOf(member)
    local class, marked, unit = member.class, member.role, member.unit
    if class == "DRUID" then
        local power = Secrets.Call(UnitPowerType, unit)
        if member.tank or power == POWER_RAGE then return "TANK" end
        if marked == "HEALER" then return "HEALER" end
        if marked == "DAMAGER" then return power == POWER_ENERGY and "CAT" or "DPS" end
    elseif class == "PALADIN" then
        if member.tank or hasAura(unit, BuffWatch.RIGHTEOUS_FURY) then return "TANK" end
        if marked == "HEALER" or marked == "DAMAGER" then return marked == "HEALER" and "HEALER" or "DPS" end
    elseif class == "WARRIOR" then
        if member.tank then return "TANK" end
        if marked == "DAMAGER" then return "DPS" end
    elseif class == "PRIEST" then
        if hasAura(unit, BuffWatch.SHADOWFORM) then return "DPS" end
        if marked == "HEALER" or marked == "DAMAGER" then return marked == "HEALER" and "HEALER" or "DPS" end
    elseif class == "SHAMAN" then
        if marked == "HEALER" or marked == "DAMAGER" then return marked == "HEALER" and "HEALER" or "DPS" end
    end
    return nil
end
BuffWatch.RoleOf = roleOf

-- The blessing a member gets: its role's row unless "CLASS", else the
-- class's; nil for an unknown class. Asked once per member and scan.
function BuffWatch.BlessingOf(member)
    if member.blessing == nil then
        local class, choice = member.class, false
        if class then
            choice = general("blessing" .. class) or false
            local role = ns.Raid.BLESSING_ROLES[class] and roleOf(member)
            local own = role and general(ns.Raid.BlessingRoleKey(class, role))
            if own and own ~= "CLASS" then choice = own end
        end
        member.blessing = choice
    end
    return member.blessing or nil
end

-- Whether a role of the class gets another blessing than the class: no
-- greater blessing for it then, it would bless every member the same.
function BuffWatch.SplitClass(class)
    local base = general("blessing" .. class)
    for _, role in ipairs(ns.Raid.BLESSING_ROLES[class] or {}) do
        local own = general(ns.Raid.BlessingRoleKey(class, role))
        if own ~= "CLASS" and own ~= base then return true end
    end
    return false
end

-- Whether a buff is for the member.
local function applies(entry, member)
    if entry.blessing then return BuffWatch.BlessingOf(member) == entry.blessing end
    if entry.who == "MANA" then return member.class == nil or not Data.NO_MANA[member.class] end
    if entry.who == "TANK" then return member.tank end
    if entry.who == "CLASSES" then return member.class ~= nil and entry.classes[member.class] == true end
    return true
end

-- Dead (or a ghost), offline, or out of the client's sight (too far to
-- see: their auras are not known): no buff for them now. Unknown: there.
local function absent(unit)
    return Secrets.Call(UnitIsDeadOrGhost, unit) == true or Secrets.Call(UnitIsConnected, unit) == false
        or Secrets.Call(UnitIsVisible, unit) == false
end

-- Reading -------------------------------------------------------------------------------

local function aurasSecret()
    local secrets = C_Secrets
    if not (secrets and secrets.ShouldAurasBeSecret) then return false end
    return Secrets.Call(secrets.ShouldAurasBeSecret) ~= false
end

-- Whether the client hides a form's auras (its first rank stands for all).
local function formSecret(spells)
    local secrets = C_Secrets
    if not (secrets and secrets.ShouldSpellAuraBeSecret) or #spells == 0 then return false end
    return Secrets.Call(secrets.ShouldSpellAuraBeSecret, spells[1]) ~= false
end

local function spellsOf(entry)
    if entry.classes then return Data.BLESSING[entry.id:match("^blessing(%u+)$")] end
    for _, buff in ipairs(Data.BUFFS) do
        if buff.id == entry.id then return buff end
    end
end

-- "Expiring" for one form: under the setting, at most a third of how long
-- the form lasts (a fresh 5-minute blessing is not running out).
local function capped(threshold, duration)
    if type(duration) == "number" and duration > 0 then return math.min(threshold, duration / 3) end
    return threshold
end

-- One form on a unit: present, the seconds left (math.huge without an
-- end, nil when unknown) and under how many it is expiring (the aura's
-- own duration when the client gives it, else the shipped one); an error
-- when the client refuses or hands the aura back secret (the buff is then
-- unknown, never guessed).
local function readForm(unit, form, threshold)
    if not form then return false end
    local ok, aura = pcall(C_UnitAuras.GetAuraDataBySpellName, unit, form.name, BuffWatch.FILTER)
    if not ok or Secrets.IsSecret(aura) then error("refused", 0) end
    if aura == nil then return false end
    if type(aura) ~= "table" then return true, nil end
    local expires = aura.expirationTime
    if Secrets.IsSecret(expires) or type(expires) ~= "number" then return true, nil end
    if expires == 0 then return true, math.huge, threshold end
    local duration = aura.duration
    if Secrets.IsSecret(duration) or type(duration) ~= "number" or duration <= 0 then duration = form.duration end
    return true, expires - GetTime(), capped(threshold, duration)
end

-- Of two forms on a member, the one lasting longer: its time left and
-- limit (unknown wins: it is there).
local function longer(leftA, limitA, leftB, limitB)
    if leftA == nil or leftB == nil then return nil end
    if leftB > leftA then return leftB, limitB end
    return leftA, limitA
end

-- A watched buff on every member it is for.
local function scanEntry(entry, members, secret, threshold, state)
    local st = { entry = entry, missing = 0, expiring = 0, needs = {}, unknown = secret }
    if not secret then
        local spells = spellsOf(entry)
        st.unknown = formSecret(spells.single) or formSecret(spells.group)
    end
    if st.unknown then return st end
    local ok = pcall(function()
        for order, member in ipairs(members) do
            if applies(entry, member) and not absent(member.unit) then
                local hasSingle, leftSingle, limitSingle = readForm(member.unit, entry.single, threshold)
                local hasGroup, leftGroup, limitGroup = readForm(member.unit, entry.group, threshold)
                local left, limit
                if hasSingle and hasGroup then left, limit = longer(leftSingle, limitSingle, leftGroup, limitGroup)
                elseif hasSingle then left, limit = leftSingle, limitSingle
                elseif hasGroup then left, limit = leftGroup, limitGroup end
                if not (hasSingle or hasGroup) then
                    st.missing = st.missing + 1
                    st.needs[#st.needs + 1] = { unit = member.unit, member = member, left = -1, order = order }
                elseif left ~= nil and left < limit then
                    st.expiring = st.expiring + 1
                    st.needs[#st.needs + 1] = { unit = member.unit, member = member, left = left, order = order }
                end
            end
        end
    end)
    if not ok then
        return { entry = entry, missing = 0, expiring = 0, needs = {}, unknown = true }
    end
    table.sort(st.needs, function(a, b)
        if a.left ~= b.left then return a.left < b.left end
        return a.order < b.order
    end)
    for _, need in ipairs(st.needs) do
        if need.left < 0 then
            local guid = need.member.guid
            if not state.missingUnits[need.unit] then state.missingUnits[need.unit] = entry end
            if guid and not state.missingGUIDs[guid] then state.missingGUIDs[guid] = entry end
        end
    end
    return st
end

-- Out of combat: the state anew; in combat nothing (the last one stays).
function BuffWatch.Scan()
    if InCombatLockdown() then return end
    local watched = BuffWatch.Active() and BuffWatch.Watched() or {}
    local wasEmpty = #BuffWatch.state.entries == 0
    BuffWatch.armed = true
    BuffWatch.scans = BuffWatch.scans + 1
    BuffWatch.dirty, BuffWatch.since = false, 0
    -- Nothing to watch (alone, or a class without buffs): no roster read,
    -- and no event while it stays that way (it would redraw the window
    -- and every cell twice a second).
    if #watched == 0 then
        if wasEmpty then return end
        BuffWatch.state = { entries = {}, missingUnits = {}, missingGUIDs = {} }
        ns.Fire("RAID_BUFFS_CHANGED")
        return
    end
    local members, secret = BuffWatch.Members(), aurasSecret()
    local threshold = (general("buffExpiring") or 3) * 60
    local state = { entries = {}, missingUnits = {}, missingGUIDs = {} }
    for _, entry in ipairs(watched) do
        state.entries[#state.entries + 1] = scanEntry(entry, members, secret, threshold, state)
    end
    BuffWatch.state = state
    ns.Fire("RAID_BUFFS_CHANGED")
end

-- The next cast ------------------------------------------------------------------------

-- Members whose cast the client refused because a stronger buff is on them
-- (a form of the same buff or another that the scan cannot tell apart):
-- "entry id:member" -> when to try again. The state keeps counting them;
-- only the casts pass them by, or the same refused cast would come forever.
BuffWatch.BOUNCE_WAIT = 120
local bounced = {}

local function bounceKey(entry, guid, unit)
    return entry.id .. ":" .. (guid or unit)
end

function BuffWatch.Bounced(cast)
    bounced[bounceKey(cast.entry, BuffWatch.GUID(cast.unit), cast.unit)] = GetTime() + BuffWatch.BOUNCE_WAIT
    BuffWatch.Mark()
end

local function castable(entry, needs)
    local list = {}
    for _, need in ipairs(needs) do
        local key = bounceKey(entry, need.member.guid, need.unit)
        if not bounced[key] or GetTime() >= bounced[key] then list[#list + 1] = need end
    end
    return list
end

-- Whether a spell reaches the unit: only a plain "no" says it does not
-- (unknown: in range, the cast fails visibly at worst).
local function inRange(spell, unit)
    return Secrets.Call(C_Spell.IsSpellInRange, spell, unit) ~= false
end

-- Whether the group form can be cast: a known rank and its reagent in
-- the bags.
local function groupReady(entry)
    local form = entry.group
    if not (form and form.id) then return false end
    local reagent = entry.reagents and entry.reagents[form.id]
    if not reagent then return true end
    local count = Secrets.Call(C_Item.GetItemCount, reagent)
    return type(count) == "number" and count > 0
end

-- In WoW Forever a group form reaches the whole raid, not only the
-- target's raid group; a greater blessing every member of the class.
BuffWatch.EVERYONE = "ALL"
local function groupKey(entry, member)
    if entry.by == "CLASS" then
        if member.class and BuffWatch.SplitClass(member.class) then return nil end
        return member.class
    end
    return BuffWatch.EVERYONE
end

-- Who the group form is for (everyone, or for a blessing the class with
-- the most members needing it), when at least buffGroupMin need it; nil
-- when not that many.
local function crowdedGroup(entry, needs)
    local counts, best = {}, nil
    for _, need in ipairs(needs) do
        local key = groupKey(entry, need.member)
        if key ~= nil then
            counts[key] = (counts[key] or 0) + 1
            if best == nil or counts[key] > counts[best] then best = key end
        end
    end
    if best ~= nil and counts[best] >= (general("buffGroupMin") or 3) then return best end
    return nil
end

-- The best cast of one watched buff's state, or nil (also for a test
-- mode preview, which has no needs): { entry, spell (a rank's ID), name,
-- unit, groupForm, group (BuffWatch.EVERYONE, or the class a greater
-- blessing is for) }.
function BuffWatch.Best(st)
    if not BuffWatch.armed or not st or st.unknown or not st.needs or #st.needs == 0 then return nil end
    local entry = st.entry
    local needs = castable(entry, st.needs)
    if groupReady(entry) then
        local key = crowdedGroup(entry, needs)
        if key ~= nil then
            for _, need in ipairs(needs) do
                if groupKey(entry, need.member) == key and inRange(entry.group.id, need.unit) then
                    return { entry = entry, spell = entry.group.id, name = entry.group.name, unit = need.unit,
                        groupForm = true, group = key }
                end
            end
        end
    end
    for _, need in ipairs(needs) do
        if inRange(entry.single.id, need.unit) then
            return { entry = entry, spell = entry.single.id, name = entry.single.name, unit = need.unit,
                groupForm = false }
        end
    end
    return nil
end

-- The next cast of all watched buffs, in their order, or nil.
function BuffWatch.Next()
    for _, st in ipairs(BuffWatch.state.entries) do
        local cast = BuffWatch.Best(st)
        if cast then return cast end
    end
    return nil
end

-- Throttle ----------------------------------------------------------------------------

BuffWatch.dirty, BuffWatch.since = true, 0

-- Something changed: a scan on the next update after the throttle.
function BuffWatch.Mark() BuffWatch.dirty = true end

local driver = CreateFrame("Frame")
driver:SetScript("OnUpdate", function(_, elapsed)
    BuffWatch.since = BuffWatch.since + elapsed
    if InCombatLockdown() or not ns.RaidPanel.Enabled() then return end
    local rescan = BuffWatch.since >= BuffWatch.RESCAN and BuffWatch.Active()
    if (BuffWatch.dirty and BuffWatch.since >= BuffWatch.THROTTLE) or rescan then
        BuffWatch.Scan()
    end
end)

-- The group's units: you, your party, the raid.
local function groupUnit(unit)
    return type(unit) == "string" and (unit == "player" or unit:match("^party%d$") ~= nil
        or unit:match("^raid%d+$") ~= nil)
end

ns.On("UNIT_AURA", function(_, unit)
    if groupUnit(unit) then BuffWatch.Mark() end
end)
-- Before the smart buff key's and the window's handlers (TOC order): they
-- empty their buttons out of combat on it.
ns.On("GROUP_ROSTER_UPDATE", function()
    BuffWatch.armed = false
    BuffWatch.Mark()
end)
ns.On("BAG_UPDATE_DELAYED", BuffWatch.Mark)
-- A druid's form, the group's roles: a role's blessing may change.
ns.On("UNIT_DISPLAYPOWER", function(_, unit)
    if groupUnit(unit) then BuffWatch.Mark() end
end)
ns.On("PLAYER_ROLES_ASSIGNED", BuffWatch.Mark)
ns.On("SPELLS_CHANGED", BuffWatch.Mark)
ns.On("PLAYER_REGEN_ENABLED", BuffWatch.Mark)

-- The buff watch's settings: no panel of the raid frames follows them.
BuffWatch.KEYS = { buffExpiring = true, buffGroupMin = true, buffKey = true, buffSolo = true, buffWatchShow = true,
    buffWatchOnlyMissing = true, buffWatchFont = true, buffWatchFontSize = true, buffWatchWidth = true,
    buffWatchX = true, buffWatchY = true, buffCellIcon = true, buffCellIconPoint = true, [Data.BLESSINGS_KEY] = true }
for _, buff in ipairs(Data.BUFFS) do BuffWatch.KEYS[buff.key] = true end
for _, key in ipairs(ns.Raid.BLESSING_KEYS) do BuffWatch.KEYS[key] = true end
for key in pairs(BuffWatch.KEYS) do ns.RaidPanel.UNRELATED_KEYS[key] = true end

ns.Listen("RAID_CONFIG_CHANGED", function(scope, key)
    if scope == nil or key == nil or key == "enabled" or BuffWatch.KEYS[key] then BuffWatch.Mark() end
end)
