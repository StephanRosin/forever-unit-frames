-- A blessing per role (GitHub #8): under a class, a role's own blessing
-- unless "Same as class"; the role from the group's marks, a bear's or a
-- cat's form, Righteous Fury, Shadowform. A class whose roles differ gets
-- single blessings only.
local M = H.M
local ns = H.LoadAddon()
local RC, Watch = ns.RaidConfig, ns.RaidBuffWatch
ns.Config.Use({})
ns.RaidProfiles.Attach({})
M.units.player = { name = "Tester", class = "PALADIN", className = "Paladin", isPlayer = true, auras = {} }
M.known[19740], M.known[19742], M.known[20217] = true, true, true

local function member(name, class, extra)
    local d = { name = name, class = class, className = class, isPlayer = true, health = 100, healthMax = 100,
        auras = {} }
    for k, v in pairs(extra or {}) do d[k] = v end
    return d
end
M.units.party1 = member("Bea", "DRUID", { powerType = 1 })                    -- bear
M.units.party2 = member("Hal", "DRUID", { role = "HEALER" })
M.units.party3 = member("Kat", "DRUID", { role = "DAMAGER", powerType = 3 })  -- cat
M.units.party4 = member("Sha", "PRIEST", { role = "HEALER" })
M.SetGroup({ "party1", "party2", "party3", "party4" })

local function member4(unit)
    for _, m in ipairs(Watch.Members()) do if m.unit == unit then return m end end
end
H.check("bear: tank", Watch.RoleOf(member4("party1")), "TANK")
H.check("marked healer", Watch.RoleOf(member4("party2")), "HEALER")
H.check("marked DPS in cat form: cat", Watch.RoleOf(member4("party3")), "CAT")
M.units.party3.powerType = 0
H.check("marked DPS in caster form: DPS", Watch.RoleOf(member4("party3")), "DPS")
M.units.party3.powerType = 3
H.check("priest healer", Watch.RoleOf(member4("party4")), "HEALER")
M.units.party4.auras = { { name = "Shadowform", spellId = 15473, isHelpful = true } }
H.check("shadowform: DPS before the mark", Watch.RoleOf(member4("party4")), "DPS")
M.units.party4.auras = {}
M.units.party4.class, M.units.party4.auras = "PALADIN", { { name = "Righteous Fury", spellId = 25780, isHelpful = true } }
H.check("righteous fury: tank", Watch.RoleOf(member4("party4")), "TANK")
M.units.party4.class, M.units.party4.auras = "PRIEST", {}
H.check("unmarked: no role", Watch.RoleOf({ class = "SHAMAN", unit = "party4" }), nil)

-- Nothing chosen: everyone the class's blessing, no split.
RC.Set("general", "blessingDRUID", "WISDOM")
H.check("same as class: no split", Watch.SplitClass("DRUID"), false)
H.check("bear gets the class's", Watch.BlessingOf(member4("party1")), "WISDOM")
-- The bear Kings, the cat Might.
RC.Set("general", "blessingRoleDRUIDTANK", "KINGS")
RC.Set("general", "blessingRoleDRUIDCAT", "MIGHT")
H.check("split", Watch.SplitClass("DRUID"), true)
H.check("bear: kings", Watch.BlessingOf(member4("party1")), "KINGS")
H.check("cat: might", Watch.BlessingOf(member4("party3")), "MIGHT")
H.check("healer: the class's", Watch.BlessingOf(member4("party2")), "WISDOM")
local kings = false
for _, e in ipairs(Watch.Watched()) do if e.id == "blessingKINGS" then kings = true end end
H.checkTrue("kings watched for a role alone", kings)
Watch.Scan()
local needs = {}
for _, st in ipairs(Watch.state.entries) do
    local units = {}
    for _, n in ipairs(st.needs) do units[#units + 1] = n.unit end
    table.sort(units)
    needs[st.entry.id] = table.concat(units, ",")
end
H.check("kings: the bear", needs.blessingKINGS, "party1")
H.check("might: the cat", needs.blessingMIGHT, "party3")
H.check("wisdom: the healers and you", needs.blessingWISDOM, "party2,party4,player")
-- A split class gets no greater blessing, even when many need it.
RC.Set("general", "buffGroupMin", 1)
M.known[25894] = true
M.bagItems[21177] = 20
M.units.party4.class = "DRUID"  -- two druid healers: the druids lead the count
local function wisdomCast()
    Watch.Scan()
    for _, st in ipairs(Watch.state.entries) do
        if st.entry.id == "blessingWISDOM" then return Watch.Best(st) end
    end
end
local cast = wisdomCast()
H.check("split druids: no greater wisdom for them", cast.groupForm and cast.group == "DRUID", false)
-- Not split: the greater blessing for the druids again.
RC.Set("general", "blessingRoleDRUIDTANK", "CLASS")
RC.Set("general", "blessingRoleDRUIDCAT", "CLASS")
M.units.party2.auras = {}
cast = wisdomCast()
H.check("same as class: greater wisdom", cast.groupForm and cast.group, "DRUID")
