local _, ns = ...

-- A trial owns only temporary tables. In particular the active raid
-- profile normally IS the SavedVariables table. Never mutate it just to
-- preview a template, even with a plan to undo the change on logout.
local Catalog, C, RC = ns.Community, ns.Config, ns.RaidConfig
local Units, Templates, RaidTest = ns.UnitProfiles, ns.RaidTemplates, ns.RaidTestMode
local trial

function Catalog.Active() return trial ~= nil end
function Catalog.Current() return trial and trial.entry end

local function unique(base, used)
    local name, i = base, 1
    while used[name:lower()] do
        i = i + 1
        name = base .. " " .. i
    end
    return name
end

local function names(entry)
    local used = {}
    if entry.raid then
        for _, t in ipairs(Templates.Own()) do used[t.name:lower()] = true end
        return unique(entry.name, used), unique(ns.L.COMMUNITY_BACKUP, used)
    end
    for _, name in ipairs(Units.Names()) do used[name:lower()] = true end
    return unique(entry.name, used)
end

local function keepPrivate(profile, original)
    for _, def in ipairs(ns.Settings.All()) do
        if Catalog.Private(def) then
            for _, scope in ipairs(ns.Settings.SCOPES) do
                profile[scope][def.key] = ns.CopyValue(original[scope][def.key])
            end
        end
    end
    -- The hub owns the theme. Never change other addons for a trial.
    if ns.Themes.FollowsHub() then profile.general.theme = original.general.theme end
end

local function start(t, view)
    if t.entry.raid then
        local detached = ns.RaidSettings.Sanitise(t.raid)
        for _, size in ipairs(view.sizes) do
            local scope = ns.Raid.Scope(size)
            detached[scope] = view.profile[scope]
        end
        detached.general.enabled = true
        RC.Use(detached)
        ns.Fire("RAID_CONFIG_CHANGED")
        RaidTest.Preview(view.size)
        RaidTest.Set(true)
    else
        keepPrivate(view.profile, t.unit)
        C.Use(view.profile)
        ns.Fire("CONFIG_CHANGED")
        ns.TestMode.Set(true)
    end
end

local function stopTest(t)
    if t.entry.raid then
        RaidTest.Set(false)
        RaidTest.Preview(t.previousSize)
    else
        ns.TestMode.Set(false)
    end
end

local function refresh(t)
    if t.entry.raid then
        ns.Fire("RAID_CONFIG_CHANGED")
        if t.wasTesting then RaidTest.Set(true) end
    else
        ns.Fire("CONFIG_CHANGED")
        if t.wasTesting then ns.TestMode.Set(true) end
    end
    ns.Fire("COMMUNITY_TRIAL")
end

function Catalog.Back()
    if not trial then return true end
    if InCombatLockdown() then return nil, "PROFILE_COMBAT" end
    local t = trial
    stopTest(t)
    if t.entry.raid then RC.Use(t.raid) else C.Use(t.unit) end
    trial = nil
    refresh(t)
    return true
end

function Catalog.Try(entry, size)
    if InCombatLockdown() then return nil, "PROFILE_COMBAT" end
    if trial or ns.Storage.IsWaiting() then return nil, "PROFILE_WAITING" end
    local view = Catalog.View(entry, size)
    if not view then return nil, "COMMUNITY_INVALID" end
    ns.Storage.Flush()
    if ns.Movers.IsUnlocked() then ns.Movers.Lock() end
    local t = { entry = entry, unit = C.Profile(), raid = RC.Profile(), previousSize = RaidTest.PreviewSize() }
    t.wasTesting = entry.raid and RaidTest.IsOwnOn() or not entry.raid and ns.TestMode.IsOn()
    t.name, t.backup = names(entry)
    trial = t
    local ok, err = pcall(start, t, view)
    if not ok then
        Catalog.Back()
        geterrorhandler()(err)
        return nil, "COMMUNITY_INVALID"
    end
    ns.Fire("COMMUNITY_TRIAL")
    return true, t.name, t.backup
end

function Catalog.Save(name)
    if not trial then return nil, "COMMUNITY_INVALID" end
    if InCombatLockdown() then return nil, "PROFILE_COMBAT" end
    local t = trial
    name = (name or t.name):match("^%s*(.-)%s*$")
    if name == "" then return nil, "PROFILE_NAME_EMPTY" end
    if t.entry.raid then
        local ok, why = Templates.SavePair(name, t.backup, t.raid)
        if not ok then
            if why == "FULL" then return nil, "COMMUNITY_FULL" end
            return nil, "PROFILE_NAME_TAKEN"
        end
        stopTest(t)
        local applied = RC.Profile()
        -- The trial forces visibility. Only size-specific settings belong
        -- to a saved layout, including when the raid module was disabled.
        applied.general = t.raid.general
        RC.Use(t.raid)
        trial = nil
        RC.Import(applied)
        if t.wasTesting then RaidTest.Set(true) end
        ns.Fire("COMMUNITY_TRIAL")
    else
        trial = nil
        local ok, why = Units.SaveAs(name, true)
        if not ok then
            trial = t
            return nil, why == "EMPTY" and "PROFILE_NAME_EMPTY" or "PROFILE_NAME_TAKEN"
        end
        stopTest(t)
        ns.Storage.Save()
        refresh(t)
    end
    return true, name, t.backup
end

-- Secure frames must wait for combat to end. A queued cancellation
-- belongs to this trial only, never to a later one.
ns.On("PLAYER_REGEN_DISABLED", function()
    local t = trial
    if not t then return end
    t.wasTesting = false
    ns.AfterCombat("communityBack", function() if trial == t then Catalog.Back() end end, "last")
end)
