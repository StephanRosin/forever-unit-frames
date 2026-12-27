local _, ns = ...

-- /fuf auradebug: what the client lets this addon see of auras right now
-- (a diagnostic tool, English only). Everything the client hands out may be
-- secret, so nothing it returns is ever printed: only whether a value is
-- "secret", "plain" or "nil", counts that were checked to be plain numbers,
-- and error messages that were checked to be plain strings.
local Debug = {}
ns.Debug = Debug

Debug.UNITS = { "player", "target", "party1", "party2", "party3", "party4" }
local FIELDS = { "auraInstanceID", "icon", "duration" }
local RESTRICTIONS = { "Combat", "Encounter", "ChallengeMode", "PvPMatch", "Map", "Chat" }

local issecret = issecretvalue or function() return false end
local function isSecret(v) return issecret(v) == true end

local function kind(v)
    if isSecret(v) then return "secret" end
    if v == nil then return "nil" end
    return "plain"
end

local function yesNo(fn, ...)
    local ok, v = pcall(fn, ...)
    if not ok then return "error" end
    if isSecret(v) then return "secret" end
    return v and "yes" or "no"
end

local function errorText(err)
    if isSecret(err) or type(err) ~= "string" then return "(unreadable error)" end
    return err
end

local function index(t, k) return t[k] end

-- "auraInstanceID=plain icon=secret duration=secret" for one aura.
local function describeAura(aura)
    if isSecret(aura) then return "entry secret" end
    if type(aura) ~= "table" then return "entry " .. (aura == nil and "nil" or type(aura)) end
    local parts = {}
    for _, field in ipairs(FIELDS) do
        local ok, v = pcall(index, aura, field)
        parts[#parts + 1] = field .. "=" .. (ok and kind(v) or "error")
    end
    return table.concat(parts, " ")
end

local function length(t) return #t end

local function probeList(unit)
    local sortRule = Enum and Enum.UnitAuraSortRule and Enum.UnitAuraSortRule.Default or 1
    local ok, list = pcall(C_UnitAuras.GetUnitAuras, unit, "HELPFUL", 40, sortRule)
    if not ok then return "error: " .. errorText(list) end
    if isSecret(list) then return "ok, list secret" end
    if type(list) ~= "table" then return "ok, " .. type(list) end
    local okLen, n = pcall(length, list)
    if not okLen or isSecret(n) or type(n) ~= "number" then return "ok, length unreadable" end
    local okFirst, first = pcall(index, list, 1)
    return ("ok, %d entries; first: %s"):format(n, okFirst and describeAura(first) or "error")
end

local function probeIndex(unit)
    if not C_UnitAuras.GetAuraDataByIndex then return "missing" end
    local ok, aura = pcall(C_UnitAuras.GetAuraDataByIndex, unit, 1, "HELPFUL")
    if not ok then return "error: " .. errorText(aura) end
    return "ok, " .. describeAura(aura)
end

-- UNIT_AURA counters since the last /fuf auradebug, one frame per unit so
-- the (possibly secret) unit argument is never compared.
local seen = {}

local function resetSeen(unit)
    seen[unit] = { events = 0, secretInfo = 0, withAdded = 0, lastAdded = "none" }
end

local function firstAdded(info)
    local added = info.addedAuras
    if isSecret(added) then return "list secret" end
    if type(added) ~= "table" then return nil end
    local first = added[1]
    if not isSecret(first) and first == nil then return nil end
    return describeAura(first)
end

local function onAura(unit, info)
    local s = seen[unit]
    s.events = s.events + 1
    if isSecret(info) then
        s.secretInfo = s.secretInfo + 1
        return
    end
    if type(info) ~= "table" then return end
    local ok, text = pcall(firstAdded, info)
    if not ok then text = "error" end
    if text then
        s.withAdded = s.withAdded + 1
        s.lastAdded = text
    end
end

for _, unit in ipairs(Debug.UNITS) do
    resetSeen(unit)
    local watcher = CreateFrame("Frame")
    watcher:RegisterUnitEvent("UNIT_AURA", unit)
    watcher:SetScript("OnEvent", function(_, _, _, info) onAura(unit, info) end)
end

local function restrictions()
    if not (C_RestrictedActions and C_RestrictedActions.IsAddOnRestrictionActive
        and Enum and Enum.AddOnRestrictionType) then
        return "missing"
    end
    local parts = {}
    for _, name in ipairs(RESTRICTIONS) do
        local value = Enum.AddOnRestrictionType[name]
        if value ~= nil then
            parts[#parts + 1] = name .. "=" .. yesNo(C_RestrictedActions.IsAddOnRestrictionActive, value)
        end
    end
    return table.concat(parts, " ")
end

function Debug.Auras()
    ns.Print("auradebug: combat=" .. yesNo(InCombatLockdown))
    local should = C_Secrets and C_Secrets.ShouldAurasBeSecret
    ns.Print("ShouldAurasBeSecret=" .. (should and yesNo(should) or "missing"))
    ns.Print("restrictions: " .. restrictions())
    for _, unit in ipairs(Debug.UNITS) do
        local s = seen[unit]
        local aura = ("UNIT_AURA %d (info secret %d, with added aura %d, last added: %s)")
            :format(s.events, s.secretInfo, s.withAdded, s.lastAdded)
        resetSeen(unit)
        if yesNo(UnitExists, unit) ~= "yes" then
            ns.Print(unit .. ": no unit; " .. aura)
        else
            ns.Print(unit .. ": GetUnitAuras " .. probeList(unit))
            ns.Print(unit .. ": GetAuraDataByIndex " .. probeIndex(unit))
            ns.Print(unit .. ": " .. aura)
        end
    end
end

-- /fuf threatdebug: what the threat bars get for you and your pet. Plain
-- values only, checked as such; a secret one is named, never printed.
local function show(v)
    if isSecret(v) then return "secret" end
    return tostring(v)
end

local function pack(...) return { n = select("#", ...), ... } end

local function threatLine(unit, mob)
    local values = pack(pcall(UnitDetailedThreatSituation, unit, mob))
    local out = {}
    for i = 2, math.max(values.n, 6) do out[#out + 1] = show(values[i]) end
    local status = pack(pcall(UnitThreatSituation, unit, mob))
    local secrets = C_Secrets or {}
    local valuesSecret = secrets.ShouldUnitThreatValuesBeSecret
        and yesNo(secrets.ShouldUnitThreatValuesBeSecret, unit, mob) or "missing"
    local stateSecret = secrets.ShouldUnitThreatStateBeSecret
        and yesNo(secrets.ShouldUnitThreatStateBeSecret, unit, mob) or "missing"
    return ("%s on %s: detailed %s (%s) status %s; values secret=%s state secret=%s")
        :format(unit, mob, values[1] and "ok" or "error", table.concat(out, ","),
            status[1] and show(status[2]) or "error", valuesSecret, stateSecret)
end

function Debug.Threat()
    ns.Print("threatdebug: combat=" .. yesNo(InCombatLockdown) .. " pet=" .. yesNo(UnitExists, "pet")
        .. " pettarget=" .. yesNo(UnitExists, "pettarget") .. " hostile=" .. yesNo(UnitCanAttack, "player", "pettarget"))
    ns.Print(threatLine("pet", "pettarget"))
    ns.Print(threatLine("player", "pettarget"))
    ns.Print(threatLine("pet", "target"))
    ns.Print(threatLine("player", "target"))
    local okR, role = pcall(ns.ThreatBar.PetRole)
    ns.Print("pet NPC ID " .. show(ns.Portrait.CreatureID("pet")) .. ", role " .. (okR and show(role) or "error"))
    local ok, shown = pcall(ns.ThreatBar.EvaluatePet)
    if not ok then
        ns.Print("EvaluatePet: " .. errorText(shown))
    elseif not shown then
        ns.Print("EvaluatePet: nothing")
    else
        local color = type(shown.color) == "table" and "curve" or show(shown.color)
        ns.Print(("EvaluatePet: color %s fill %s left %s right %s")
            :format(color, show(shown.fill), show(shown.left), show(shown.right)))
    end
    local bar = ns.Frames.pettarget and ns.Frames.pettarget.threatBar
    ns.Print("bar: " .. (bar and ("shown=" .. yesNo(bar.IsShown, bar) .. " visible=" .. yesNo(bar.IsVisible, bar)) or "none"))
end

-- One live sample through the same path as the frames. Never print a unit
-- name, a protected flag or the contents of a user's custom spell field.
function Debug.Range(unit)
    if not unit or unit == "" then unit = "target" end
    local raid = tonumber(unit:match("^raid([1-9]%d?)$"))
    if not (unit == "target" or unit == "focus" or unit == "mouseover" or unit == "pet"
        or unit:match("^party[1-4]$") or (raid and raid <= 40) or unit:match("^boss[1-5]$")) then
        ns.Print("/fuf rangedebug [target|focus|mouseover|pet|party1-4|raid1-40|boss1-5]")
        return
    end
    if not UnitExists(unit) then return ns.Print("rangedebug: no " .. unit) end
    local result, checked, source, id = ns.Range.InRange(unit)
    ns.Print(("rangedebug: %s combat=%s source=%s spell=%s inRange=%s checked=%s"):format(
        unit, yesNo(InCombatLockdown), source, show(id), show(result), show(checked)))
    for _, reaction in ipairs({ "Friendly", "Hostile" }) do
        local mode = ns.Config.Get("general", "range" .. reaction .. "Mode")
        local spell = ns.Range.Spells(reaction:lower())[1]
        local yards = ns.Config.Get("general", "range" .. reaction .. "Yards")
        ns.Print(("%s: mode=%s yards=%d candidate=%s max=%s"):format(reaction, mode, yards,
            spell and spell.id or "none", spell and spell.maxRange or "?"))
    end
    ns.Units.ForEachFrame(function(frame)
        if frame.unit == unit and frame:IsShown() then
            ns.Print(("%s: rangeFade=%s rangeAlpha=%s"):format(frame.key,
                show(ns.Config.Get(frame.key, "rangeFade")), show(ns.Config.Get(frame.key, "rangeAlpha"))))
        end
    end)
end

-- The real size can differ from the one selected for a test preview.
-- Count the containers listening to the right unit, never the auras.
function Debug.Raid()
    local size = ns.RaidSize.Current()
    if not size then return ns.Print("raiddebug: no active profile") end
    local _, kind = GetInstanceInfo()
    local visible, members = ns.RaidHeader.VisibleMembers()
    local bound, rows = 0, 0
    for unit, button in pairs(members) do
        local c = button.raidAuras and button.raidAuras.container
        if c and ns.Secrets.Call(c.GetUnit, c) == unit then
            bound = bound + 1
            for _, group in ipairs(ns.RaidAuras.ROW_GROUPS) do
                if ns.Secrets.Bool(c.HasAuraGroup, c, group.key) and ns.Secrets.Bool(c.IsAuraGroupEnabled, c, group.key) then
                    rows = rows + 1
                    break
                end
            end
        end
    end
    local function get(key) return ns.RaidConfig.Get(ns.Raid.Scope(size), key) end
    local row = get("debuffRow") and get("debuffRowMode") or "OFF"
    ns.Print(("raiddebug: %s combat=%s enabled=%s test=%s visible=%d/%s"):format(
        show(kind), yesNo(InCombatLockdown), yesNo(ns.RaidHeader.Enabled), yesNo(ns.RaidTestMode.IsOn),
        visible, show(GetNumGroupMembers())))
    ns.Print(("mode=%s profile=%d row=%s dispel=%s bound=%d/%d rows=%d"):format(
        ns.RaidConfig.Get("general", "sizeMode"), size, row, get("dispelFilter"), bound, visible, rows))
end

-- Hooked in front of the regular /fuf handler so this file can go again
-- without touching the command code.
local handler = SlashCmdList.FOREVERUNITFRAMES
SlashCmdList.FOREVERUNITFRAMES = function(msg)
    if type(msg) == "string" and msg:lower():match("^%s*votedebug%s*$") then
        ns.Community.VoteSync.Debug()
        return
    end
    if type(msg) == "string" and msg:lower():match("^%s*raiddebug%s*$") then
        Debug.Raid()
        return
    end
    local unit = type(msg) == "string" and msg:lower():match("^%s*rangedebug%f[%W]%s*(%w*)%s*$")
    if unit then
        Debug.Range(unit)
        return
    end
    if type(msg) == "string" and msg:lower():match("^%s*auradebug%s*$") then
        Debug.Auras()
        return
    end
    if type(msg) == "string" and msg:lower():match("^%s*threatdebug%s*$") then
        Debug.Threat()
        return
    end
    return handler(msg)
end
