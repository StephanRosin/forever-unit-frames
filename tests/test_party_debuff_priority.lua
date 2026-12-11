-- Boss debuffs and crowd control first on the party's debuffs
-- (debuffsPriority, Elements/AuraContainers.lua): two groups lead the
-- container, the rest leaves both out; off, every filter is as before.
local M = H.M
local ns = H.LoadAddon()
M.FireEvent("PLAYER_LOGIN")
M.RunTimers()
local S, C, AC = ns.Settings, ns.Config, ns.AuraContainers

H.checkTrue("party only", S.AppliesTo(S.Get("debuffsPriority"), "party"))
H.check("not the player", S.AppliesTo(S.Get("debuffsPriority"), "player"), false)
H.check("not the pets", S.AppliesTo(S.Get("debuffsPriority"), "partypet"), false)
C.Use({})
H.check("on by default", C.Get("party", "debuffsPriority"), true)

M.units.party1 = { name = "Ann", health = 5, healthMax = 10 }
M.SetGroup({ "party1" })
local b = ns.Party.buttons[1]
H.checkTrue("containers", AC.Ensure(b))
local c = b.auraContainers.debuffs.container
local g = c._groups

-- On: boss first, then crowd control, then the rest without either.
H.check("boss group on", g.boss.enabled, true)
H.check("boss: any harmful", g.boss.filter, "HARMFUL")
H.check("boss: boss auras only", g.boss.candidateFilters.isBossAura, true)
H.check("boss: at most two", g.boss.max, 2)
H.check("cc group on", g.cc.enabled, true)
H.check("cc: crowd control", g.cc.filter, "HARMFUL|CROWD_CONTROL")
H.check("cc: no boss aura", g.cc.candidateFilters.isBossAura, false)
H.check("cc: at most one", g.cc.max, 1)
H.check("rest: no crowd control", g.other.filter, "HARMFUL|!CROWD_CONTROL")
H.check("rest: no boss aura", g.other.candidateFilters.isBossAura, false)
-- The client orders groups by when they were added (no layoutIndex):
-- boss, crowd control, then yours and the rest.
H.check("boss and cc lead", table.concat(c._groupOrder, ","), "boss,cc,own,other,allowed")

-- Off: the groups are off and the rest's filters as they always were.
C.Set("party", "debuffsPriority", false)
H.check("off: boss off", g.boss.enabled, false)
H.check("off: cc off", g.cc.enabled, false)
H.check("off: rest as before", g.other.filter, "HARMFUL")
H.check("off: no boss exclusion", g.other.candidateFilters, nil)
C.Set("party", "debuffsPriority", true)

-- The player's debuffs never get the groups.
H.checkTrue("player containers", AC.Ensure(ns.Frames.player))
local pc = ns.Frames.player.auraContainers.debuffs.container
H.check("player: no boss group", pc._groups.boss, nil)
H.check("player: plain filter", pc._groups.other.filter, "HARMFUL")

-- Test mode puts a boss debuff and a stun in front, the boss gold-bordered.
H.check("samples lead with the boss", ns.Auras.SAMPLES.priority[1].boss, true)
H.check("then the stun", ns.Auras.SAMPLES.priority[2].cc, true)
H.check("no error", #M.errors, 0)
