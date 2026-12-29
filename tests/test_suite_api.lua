-- Core/Suite.lua: this character's settings out and in for Forever UI.
local M = H.M
local ns, api

local function login(db)
    ns = H.LoadAddon()
    api = _G.ForeverUnitFrames
    _G.ForeverUnitFramesDB = db
    M.FireEvent("ADDON_LOADED", "ForeverUnitFrames")
    M.FireEvent("PLAYER_LOGIN")
end

-- Whether a and b hold the same values, however deep.
local function same(a, b)
    if type(a) ~= "table" or type(b) ~= "table" then return a == b end
    for k, v in pairs(a) do if not same(v, b[k]) then return false end end
    for k in pairs(b) do if a[k] == nil then return false end end
    return true
end

-- New, waiting, existing.
ns = H.LoadAddon()
H.check("before login: waiting", _G.ForeverUnitFrames.SettingsState(), "WAITING")
login(nil)
H.check("no data yet: waiting", api.SettingsState(), "WAITING")
H.check("waiting: no export", select(2, api.ExportSettings()), "WAITING")
M.RunTimers()
H.check("nothing found: new", api.SettingsState(), "NEW")

local ME, TWIN = "Tester-Testrealm", "Twin-Testrealm"
local function account()
    return {
        presetVersion = "0.23.0",
        profiles = { Default = { player = { width = 200 } }, Priest = { player = { width = 250 }, general = {} } },
        active = { [ME] = "Priest", [TWIN] = "Priest" },
        raid = { [ME] = { general = { buffKey = "F5", clickLeft = "target" }, r20 = { cellWidth = 77 } },
            [TWIN] = { r20 = { cellWidth = 66 } } },
    }
end
login(account())
local db = ForeverUnitFramesDB
H.check("settings there: existing", api.SettingsState(), "EXISTING")

-- The export is a copy of what shows now, saved yet or not.
ns.Themes.Switch("WOOD")
ns.Config.Set("player", "width", 270)
ns.Themes.Switch("CLASSIC")
ns.Config.Set("player", "width", 260)
local out = api.ExportSettings()
H.check("export: live value", out.profile.player.width, 260)
H.check("export: raid", out.raid.r20.cellWidth, 77)
H.check("export: theme set", out.themeSets.WOOD.player.width, 270)
H.check("export: profile name", out.profileName, "Priest")
ns.Config.Set("player", "width", 261)
ns.RaidConfig.Set("r20", "cellWidth", 78)
H.check("export: a copy of the frames", out.profile.player.width, 260)
H.check("export: a copy of the raid", out.raid.r20.cellWidth, 77)

-- Refused, nothing changed.
local before = CopyTable(db)
H.check("no table", select(2, api.ApplySettings(nil, "Mine")), "FORMAT")
H.check("a part missing", select(2, api.ApplySettings({ format = 1, profile = {} }, "Mine")), "FORMAT")
local newer = CopyTable(out)
newer.format = 2
H.check("a newer format", select(2, api.ApplySettings(newer, "Mine")), "FORMAT")
H.check("Default", select(2, api.ApplySettings(out, "Default", true)), "SHARED")
H.check("a shared profile", select(2, api.ApplySettings(out, "Priest", true)), "SHARED")
H.check("a taken name", select(2, api.ApplySettings(out, "priest")), "TAKEN")
M.combat = true
H.check("combat", select(2, api.ApplySettings(out, "Mine")), "COMBAT")
M.combat = false
H.checkTrue("refused: nothing changed", same(before, db))

-- Applied: at once, into a profile of our own.
M.RunTimers()
local twin = CopyTable({ db.profiles.Priest, db.themeSets.Priest, db.raid[TWIN] })
H.checkTrue("apply", api.ApplySettings(out, "Mine"))
H.check("apply: our profile", db.active[ME], "Mine")
H.check("apply: the frame itself, no reload", ns.Frames.player:GetWidth(), 260)
H.check("apply: raid", ns.RaidConfig.Get("r20", "cellWidth"), 77)
H.check("apply: raid is the saved table", db.raid[ME], ns.RaidConfig.Profile())
H.checkTrue("apply: the twin's untouched", same(twin, { db.profiles.Priest, db.themeSets.Priest, db.raid[TWIN] }))
H.check("apply: the twin's choice", db.active[TWIN], "Priest")

-- Changes afterwards do not reach the exported table.
ns.Config.Set("player", "width", 300)
ns.RaidConfig.Set("r20", "cellWidth", 99)
H.check("no way back into the export: frames", out.profile.player.width, 260)
H.check("no way back into the export: raid", out.raid.r20.cellWidth, 77)

-- Again onto our own; the keys pressed now stay.
ns.RaidConfig.Set("general", "buffKey", "F9")
H.checkTrue("replace our own", api.ApplySettings(out, "Mine", true))
H.check("replace: value", ns.Config.Get("player", "width"), 260)
H.check("replace: the key stays", ns.RaidConfig.Get("general", "buffKey"), "F9")
M.RunTimers()
H.check("replace: saved", db.profiles.Mine.player.width, 260)

-- A theme of its own set: each theme's keys stay with it.
ns.Themes.Switch("WOOD")
ns.RaidConfig.Set("general", "buffKey", "F10")
H.checkTrue("under another theme", api.ApplySettings(out, "Mine", true))
H.check("the exported theme is back", ns.Themes.Current(), "CLASSIC")
H.check("its raid set too", ns.RaidProfiles.ThemeSets().active, "CLASSIC")
H.check("the key pressed last stays", ns.RaidConfig.Get("general", "buffKey"), "F10")
ns.Themes.Switch("WOOD")
H.check("and under the theme it was set in", ns.RaidConfig.Get("general", "buffKey"), "F10")

-- A community trial stands in for the settings: neither out nor in.
local active = ns.Community.Active
ns.Community.Active = function() return true end
H.check("trial: no export", select(2, api.ExportSettings()), "WAITING")
H.check("trial: no apply", select(2, api.ApplySettings(out, "Mine", true)), "WAITING")
ns.Community.Active = active
