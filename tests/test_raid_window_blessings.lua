-- The Buffs tab for a paladin (Raid/Options/Schema.lua, Window.lua): a
-- blessing per class, and under the classes that play more than one role
-- a row per role, indented, "Same as class" until chosen (GitHub #8).
local M = H.M
local ns = H.LoadAddon()
M.units.player = { name = "Me", class = "PALADIN", className = "Paladin", health = 1, healthMax = 1 }
M.known[19740] = true
M.FireEvent("PLAYER_LOGIN")
M.RunTimers()
local RO, RC, L = ns.RaidOptions, ns.RaidConfig, ns.L

local function rowFor(key)
    for _, row in ipairs(RO.rows) do
        if row.key == key then return row end
    end
end
local function enabled(key) return rowFor(key).enabledState end
RO.Open(10, "buffs")
H.check("paladin: blessings", enabled("buffBlessings"), true)
H.check("paladin: each class", enabled("blessingWARRIOR"), true)
local tank = rowFor("blessingRoleDRUIDTANK")
H.checkTrue("a druid's tank row", tank ~= nil)
H.check("indented", select(4, tank:GetPoint(1)), RO.ROLE_INDENT)
H.check("the class row is not", select(4, rowFor("blessingDRUID"):GetPoint(1)), 0)
H.check("named by its role", ns.RaidSchema.Label("blessingRoleDRUIDCAT"), L.RAID_BLESSING_ROLE_DRUID_CAT)
H.check("hint: how it is told", ns.RaidSchema.Hint("blessingRoleDRUIDTANK"), L.RAID_BLESSING_ROLE_HINT_DRUID_TANK)
H.check("same as class by default", RC.Get("general", "blessingRolePALADINTANK"), "CLASS")
H.check("no role rows for a mage", rowFor("blessingRoleMAGEDPS"), nil)
-- The row follows the order: right under its class.
local order = {}
for i, row in ipairs(RO.rows) do order[row.key or i] = i end
H.check("tank right under the druid", order.blessingRoleDRUIDTANK, order.blessingDRUID + 1)
RC.Set("general", "buffBlessings", false)
H.check("blessings off: the classes grey", enabled("blessingWARRIOR"), false)
H.check("blessings off: the roles grey", enabled("blessingRoleDRUIDTANK"), false)
