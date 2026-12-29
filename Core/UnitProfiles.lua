local _, ns = ...

-- Named unit frame profiles (decision 78): account-wide in
-- ForeverUnitFramesDB.profiles, each character's choice in .active
-- ("Name-Realm" -> name). Default always exists. Storage loads and
-- saves the active one; the raid frames keep their own per character.
local UnitProfiles = {}
ns.UnitProfiles = UnitProfiles

UnitProfiles.DEFAULT = "Default"
UnitProfiles.NAME_LETTERS = 40

local db = { profiles = {}, active = {}, themeSets = {} }
local active = UnitProfiles.DEFAULT

local function copy(v)
    if type(v) ~= "table" then return v end
    local t = {}
    for k, x in pairs(v) do t[k] = copy(x) end
    return t
end

local function trimmed(name)
    return type(name) == "string" and name:match("^%s*(.-)%s*$") or ""
end

local function charKey() return ns.RaidProfiles.CharKey() end

-- The stored name with this name ignoring case, if any.
local function find(name)
    local key = name:lower()
    for stored in pairs(db.profiles) do
        if stored:lower() == key then return stored end
    end
    return nil
end

-- At login, before Storage reads the profile. The old single profile
-- becomes Default; it wins over a Default already there, since only an
-- older version (which knows one profile) writes it besides our mirror.
function UnitProfiles.Attach(saved)
    db = type(saved) == "table" and saved or { }
    if type(db.profiles) ~= "table" then db.profiles = {} end
    if type(db.active) ~= "table" then db.active = {} end
    -- db.profile stays as a mirror of Default (see Write): it is our own copy
    -- or what an older version edited since.
    if type(db.profile) == "table" then db.profiles[UnitProfiles.DEFAULT] = db.profile end
    for name, p in pairs(db.profiles) do
        if type(name) ~= "string" or type(p) ~= "table" then db.profiles[name] = nil end
    end
    if type(db.themeSets) ~= "table" then db.themeSets = {} end
    local chosen = db.active[charKey()]
    active = (type(chosen) == "string" and db.profiles[chosen]) and chosen or UnitProfiles.DEFAULT
end

function UnitProfiles.Active() return active end

function UnitProfiles.Stored() return db.profiles[active] end

function UnitProfiles.Names()
    local names = {}
    for name in pairs(db.profiles) do
        if name ~= UnitProfiles.DEFAULT then names[#names + 1] = name end
    end
    table.sort(names, function(a, b) return a:lower() < b:lower() end)
    table.insert(names, 1, UnitProfiles.DEFAULT)
    return names
end

-- The settings of the themes not in use (Core/Themes.lua), theme ->
-- profile table; the active profile's own, made on first use.
function UnitProfiles.ThemeSets()
    db.themeSets = type(db.themeSets) == "table" and db.themeSets or {}
    local sets = db.themeSets[active]
    if type(sets) ~= "table" then
        sets = {}
        db.themeSets[active] = sets
    end
    return sets
end

-- The themes' colours (Core/Themes.lua), theme -> colour id: account wide,
-- in no profile or theme set. The comic's colour of before moves in once.
function UnitProfiles.ThemeColors()
    db.themeColors = type(db.themeColors) == "table" and db.themeColors or {}
    if db.comicColor ~= nil then
        if db.themeColors.COMIC == nil then db.themeColors.COMIC = db.comicColor end
        db.comicColor = nil
    end
    return db.themeColors
end

function UnitProfiles.Write(profile)
    db.profiles[active] = copy(profile)
    -- An older version reads only this key; the mirror keeps its Default.
    if active == UnitProfiles.DEFAULT then db.profile = copy(profile) end
end

local function setActive(name)
    active = name
    db.active[charKey()] = name
end

-- Loads a stored profile into the frames (Config.Import keeps the
-- personal settings, the language). The current one is saved before.
local function activate(name)
    setActive(name)
    -- A profile not loaded since the HD themes became colours: its sets made
    -- one; one on a theme that is gone: its Classic set.
    local raw = db.profiles[name]
    local p = ns.Themes.LeaveRemoved(raw, ns.Settings.Sanitise(copy(raw or {})))
    ns.Config.Import(ns.Themes.MergeHD(p))
    ns.Storage.Save()
    LibForeverThemes.HubSync()   -- a following addon gets the hub's theme back
end

local function load(name)
    ns.Storage.Save()   -- the current one, before it is left
    activate(name)
end

local function changed() ns.Fire("UNIT_PROFILES_CHANGED") return true end

-- nil and why for a name that cannot be used; except: the stored name
-- that may keep it (renaming changes only the case).
local function refuse(name, except)
    if name == "" then return "EMPTY" end
    if select(2, name:gsub("[^\128-\191]", "")) > UnitProfiles.NAME_LETTERS then return "TOO_LONG" end
    -- It would look identical to Default in the dropdown.
    if name:lower() == ns.L.PROFILE_DEFAULT:lower() then return "TAKEN" end
    local taken = find(name)
    if taken and taken ~= except then return "TAKEN" end
    return nil
end

function UnitProfiles.Switch(name)
    if InCombatLockdown() then return nil, "COMBAT" end
    if ns.Storage.IsWaiting() then return nil, "WAITING" end
    -- Default may not be written yet (fresh install); load() copes.
    if not db.profiles[name] and name ~= UnitProfiles.DEFAULT then return nil, "GONE" end
    if name == active then return true end
    load(name)
    return changed()
end

-- The current settings under a new name; this character moves onto it and
-- the old profile keeps what it last saved. Written at once: Storage.Save
-- skips a text equal to the last one.
function UnitProfiles.SaveAs(name, freshThemes)
    if ns.Storage.IsWaiting() then return nil, "WAITING" end
    name = trimmed(name)
    local why = refuse(name)
    if why then return nil, why end
    db.profiles[name] = copy(ns.Config.Profile())
    db.themeSets[name] = freshThemes and {} or copy(db.themeSets[active])
    setActive(name)
    return changed()
end

function UnitProfiles.Rename(name)
    if ns.Storage.IsWaiting() then return nil, "WAITING" end
    name = trimmed(name)
    if active == UnitProfiles.DEFAULT then return nil, "DEFAULT" end
    local why = refuse(name, active)
    if why then return nil, why end
    if name == active then return true end   -- the move below would drop it
    local old = active
    db.profiles[name], db.profiles[old] = db.profiles[old], nil
    db.themeSets[name], db.themeSets[old] = db.themeSets[old], nil
    for key, chosen in pairs(db.active) do
        if chosen == old then db.active[key] = name end
    end
    active = name
    return changed()
end

-- Whether another character's frames come from this profile. Default is
-- everyone's: a character without a choice of its own uses it.
local function shared(name)
    if name == UnitProfiles.DEFAULT then return true end
    for key, chosen in pairs(db.active) do
        if chosen == name and key ~= charKey() then return true end
    end
    return false
end

-- Settings from outside (Core/Suite.lua) under `name`, which this character
-- moves onto. A new name, or with `replace` an existing profile only this
-- character uses.
function UnitProfiles.Put(name, profile, themeSets, replace)
    name = trimmed(name)
    if not (replace and db.profiles[name]) then
        local why = refuse(name)
        if why then return nil, why end
    elseif shared(name) then
        return nil, "SHARED"
    end
    ns.Storage.Save()   -- the current one, before it is left
    db.profiles[name] = copy(profile)
    db.themeSets[name] = copy(themeSets)
    activate(name)
    return changed()
end

function UnitProfiles.Delete()
    if ns.Storage.IsWaiting() then return nil, "WAITING" end
    if active == UnitProfiles.DEFAULT then return nil, "DEFAULT" end
    if InCombatLockdown() then return nil, "COMBAT" end
    local old = active
    for key, chosen in pairs(db.active) do
        if chosen == old then db.active[key] = nil end
    end
    -- Not saved back: load() would write the current settings under it again.
    active = UnitProfiles.DEFAULT
    db.profiles[old] = nil
    db.themeSets[old] = nil
    ns.Config.Import(ns.Settings.Sanitise(copy(db.profiles[UnitProfiles.DEFAULT] or {})))
    ns.Storage.Save()
    LibForeverThemes.HubSync()
    return changed()
end
