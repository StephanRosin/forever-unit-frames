-- A druid keeps a mana pool in animal forms. The warning belongs to
-- the visible mana bar, including the five-player raid view.
local M = H.M
local ns = H.LoadAddon()
M.units.player = { name = "Me", class = "PRIEST", isPlayer = true, health = 100, healthMax = 100 }
M.FireEvent("ADDON_LOADED", "ForeverUnitFrames")
M.FireEvent("PLAYER_LOGIN")
M.RunTimers()
local druid = { name = "Ann", class = "DRUID", isPlayer = true, health = 100, healthMax = 100,
    powerType = 0, powerPercent = M.Secret(0.1) }
M.units.party1 = druid
M.SetGroup({ "party1" })
M.RunTimers()

local function checkForms(frame)
    local lm = frame.raidLowMana
    M.SetCombat(true)
    for _, form in ipairs({ { 3, "ENERGY" }, { 1, "RAGE" } }) do
        local power, token = unpack(form)
        H.checkTrue("low mana shown", lm.holder:IsShown())
        H.check("low mana red", lm.holder:GetAlpha(), 1)
        druid.powerType = power
        M.FireEvent("UNIT_DISPLAYPOWER", "party1")
        H.check(token .. ": hidden on shift", lm.holder:IsShown(), false)
        H.check(token .. ": pulse stopped", lm.layer.fufPulse:IsPlaying(), false)
        M.FireEvent("UNIT_POWER_UPDATE", "party1", token)
        M.FireEvent("UNIT_POWER_UPDATE", "party1", "MANA")
        H.check(token .. ": hidden after mana update", lm.holder:IsShown(), false)
        druid.powerType = 0
        M.FireEvent("UNIT_DISPLAYPOWER", "party1")
        H.checkTrue("back to mana: pulse resumes", lm.layer.fufPulse:IsPlaying())
    end
    M.SetCombat(false)
end

checkForms(ns.Party.buttons[1])
ns.RaidConfig.Set("r5", "powerStrip", "ALL")
ns.RaidConfig.Set("general", "showInParty", true)
M.RunTimers()
local partyCell
for _, cell in ipairs(ns.RaidCell.buttons) do
    if cell.unit == "party1" then partyCell = cell break end
end
checkForms(assert(partyCell, "party member in raid view"))

-- The raid itself still tracks a druid's mana pool in cat form.
ns.RaidConfig.Set("r10", "powerStrip", "ALL")
druid.powerType = 3
M.SetRaidRoster({ { name = druid.name, class = druid.class, subgroup = 1, unit = druid } })
M.RunTimers()
local raid = ns.RaidHeader.headers[1]:GetAttribute("child1")
H.checkTrue("raid: low mana still shown", raid.raidLowMana.holder:IsShown())
H.check("nothing blocked", #M.blocked, 0)
H.check("no errors", #M.errors, 0)
