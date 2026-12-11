local _, ns = ...

-- hotPrediction: on a raid cell's or a party frame's health bar, right after the incoming
-- heals, a segment for the healing that the player's own heal-over-time
-- spells will still do. The client's prediction counts cast heals only,
-- and a member's auras cannot be read in combat; so each own HoT cast is
-- noted here when it lands:
-- * on whom: the target name UNIT_SPELLCAST_SENT gives, when readable,
--   looked up in the roster read out of combat; when it is secret or
--   empty, the raid cell the mouse is over at that moment (a click on it,
--   or a key over it). UNIT_SPELLCAST_SUCCEEDED starts the HoT.
-- * how much per tick: out of combat the player's own aura can be read.
--   Its tooltip holds a line with exactly two numbers, one of them the
--   tick's seconds (no words read: any language), the other the heal with
--   +healing included; the aura's points are the fallback. Learned per rank, kept per character
--   (ForeverUnitFramesDB.raidHotAmounts), again with every cast out of
--   combat; new gear forgets it (+healing may differ). A rank never seen
--   out of combat shows nothing: no guessing.
-- * how long: from the cast, ticking every PERIOD seconds of the spell.
--   shortcut: a HoT dispelled or overwritten by another healer's in combat
--   is not seen (its aura is secret); it stays until its time is up or the
--   unit dies. A roster change moves the HoTs to their target's new unit by
--   name (out of combat; in combat once it ends).
-- The segment is a status bar on the same scale as the incoming heals (0 ..
-- maximum health, which may be secret): only our own number is set as its
-- value; the clip frame of the heals cuts it at full health.
local Hots = { name = "RaidHots", unitEvents = { "UNIT_MAXHEALTH", "UNIT_HEALTH" } }
ns.RaidHots = Hots

local Cell, Secrets, Config = ns.RaidCell, ns.Secrets, ns.Config

-- The frames that have it: raid cells (not pets) and the party. A party
-- frame shown in a raid (partyN) misses HoTs recorded under raidN.
-- shortcut: party frames hide in a raid by default; look a frame's
-- record up by name if someone keeps them on and asks.
local function takes(frame)
    return frame.key == Cell.KEY or frame.key == ns.Party.KEY
end

local function opt(frame, key) return Config.Get(frame.key, key) end

-- Unit test mode (party): this share of maximum health.
Hots.SAMPLE = 0.12

-- The HoTs by the spell ID of their first rank (any rank's name is the
-- same) and the seconds between two ticks.
Hots.PERIODS = { [139] = 3, [774] = 3, [8936] = 3, [33763] = 1 }
-- The aura is read this long after the cast succeeded.
Hots.LEARN_DELAY = 0.3
-- How often the segments shrink while HoTs run.
Hots.TICK = 0.25
-- Above the incoming heals (+1, +2 in the clip).
Hots.LEVELS = 3

local active = {}   -- unit -> { [spellID] = { start, expires, tick, period } }
local casts = {}    -- castGUID -> unit, the last cast sent only
local hotTarget = {}    -- unit -> the name it had when the HoT started
local rosterUnit, rosterName = {}, {}  -- name -> unit, unit -> name (read out of combat)
local loadedAt = 0 -- when the world last finished loading
local ticker

-- The periods by the client's spell name (the player's language), read
-- when first asked.
local periodByName
local function periodOf(spellID)
    if not periodByName then
        periodByName = {}
        for id, period in pairs(Hots.PERIODS) do
            local name = Secrets.Plain(Secrets.Call(C_Spell.GetSpellName, id), "string")
            if name then periodByName[name] = period end
        end
    end
    local name = Secrets.Plain(Secrets.Call(C_Spell.GetSpellName, spellID), "string")
    return name and periodByName[name], name
end

-- What was learned, per character and rank: { tick, duration }.
local function learnedTable()
    local db = ForeverUnitFramesDB
    if type(db) ~= "table" or not ns.RaidProfiles.CharKey() then return {} end
    db.raidHotAmounts = type(db.raidHotAmounts) == "table" and db.raidHotAmounts or {}
    local key = ns.RaidProfiles.CharKey()
    db.raidHotAmounts[key] = type(db.raidHotAmounts[key]) == "table" and db.raidHotAmounts[key] or {}
    return db.raidHotAmounts[key]
end

-- The healing still to come on a unit (a plain number).
function Hots.Remaining(unit, now)
    local total = 0
    for _, hot in pairs(active[unit] or {}) do
        if now < hot.expires then
            local ticks = math.floor((hot.expires - now) / hot.period + 0.999)
            total = total + ticks * hot.tick
        end
    end
    return total
end

-- Building and drawing ----------------------------------------------------------------

function Hots.Build(frame)
    if not takes(frame) or not frame.healClip then return end
    local bar = CreateFrame("StatusBar", nil, frame.healClip)
    bar:SetMinMaxValues(0, 1)
    bar:SetValue(0)
    frame.raidHots = bar
    -- Rounded with the frame, as the heal bars (Elements/HealPrediction.lua).
    ns.Corners.Add(frame, function()
        if frame.healBeyond then return nil end
        return bar:GetStatusBarTexture()
    end)
end

function Hots.Style(frame)
    local bar = frame.raidHots
    if not bar then return end
    local Layout = ns.Layout
    local fill, from = Layout.FillOf(frame.key), frame.healAll:GetStatusBarTexture()
    bar:SetFrameLevel(frame.healClip:GetFrameLevel() + Hots.LEVELS)
    bar:SetStatusBarTexture(ns.Media.StatusBar(opt(frame, "barTexture")))
    local c = opt(frame, "hotColor")
    bar:SetStatusBarColor(c[1], c[2], c[3], c[4])
    bar:SetOrientation(fill.orientation)
    bar:SetReverseFill(fill.reverse)
    bar:ClearAllPoints()
    -- From where the incoming heals end, as they hang from the health fill.
    for _, side in ipairs(fill.sides) do
        bar:SetPoint(Layout.Corner(fill, fill.start, side), from, Layout.Corner(fill, fill.finish, side), 0, 0)
    end
    local length = frame.healthLength or frame.healthWidth or frame.health:GetWidth()
    if fill.vertical then bar:SetHeight(length) else bar:SetWidth(length) end
    Hots.Update(frame)
end

local function show(frame, amount, maximum)
    local bar = frame.raidHots
    bar:SetShown(amount > 0)
    if amount <= 0 then return end
    bar:SetMinMaxValues(0, maximum)
    bar:SetValue(amount)
end

function Hots.Update(frame)
    local bar = frame.raidHots
    if not bar then return end
    if not (opt(frame, "hotPrediction") == true and opt(frame, "healPrediction") == true) then return bar:Hide() end
    -- Test mode: the pretend member's share of maximum health (raid), the
    -- sample share (party).
    if frame.sample then return show(frame, frame.sample.hot or 0, 1) end
    if frame.hotsPreview then return show(frame, Hots.SAMPLE, 1) end
    local unit = frame.unit
    if not unit then return bar:Hide() end
    show(frame, Hots.Remaining(unit, GetTime()), UnitHealthMax(unit))
end

function Hots.Preview(frame, on)
    if not frame.raidHots then return end
    frame.hotsPreview = on or nil
    Hots.Update(frame)
end

-- Every frame showing unit (or every one, unit nil) draws again.
local function redraw(unit)
    ns.Units.ForEachFrame(function(frame)
        if frame.raidHots and (unit == nil or frame.unit == unit) then Hots.Update(frame) end
    end)
end

-- Running HoTs shrink on a ticker that stops once none is left. One pass
-- over the frames per tick, not one per unit with a HoT.
local due = {}
local function tick()
    local now, any = GetTime(), false
    for unit in pairs(due) do due[unit] = nil end
    for unit, list in pairs(active) do
        for id, hot in pairs(list) do
            if now >= hot.expires then list[id] = nil else any = true end
        end
        if next(list) == nil then active[unit] = nil end
        due[unit] = true
    end
    ns.Units.ForEachFrame(function(frame)
        if frame.raidHots and frame.unit and due[frame.unit] then Hots.Update(frame) end
    end)
    if not any and ticker then
        ticker:Cancel()
        ticker = nil
    end
end

local function startTicker()
    if not ticker then ticker = C_Timer.NewTicker(Hots.TICK, tick) end
end

-- Recording --------------------------------------------------------------------------

local function begin(unit, spellID, start, known, period)
    active[unit] = active[unit] or {}
    hotTarget[unit] = rosterName[unit]
    active[unit][spellID] = { start = start, expires = start + known.duration, tick = known.tick, period = period }
    startTicker()
    redraw(unit)
end

-- Out of combat: the heal per tick and the duration of your HoT on unit,
-- read from its aura, for that rank.
-- The plain numbers in a text ("1,234" read as 1234).
local function digitsOf(text)
    local list = {}
    for digits in text:gsub("(%d)[,.](%d%d%d)", "%1%2"):gmatch("%d+") do list[#list + 1] = tonumber(digits) end
    return list
end

-- The heal per tick in the aura's tooltip: a line with two numbers, one
-- the period.
function Hots.TickFromLines(lines, period)
    for _, line in ipairs(lines or {}) do
        local text = Secrets.Plain(line.leftText, "string")
        local n = text and digitsOf(text) or {}
        if #n == 2 and (n[1] == period or n[2] == period) then
            return n[1] == period and n[2] or n[1]
        end
    end
    return nil
end

-- The tooltip first (it says the heal per tick, as the player sees it);
-- the aura's first positive point otherwise.
local function tickOf(unit, aura, period)
    local id = Secrets.Number(aura.auraInstanceID)
    if id and C_TooltipInfo and C_TooltipInfo.GetUnitBuffByAuraInstanceID then
        local ok, tip = pcall(C_TooltipInfo.GetUnitBuffByAuraInstanceID, unit, id)
        local tick = ok and type(tip) == "table" and Hots.TickFromLines(tip.lines, period) or nil
        if tick then return tick end
    end
    for _, v in ipairs(type(aura.points) == "table" and aura.points or {}) do
        local n = Secrets.Number(v)
        if n and n > 0 then return n end
    end
    return nil
end

local function learn(unit, spellID, name, period, start)
    if InCombatLockdown() or not unit then return end
    local ok, aura = pcall(C_UnitAuras.GetAuraDataBySpellName, unit, name, "HELPFUL|PLAYER")
    if not ok or type(aura) ~= "table" or Secrets.IsSecret(aura) then return end
    local tick = tickOf(unit, aura, period)
    local duration = Secrets.Number(aura.duration)
    if not (tick and duration and duration > 0) then return end
    local known = { tick = tick, duration = duration }
    learnedTable()[spellID] = known
    -- Learned again, or the first cast of a rank: from the cast's start.
    begin(unit, spellID, start, known, period)
end

function Hots.Start(unit, spellID, now)
    local period, name = periodOf(spellID)
    if not period then return end
    local known = learnedTable()[spellID]
    if known then begin(unit, spellID, now, known, period) end
    C_Timer.After(Hots.LEARN_DELAY, function() learn(unit, spellID, name, period, now) end)
end

-- The unit of the live raid cell or party frame under the mouse, or nil.
function Hots.UnitUnderMouse()
    local found
    ns.Units.ForEachFrame(function(frame)
        if not found and frame.raidHots and frame.unit and not frame.sample and not frame.hotsPreview
            and frame:IsVisible() and frame:IsMouseOver() then
            found = frame.unit
        end
    end)
    return found
end

ns.On("UNIT_SPELLCAST_SENT", function(_, unit, name, castGUID)
    if unit ~= "player" then return end
    local guid, target = Secrets.Plain(castGUID, "string"), nil
    -- The cast's own target decides; the hovered cell only when it is not
    -- readable (a target on the bar while the mouse rests elsewhere).
    name = Secrets.Plain(name, "string")
    if name and name ~= "" then
        target = rosterUnit[name] or rosterUnit[name:match("^[^-]+") or ""]
    else
        target = Hots.UnitUnderMouse()
    end
    -- One cast at a time: a cast that never succeeded is forgotten here.
    casts = {}
    if guid and target then casts[guid] = target end
end)

ns.On("UNIT_SPELLCAST_SUCCEEDED", function(_, unit, castGUID, spellID)
    if unit ~= "player" then return end
    local guid, id = Secrets.Plain(castGUID, "string"), Secrets.Number(spellID)
    local target = guid and casts[guid]
    if guid then casts[guid] = nil end
    if target and id then Hots.Start(target, id, GetTime()) end
end)

-- The roster's names, out of combat: in a raid by raid token (the player
-- too: the cells show raidN), in a party the player and party1-4.
local function readRoster()
    if InCombatLockdown() then return end
    rosterUnit, rosterName = {}, {}
    local units = {}
    if IsInRaid() then
        for i = 1, 40 do units[i] = "raid" .. i end
    else
        units[1] = "player"
        for i = 1, 4 do units[i + 1] = "party" .. i end
    end
    for _, u in ipairs(units) do
        local n = Secrets.Plain(Secrets.Call(UnitName, u), "string")
        if n then
            rosterUnit[n] = rosterUnit[n] or u
            rosterName[u] = n
        end
    end
end

-- Each HoT to its target's unit now (by name); out of combat.
function Hots.Remap()
    if InCombatLockdown() then return end
    readRoster()
    local old, oldTargets = active, hotTarget
    active, hotTarget = {}, {}
    for unit, list in pairs(old) do
        local now = oldTargets[unit] and rosterUnit[oldTargets[unit]]
        if now then active[now], hotTarget[now] = list, oldTargets[unit] end
    end
    redraw()
end

-- A death ends every HoT.
ns.On("UNIT_HEALTH", function(_, unit)
    if active[unit] and Secrets.Bool(UnitIsDeadOrGhost, unit) == true then
        active[unit] = nil
        redraw(unit)
    end
end)
ns.On("GROUP_ROSTER_UPDATE", Hots.Remap)
ns.On("PLAYER_REGEN_ENABLED", Hots.Remap)
ns.On("PLAYER_ENTERING_WORLD", function()
    loadedAt = GetTime()
    readRoster()
end)
-- New gear may change +healing: learned again with the next cast out of
-- combat. The client reports gear during a loading screen too: not then.
Hots.GEAR_GRACE = 5
ns.On("PLAYER_EQUIPMENT_CHANGED", function()
    if GetTime() - loadedAt < Hots.GEAR_GRACE then return end
    local t = learnedTable()
    for id in pairs(t) do t[id] = nil end
end)

ns.RegisterElement(Hots)
