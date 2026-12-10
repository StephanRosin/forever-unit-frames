-- What the raid templates suggest (Raid/TemplateData.lua): a role
-- template from the specialization's role, else the assigned role, else
-- the class (secret answers skipped).
local M = H.M
local ns = H.LoadAddon()
M.units.player = { name = "Me", class = "PRIEST", health = 1, healthMax = 1 }
_G.ForeverUnitFramesDB = {}
M.FireEvent("PLAYER_LOGIN")
M.RunTimers()
local T, RC = ns.RaidTemplates, ns.RaidConfig

-- The class when nothing else says.
for class, want in pairs({ PRIEST = "healer", DRUID = "healer", PALADIN = "healer", SHAMAN = "healer",
    WARRIOR = "tank", MAGE = "dps", ROGUE = "dps", WARLOCK = "dps", HUNTER = "dps" }) do
    M.units.player.class = class
    H.check("class " .. class, T.SuggestRole(), want)
end
M.units.player.class = "PRIEST"
-- The assigned role wins over the class.
M.units.player.role = "DAMAGER"
H.check("assigned role", T.SuggestRole(), "dps")
-- The specialization's role wins over both.
M.specIndex, M.specs = 2, { [2] = { id = 258, name = "Shadow", role = "TANK", points = 31 } }
H.check("spec role", T.SuggestRole(), "tank")
-- A specialization without a point spent in it says nothing.
M.specs[2].points = 0
H.check("no points: the assigned role", T.SuggestRole(), "dps")
M.specs[2].points = M.Secret(31)
H.check("secret points: the spec's role still", T.SuggestRole(), "tank")
M.specs[2].points = 31
-- Secret answers count as none.
M.specSecret = true
H.check("secret spec role: the assigned role", T.SuggestRole(), "dps")
M.units.player.role = M.Secret("TANK")
H.check("secret assigned role: the class", T.SuggestRole(), "healer")
M.specSecret, M.specIndex, M.units.player.role = false, 0, nil
-- An unknown class: DPS.
M.units.player.class = M.Secret("PRIEST")
H.check("secret class", T.SuggestRole(), "dps")
M.units.player.class = "PRIEST"
