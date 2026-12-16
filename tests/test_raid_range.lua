-- The shipped profile measures friends in yards. Exercise live raid
-- buttons, including the two polling turns of a full raid.
local M = H.M
local ns = H.LoadShipped()
M.units.player = { name = "Me", class = "PRIEST", className = "Priest", isPlayer = true,
    level = 60, health = 100, healthMax = 100 }
M.known[2050] = true
M.FireEvent("ADDON_LOADED", "ForeverUnitFrames")
M.FireEvent("PLAYER_LOGIN")
M.RunTimers()

local function raid(size)
    local roster = {}
    for i = 1, size do
        roster[i] = { name = "Member" .. i, class = "MAGE", subgroup = math.ceil(i / 5),
            unit = { friend = true, guid = "Player-1-" .. i, inRange = true } }
    end
    M.SetRaidRoster(roster)
    M.RunTimers()
    H.check("active raid size", ns.RaidSize.Current(), size)
end

local function cell(i)
    return ns.RaidHeader.headers[math.ceil(i / 5)]:GetAttribute("child" .. ((i - 1) % 5 + 1))
end

raid(10)
H.check("shipped friendly mode", ns.Config.Get("general", "rangeFriendlyMode"), "YARDS")
local near = M.units.raid2
near.visible, near.distance, near.distanceChecked = false, 2, true
M.Tick(0.25)
H.check("10: measured neighbour despite visibility", cell(2):GetAlpha(), 1)
near.distanceChecked = false
M.combat = true
M.Tick(0.25)
H.check("10: checked group range despite visibility", cell(2):GetAlpha(), 1)
near.rangeChecked = false
M.Tick(0.25)
H.check("10: out of sight with no measurement", cell(2):GetAlpha(), 0.4)
M.SetCombat(false)
ns.Config.Set("general", "rangeFriendlyMode", "OFF")
H.check("10: off even out of sight", cell(2):GetAlpha(), 1)
ns.Config.Set("general", "rangeFriendlyMode", "SPELL")
M.Tick(0.25)
H.check("10: healing spell reaches neighbour", cell(2):GetAlpha(), 1)
local checkSpell = C_Spell.IsSpellInRange
C_Spell.IsSpellInRange = function() return nil end
near.visible, near.distance, near.distanceChecked, near.rangeChecked = true, 43, true, true
M.Tick(0.25)
H.check("10: checked distance beyond the heal beats an in-range group flag", cell(2):GetAlpha(), 0.4)
near.distance = 40
M.Tick(0.25)
H.check("10: back at the heal boundary", cell(2):GetAlpha(), 1)
C_Spell.IsSpellInRange = checkSpell
near.distanceChecked = false
ns.Config.Set("general", "rangeFriendlyMode", "YARDS")

-- An item can reject the target even next to the player. It must not
-- override the client's checked group range at the default 40 yards.
near.visible, near.rangeChecked = true, true
local itemCheck = C_Item.IsItemInRange
C_Item.IsItemInRange = function() return false end
M.Tick(0.25)
H.check("10: group range over item", cell(2):GetAlpha(), 1)
C_Item.IsItemInRange = itemCheck

raid(40)
M.rangeSecret, M.combat = true, true
for i = 1, 40 do M.units["raid" .. i].inRange = false end
local function faded()
    local n = 0
    for i = 1, 40 do if cell(i):GetAlpha() < 1 then n = n + 1 end end
    return n
end
M.Tick(0.25)
H.check("40: half checked on first poll", faded(), 20)
M.Tick(0.25)
H.check("40: all checked after second poll", faded(), 40)
H.check("40: protected alpha", cell(40)._alphaSecret, true)
M.units.raid1.inRange = true
M.units.raid2.rangeChecked = false
M.units.raid3.rangeChecked, M.units.raid3.visible = false, false
M.Tick(0.25)
M.Tick(0.25)
H.check("40: back in range", cell(1):GetAlpha(), 1)
H.check("40: unchecked and visible", cell(2):GetAlpha(), 1)
H.check("40: unchecked and out of sight", cell(3):GetAlpha(), 0.4)
H.check("40: checked and far", cell(4):GetAlpha(), 0.4)
H.check("nothing blocked", #M.blocked, 0)
H.check("no errors", #M.errors, 0)
