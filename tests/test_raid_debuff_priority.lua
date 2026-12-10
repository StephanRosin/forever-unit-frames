-- The debuff row's order (Raid/CellAuras.lua, debuffRowMode): boss
-- debuffs, then crowd control, then the rest; only the first two; or every
-- debuff as before 0.83.
local M = H.M
local ns = H.LoadAddon()
local RC, Header, CellAuras = ns.RaidConfig, ns.RaidHeader, ns.RaidAuras
M.units.player = { name = "Me", class = "PRIEST", isPlayer = true, health = 100, healthMax = 100 }
M.FireEvent("ADDON_LOADED", "ForeverUnitFrames")
M.FireEvent("PLAYER_LOGIN")
M.RunTimers()
M.SetRaidRoster({ { name = "Ann", class = "PRIEST", subgroup = 1 } })
M.RunTimers()

local cell = Header.headers[1]:GetAttribute("child1")
local c = cell.raidAuras.container
local BOSS, STUN, CURSE, SOUL = 101, 102, 103, 104
M.units[cell.unit].auras = {
    { spellId = CURSE, isHelpful = false, duration = 60 },
    { spellId = STUN, isHelpful = false, duration = 5, crowdControl = true },
    { spellId = SOUL, isHelpful = false, duration = 15, mine = true },
    { spellId = BOSS, isHelpful = false, duration = 30, isBossAura = true },
}
local function shows(key) return table.concat(M.AuraContainerShows(c, key), ",") end

H.check("default: boss and crowd control first", RC.Get("r10", "debuffRowMode"), "PRIORITY")
RC.Set("r10", "debuffRow", true)
local boss, cc, rest = c._groups.debuffsBoss, c._groups.debuffsCC, c._groups[CellAuras.ROW_GROUP]
H.check("boss group first", boss.layout.layoutIndex, 1)
H.check("no wider than the cell", c._flow.lineSize, RC.Get("r10", "cellWidth") - 2)
H.check("groups a pixel apart", boss.layout.groupSpacing, 1)
H.check("crowd control second", cc.layout.layoutIndex, 2)
H.check("the rest last", rest.layout.layoutIndex, 3)
H.check("boss: only boss debuffs", shows("debuffsBoss"), tostring(BOSS))
H.check("crowd control: the stun", shows("debuffsCC"), tostring(STUN))
-- Your own debuffs stay (Weakened Soul on a priest's target).
H.check("rest: the others, your own too", shows(CellAuras.ROW_GROUP), CURSE .. "," .. SOUL)
H.check("boss: two at most", boss.max, CellAuras.ROW_BOSS_MAX)
H.check("crowd control: one at most", cc.max, CellAuras.ROW_CC_MAX)
H.check("boss buttons: a gold border, no dispel colour", c._groups.debuffsBoss and
    (cell.raidAuras.rows.debuffsBoss[1].casterBorder == CellAuras.BOSS_BORDER), true)
H.check("boss buttons: no dispel texture", #(cell.raidAuras.rows.debuffsBoss[1]._dispelTextures or {}), 0)

RC.Set("r10", "debuffRowMode", "IMPORTANT")
H.check("important: boss on", boss.enabled, true)
H.check("important: crowd control on", cc.enabled, true)
H.check("important: no rest", rest.enabled, false)

RC.Set("r10", "debuffRowMode", "ALL")
H.check("all: boss off", boss.enabled, false)
H.check("all: crowd control off", cc.enabled, false)
H.check("all: every debuff, one group", rest.filter, "HARMFUL")
H.check("all: no candidate filter", rest.candidateFilters, nil)
H.check("all: in the unit's order, three", shows(CellAuras.ROW_GROUP), CURSE .. "," .. STUN .. "," .. SOUL)

RC.Set("r10", "debuffCount", 1)
RC.Set("r10", "debuffRowMode", "PRIORITY")
H.check("count 1 caps the boss group too", boss.max, 1)
H.check("row off: all three off", (function()
    RC.Set("r10", "debuffRow", false)
    return tostring(boss.enabled) .. tostring(cc.enabled) .. tostring(rest.enabled)
end)(), "falsefalsefalse")
H.check("no errors", #M.errors, 0)
