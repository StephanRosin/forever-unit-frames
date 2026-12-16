-- Copying a complete set either way, with the theme itself staying put.
local M = H.M
local ns = H.LoadAddon()
_G.ForeverUnitFramesDB = nil
M.FireEvent("PLAYER_LOGIN")
M.RunTimers()
local T, C, R = ns.Themes, ns.Config, ns.RaidConfig
local sets, raid = ns.UnitProfiles.ThemeSets(), ns.RaidProfiles.ThemeSets()
local function click(button) button:GetScript("OnClick")(button) end
local function find(window, label)
    for _, row in ipairs(window.rows) do
        if row.opts and row.opts.label == label then return row end
    end
end
local function choose(row, id)
    row.opts.set(id)
    row:Refresh()
end

-- An unused destination is available even on the first login.
ns.RaidOptions.Open(10, "general")
local from = find(ns.RaidOptions, ns.L.THEME_COPY_ALL_FROM)
local to = find(ns.RaidOptions, ns.L.THEME_COPY_ALL_TO)
H.check("nothing to take yet", from.opts.items()[1].text, ns.L.THEME_COPY_NONE)
H.check("copy needs a selection", to.copy:IsEnabled(), false)
R.Set("general", "frameAlpha", 74)
R.Set("general", "click1Shift", "spell:Flash Heal")
R.Set("r20", "healthColor", { 0.1, 0.2, 0.3, 1 })
for _, size in ipairs(ns.Raid.SIZES) do R.Set(ns.Raid.Scope(size), "cellWidth", 100 + size) end
choose(to, "WOOD")
click(to.copy)
H.check("first click asks", raid.WOOD, nil)
choose(to, "FROST")
click(to.copy)
H.check("different destination asks again", raid.FROST, nil)
click(to.copy)
H.check("outgoing copy stays on Classic", ns.RaidCell.Theme(), "CLASSIC")
H.check("new source appears", from.opts.items()[1].value, "FROST")
H.check("separate colours", raid.FROST.r20.healthColor == R.Profile().r20.healthColor, false)
H.check("raid copy leaves units alone", sets.FROST, nil)
R.Set("general", "frameAlpha", 81)
R.Set("general", "click1Shift", "")
R.Set("r10", "x", 50)
for _, size in ipairs(ns.Raid.SIZES) do R.Set(ns.Raid.Scope(size), "cellWidth", 77) end
choose(from, "FROST")
click(from.copy)
H.check("no early import", R.Get("general", "frameAlpha"), 81)
click(from.copy)
H.check("all general settings", R.Get("general", "frameAlpha"), 74)
H.check("click binding", R.Get("general", "click1Shift"), "spell:Flash Heal")
H.check("old override cleared", R.IsOverridden("r10", "x"), false)
H.check("still follows", R.Get("general", "cellTheme"), "UNITS")
for _, size in ipairs(ns.Raid.SIZES) do
    H.check("raid size " .. size, R.Get(ns.Raid.Scope(size), "cellWidth"), 100 + size)
end
R.Set("r5", "cellWidth", 80)
T.Switch("FROST_HD")
H.check("following: copied family restored", R.Get("r5", "cellWidth"), 105)
H.check("selection cleared on theme change", from.opts.get(), nil)
R.Set("r5", "cellWidth", 91)
T.Switch("FROST")
H.check("shared HD settings", R.Get("r5", "cellWidth"), 91)
R.Set("general", "cellTheme", "OWN")
H.check("own look is Classic", R.Get("r5", "cellWidth"), 80)
R.Set("general", "cellTheme", "TECH")
H.check("new theme starts with current settings", R.Get("r5", "cellWidth"), 80)
H.checkTrue("raid import while fixed", T.CopySettings("FROST", "TECH", true))
H.check("fixed theme kept", R.Get("general", "cellTheme"), "TECH")
H.check("imported source", R.Get("r5", "cellWidth"), 91)
ns.RaidOptions.Close()

-- Unit settings include overrides outside placement, without a switch.
T.Switch("WOOD_HD")
ns.Options.Open("general", "frames")
local unitTo = find(ns.Options, ns.L.THEME_COPY_ALL_TO)
C.Set("player", "width", 291)
C.Set("target", "x", 310)
C.Set("party", "enabled", false)
choose(unitTo, "PIXEL")
click(unitTo.copy)
click(unitTo.copy)
H.check("outgoing unit copy", sets.PIXEL.player.width, 291)
H.check("inactive identity", sets.PIXEL.general.theme, "PIXEL")
H.check("no switch", T.Current(), "WOOD_HD")
C.Set("player", "width", 250)
C.Set("target", "x", 25)
C.Set("party", "enabled", true)
C.Set("general", "themeBlizzardFonts", true)
H.checkTrue("copy back", T.CopySettings("PIXEL", "WOOD"))
H.check("active identity", T.Current(), "WOOD_HD")
H.check("unit width", C.Get("player", "width"), 291)
H.check("unit position", C.Get("target", "x"), 310)
H.check("unit visibility", C.Get("party", "enabled"), false)
H.check("personal choice kept", C.Get("general", "themeBlizzardFonts"), true)
H.check("unit change leaves fixed raid theme", ns.RaidCell.Theme(), "TECH")
H.check("saved", ns.UnitProfiles.Stored().player.width, 291)
C.Set("player", "width", 257)
H.check("independent copy", sets.PIXEL.player.width, 291)
H.check("no self copy", T.CopySettings("WOOD", "WOOD_HD"), nil)
H.check("missing source", select(2, T.CopySettings("GOBLIN", "WOOD")), "GONE")
M.combat = true
H.check("combat unit", select(2, T.CopySettings("WOOD", "PIXEL")), "COMBAT")
H.check("combat raid", select(2, T.CopySettings("TECH", "FROST", true)), "COMBAT")
M.combat = false
H.check("no errors", #M.errors, 0)

-- The live profile and inactive sets survive a reload independently.
local db = ForeverUnitFramesDB
R.Set("r5", "cellWidth", 121)
ns.RaidProfiles.Attach(db)
H.check("live on reload", R.Get("r5", "cellWidth"), 121)
R.Set("general", "cellTheme", "FROST")
H.check("stored on reload", R.Get("r5", "cellWidth"), 91)
M.playerName = "Other"
ns.RaidProfiles.Attach(db)
H.check("character isolation", #T.CopyChoices(true, true), 0)
H.check("no errors after reload", #M.errors, 0)

-- A different character changed a shared unit profile while we were away.
local ns2 = H.LoadAddon()
local key = ns2.RaidProfiles.CharKey()
local shared = {
    raid = { [key] = { r10 = { cellWidth = 139 } } },
    raidThemeSets = { [key] = { active = "WOOD", PIXEL = { r10 = { cellWidth = 77 } } } },
}
ns2.Config.Use({ general = { theme = "PIXEL" } })
ns2.RaidProfiles.Attach(shared)
H.check("login follows the new unit theme", ns2.RaidConfig.Get("r10", "cellWidth"), 77)
H.check("previous live set saved under old theme", shared.raidThemeSets[key].WOOD.r10.cellWidth, 139)
H.check("active set only in live profile", shared.raidThemeSets[key].PIXEL, nil)
H.check("no duplicate on login", shared.raid[key] == ns2.RaidConfig.Profile(), true)
