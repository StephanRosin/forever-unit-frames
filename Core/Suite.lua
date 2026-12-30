local _, ns = ...

-- This character's settings as one table, out and in again, for the suite
-- addon Forever UI: ForeverUnitFrames.SettingsState, .ExportSettings,
-- .ApplySettings. Our own storage stays where it is; without the suite
-- nothing here runs.
local api = ns.api

-- Raised when the table's shape changes; ApplySettings refuses a newer one.
local FORMAT = 1

function api.SuiteProfile() return ns.UnitProfiles.Active() end

-- What this login found: "EXISTING" settings (this character's or, account
-- wide, any other's), "NEW" (none), or "WAITING" while it is not known yet
-- (before login; an old macro backup may still arrive; a community trial
-- stands in for the settings).
function api.SettingsState()
    if not ns.Config.Profile() or not ns.RaidConfig.Profile() or ns.Storage.IsWaiting() then return "WAITING" end
    return ns.Storage.Source() == "Defaults" and "NEW" or "EXISTING"
end

-- A copy of everything this character's frames show, whatever it is stored
-- under, or nil and why not. profileName and themeColors (account wide)
-- are there to read; ApplySettings leaves both alone.
function api.ExportSettings()
    if api.SettingsState() == "WAITING" then return nil, "WAITING" end
    local Units = ns.UnitProfiles
    return CopyTable({
        format = FORMAT,
        presetVersion = ns.PresetUpgrade.Active() and ns.PresetUpgrade.VERSION or nil,
        profileName = Units.Active(),
        profile = ns.Config.Profile(),
        themeSets = Units.ThemeSets(),
        themeColors = Units.ThemeColors(),
        raid = ns.RaidConfig.Profile(),
        raidThemeSets = ns.RaidProfiles.ThemeSets(),
    })
end

local PARTS = { "profile", "themeSets", "raid", "raidThemeSets" }

-- Exported settings onto this character, at once: the unit frames' under
-- the profile `name` (UnitProfiles.Put: no profile another character uses
-- is ever written), the raid frames' into the character's own. The keys
-- and click-casting bindings stay, and so does a theme the hub sets. true,
-- or nil and why not, with nothing changed.
function api.ApplySettings(data, name, replace)
    if type(data) ~= "table" or type(data.format) ~= "number" or data.format > FORMAT then return nil, "FORMAT" end
    for _, part in ipairs(PARTS) do
        if type(data[part]) ~= "table" then return nil, "FORMAT" end
    end
    if InCombatLockdown() then return nil, "COMBAT" end
    if api.SettingsState() == "WAITING" then return nil, "WAITING" end
    local raid, raidSets = CopyTable(ns.RaidConfig.Profile()), CopyTable(ns.RaidProfiles.ThemeSets())
    local done, why = ns.UnitProfiles.Put(name, data.profile, data.themeSets, replace)
    if not done then return nil, why end
    ns.RaidProfiles.Put(data.raid, data.raidThemeSets, raid, raidSets)
    return true
end

-- Docking in the suite. It knows the player and target frames by itself.
function api.DockList()
    local list = {}
    for _, id in ipairs(ns.Movers.Ids()) do
        if id ~= "player" and id ~= "target" then list[#list + 1] = id end
    end
    return list
end

function api.DockTitle(id) return (select(3, ns.Movers.Find(id))) end

-- The frame to measure, its margin, the widths it can take, on screen or not.
function api.DockFrame(id)
    local mover, shown = ns.Movers.Find(id)
    if mover then return mover, 0, mover:GetWidth(), mover:GetWidth(), shown end
end

function api.DockPlace(id, right, top) ns.Movers.Place(id, right, top) end
