-- The "Name and raid group" text (GitHub #10): "Name [2]" in a raid,
-- the name alone outside one or when the roster is secret.
local M = H.M
local ns = H.LoadAddon()
local S = ns.Settings

H.check("appended (stored by index)", S.TEXT_TAGS[#S.TEXT_TAGS], "NAME_GROUP")
H.check("label", ns.L.ENUM_NAME_GROUP, "Name and raid group")
H.checkTrue("counts as a name", ns.Texts.NAME_TAGS.NAME_GROUP)

_G.ForeverUnitFramesDB = nil
M.FireEvent("PLAYER_LOGIN")
M.RunTimers()
local C = ns.Config
local title = ns.Frames.player.texts.title

M.units.player = { name = "Aria", level = 60, class = "WARLOCK", className = "Warlock", isPlayer = true,
    health = 5, healthMax = 10 }
C.Set("general", "showSurname", false)
C.Set("player", "titleText", "NAME_GROUP")
M.FireEvent("PLAYER_ENTERING_WORLD")
H.check("no raid: name only", title._text, "Aria")

M.units.player.raidIndex = 2
M.SetRaidRoster({ { name = "Bron", class = "WARRIOR", subgroup = 1 }, { name = "Aria", class = "WARLOCK", subgroup = 3 } })
H.check("raid: format", title._fmt, "%s %s")
H.check("raid: name", title._args[1], "Aria")
H.check("raid: group", title._args[2], "[3]")

M.raid[2].subgroup = 5
M.FireEvent("GROUP_ROSTER_UPDATE")
H.check("follows a group move", title._args[2], "[5]")

M.raid[2].subgroup = M.Secret(4)
M.FireEvent("GROUP_ROSTER_UPDATE")
H.check("unreadable: name only", title._text, "Aria")

M.units.player.raidIndex = nil
M.SetRaidRoster({})
H.check("left the raid: name only", title._text, "Aria")

