-- Raid cells show an incoming resurrection at a point of their own
-- (Raid/Cell.lua, Elements/GroupIcons.lua), switched per raid size.
local M = H.M
local ns = H.LoadAddon()
local RC, Header, Cell = ns.RaidConfig, ns.RaidHeader, ns.RaidCell
M.units.player = { name = "Me", class = "PRIEST", className = "Priest", isPlayer = true, level = 60,
    health = 100, healthMax = 100 }
M.FireEvent("ADDON_LOADED", "ForeverUnitFrames")
M.FireEvent("PLAYER_LOGIN")
M.RunTimers()

local rez = {}
_G.UnitHasIncomingResurrection = function(unit) return rez[unit] == true end

M.SetRaidRoster({ { name = "Ann", class = "PRIEST", subgroup = 1 }, { name = "Bob", class = "MAGE", subgroup = 1 } })
M.RunTimers()
local cell = Header.headers[1]:GetAttribute("child2")
local g, unit = cell.groupIcons, cell.unit

H.check("off while none comes", g.rez:IsShown(), false)
rez[unit] = true
M.FireEvent("INCOMING_RESURRECT_CHANGED", unit)
H.check("shown", g.rez:IsShown(), true)
H.check("at its own point", (g.rez:GetPoint(1)), "CENTER")

local scope = ns.Raid.Scope(Cell.Size())
RC.Set(scope, "resurrectIcon", false)
M.FireEvent("INCOMING_RESURRECT_CHANGED", unit)
H.check("switched off", g.rez:IsShown(), false)
RC.Set(scope, "resurrectIcon", true)
RC.Set(scope, "resurrectIconPoint", "TOP")
M.FireEvent("INCOMING_RESURRECT_CHANGED", unit)
H.check("moved", (g.rez:GetPoint(1)), "TOP")

-- Test mode: the dead member is being resurrected.
ns.RaidTestMode.Set(true)
M.RunTimers()
H.checkTrue("test mode sample", Cell.fakes[3].groupIcons.rez:IsShown())
ns.RaidTestMode.Set(false)
