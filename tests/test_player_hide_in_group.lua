-- The player frame hidden in a party or raid (playerHideInGroup): the
-- game's visibility driver "[group] hide; show" instead of the unit watch,
-- so it holds in combat too. Off: the unit watch as before. Test mode shows
-- it while on and gives the driver back after.
local M = H.M
local ns = H.LoadAddon()
local C = ns.Config
C.Use({})
M.units.player = { name = "Me", level = 60, health = 5, healthMax = 10 }
M.units.party1 = { name = "Ann", friend = true, health = 5, healthMax = 10 }
ns.Single.CreateAll()
local p = ns.Frames.player

H.checkTrue("off: unit watch", p._unitWatch)
H.check("off: no driver", M.drivers[p], nil)

C.Set("player", "playerHideInGroup", true)
H.check("on: no unit watch", p._unitWatch, nil)
H.check("on: the group driver", M.drivers[p], "[group] hide; show")
H.checkTrue("on, solo: shown", p:IsShown())
M.SetGroup({ "party1" })
H.check("on, in a party: hidden", p:IsShown(), false)
M.SetGroup({})
H.checkTrue("on, solo again: shown", p:IsShown())
M.SetGroup({ "party1" })

H.checkTrue("test mode on", ns.TestMode.Set(true))
H.checkTrue("test mode: shown in a party", p:IsShown())
H.check("test mode: no driver", M.drivers[p], nil)
ns.TestMode.Set(false)
H.check("test mode off: driver back", M.drivers[p], "[group] hide; show")
H.check("test mode off: hidden again", p:IsShown(), false)

C.Set("player", "playerHideInGroup", false)
H.check("off again: no driver", M.drivers[p], nil)
H.checkTrue("off again: unit watch", p._unitWatch)

-- Other frames never take the driver.
H.check("target: no driver", M.drivers[ns.Frames.target], nil)
H.check("no errors", #M.errors, 0)

-- The focus frame (GitHub #3): hidden while the focus is in the group.
do
    local focus = ns.Frames.focus
    H.checkTrue("focus: a unit watch by default", focus._unitWatch)
    ns.Config.Set("focus", "focusHideInGroup", true)
    H.check("focus: no unit watch", focus._unitWatch, nil)
    H.check("no focus: hidden", focus:IsShown(), false)
    local tank = M.units.party1
    local foe = { name = "Foe", hostile = true, health = 1, healthMax = 1 }
    local outside = { name = "Friend", friend = true, health = 1, healthMax = 1 }
    local function checkFocus(label, unit, shown)
        M.units.focus = unit
        M.EvaluateDrivers()
        H.check(label, focus:IsShown(), shown)
    end

    -- GitHub #11: the same tank matches [@focus,party] before a pull
    -- and neither party nor raid during it.
    M.focusGroupUnknown = true
    checkFocus("party tank", tank, false)
    M.SetCombat(true)
    checkFocus("tank on pull", tank, false)
    checkFocus("switch to enemy", foe, true)
    checkFocus("back to tank", tank, false)
    checkFocus("clear focus", nil, false)
    checkFocus("refocus tank", tank, false)
    checkFocus("enemy again", foe, true)
    M.SetCombat(false)
    checkFocus("enemy after combat", foe, true)
    checkFocus("friendly outside the party", outside, true)
    M.SetCombat(true)
    checkFocus("outside friend stays visible", outside, true)
    M.focusGroupUnknown = false
    checkFocus("known member in combat", tank, false)
    M.SetGroup({})
    checkFocus("leave the party in combat", tank, true)
    M.SetCombat(false)
    M.SetGroup({ "party1" })
    checkFocus("no focus before pull", nil, false)
    M.focusGroupUnknown = true
    M.SetCombat(true)
    checkFocus("no previous membership: show a new focus", outside, true)
    M.SetCombat(false)
    checkFocus("member after combat", tank, false)

    M.SetRaid(true)
    M.SetCombat(true)
    checkFocus("raid tank on pull", tank, false)
    checkFocus("friendly switch is ambiguous until combat ends", outside, false)
    M.SetCombat(false)
    checkFocus("recheck on leaving combat", outside, true)
    checkFocus("raid tank again", tank, false)
    M.SetGroup({})
    M.SetRaid(false)
    checkFocus("solo", tank, true)

    M.SetGroup({ "party1" })
    ns.TestMode.Set(true)
    checkFocus("preview overrides the driver", tank, true)
    ns.TestMode.Set(false)
    H.check("end preview reapplies the same state", focus:IsShown(), false)
    ns.Config.Set("focus", "focusHideInGroup", false)
    H.checkTrue("focus: back to the unit watch", focus._unitWatch)
    H.check("focus: no visibility driver", M.drivers[focus], nil)
    focus:Show()
    checkFocus("disabled driver leaves frame alone", nil, true)
    H.check("focus: no errors", #M.errors, 0)
end
