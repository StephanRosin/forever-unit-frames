-- Low mana on raid cells (Raid/CellLowMana.lua): the power strip of a mana
-- user turns red below the line, the opacity coming from the client's
-- curve, never from a compared share.
local M = H.M
local ns = H.LoadAddon()
local RC, Header, Cell, LowMana = ns.RaidConfig, ns.RaidHeader, ns.RaidCell, ns.RaidLowMana
M.units.player = { name = "Me", class = "PRIEST", isPlayer = true, health = 100, healthMax = 100 }
M.FireEvent("ADDON_LOADED", "ForeverUnitFrames")
M.FireEvent("PLAYER_LOGIN")
M.RunTimers()
RC.Set("r10", "powerStrip", "ALL")
M.SetRaidRoster({ { name = "Ann", class = "PRIEST", subgroup = 1 }, { name = "Bob", class = "WARRIOR", subgroup = 1 } })
M.RunTimers()

local ann, bob = Header.headers[1]:GetAttribute("child1"), Header.headers[1]:GetAttribute("child2")
local function update(cell) M.FireEvent("UNIT_POWER_UPDATE", cell.unit, "MANA") end

H.check("on by default", RC.Get("r10", "lowManaWarn"), true)
H.check("line at 20", RC.Get("r10", "lowManaBelow"), 20)
M.units[ann.unit].powerPercent = 0.5
update(ann)
H.check("half full: transparent", ann.raidLowMana.holder:GetAlpha(), 0)
M.units[ann.unit].powerPercent = 0.1
update(ann)
H.check("low: red", ann.raidLowMana.holder:GetAlpha(), 1)
H.checkTrue("over the strip", ann.raidLowMana.holder:IsShown())
H.checkTrue("pulsing", ann.raidLowMana.layer.fufPulse and ann.raidLowMana.layer.fufPulse:IsPlaying())

-- A warrior has no mana: his share would read 0.
M.units[bob.unit].powerPercent = 0
update(bob)
H.check("no mana user: nothing", bob.raidLowMana.holder:IsShown(), false)

-- The line moves with the setting.
RC.Set("r10", "lowManaBelow", 5)
update(ann)
H.check("below 5 only: not yet", ann.raidLowMana.holder:GetAlpha(), 0)
RC.Set("r10", "lowManaBelow", 20)
RC.Set("r10", "lowManaWarn", false)
update(ann)
H.check("off", ann.raidLowMana.holder:IsShown(), false)
RC.Set("r10", "lowManaWarn", true)
RC.Set("r10", "powerStrip", "OFF")
update(ann)
H.check("no strip: nothing", ann.raidLowMana.holder:IsShown(), false)
RC.Set("r10", "powerStrip", "ALL")

-- Test mode: the paladin is low.
ns.RaidTestMode.Set(true)
M.RunTimers()
H.checkTrue("test mode: the paladin", Cell.fakes[6].raidLowMana.holder:IsShown())
H.check("test mode: the priest is fine", Cell.fakes[2].raidLowMana.holder:IsShown(), false)
ns.RaidTestMode.Set(false)
H.check("no errors", #M.errors, 0)
