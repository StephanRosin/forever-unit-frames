-- Your HoTs still to come on raid cells (Raid/CellHots.lua): learned out of
-- combat from your own aura, recorded per cast, shrinking per tick.
local M = H.M
local ns = H.LoadAddon()
local RC, Header, Hots = ns.RaidConfig, ns.RaidHeader, ns.RaidHots
M.units.player = { name = "Me", class = "PRIEST", isPlayer = true, health = 100, healthMax = 100 }
M.FireEvent("ADDON_LOADED", "ForeverUnitFrames")
M.FireEvent("PLAYER_LOGIN")
M.RunTimers()
M.SetRaidRoster({ { name = "Ann", class = "WARRIOR", subgroup = 1 }, { name = "Bob", class = "MAGE", subgroup = 1 },
    { name = "Me", class = "PRIEST", subgroup = 1 } })
M.RunTimers()
M.FireEvent("PLAYER_ENTERING_WORLD")
M.Tick(10)

local ann, bob = Header.headers[1]:GetAttribute("child1"), Header.headers[1]:GetAttribute("child2")
local me = Header.headers[1]:GetAttribute("child3")
M.units[ann.unit].healthMax = 1000
M.units[ann.unit].health = 500
H.check("on by default", RC.Get("r10", "hotPrediction"), true)
H.checkTrue("a segment on the cell", ann.raidHots)

-- A cast: sent with the mouse over Ann's cell, then succeeded.
local function cast(cell, id, guid, name)
    if cell then cell._mouseOver = true end
    M.FireEvent("UNIT_SPELLCAST_SENT", "player", name or "", guid, id)
    if cell then cell._mouseOver = false end
    M.FireEvent("UNIT_SPELLCAST_SUCCEEDED", "player", guid, id)
end

-- First cast out of combat: nothing known yet, then learned from the aura.
cast(ann, 6074, "g1")
H.check("unknown rank: nothing yet", ann.raidHots:IsShown(), false)
M.units[ann.unit].auras = { { auraInstanceID = 5, name = "Renew", spellId = 6074, isHelpful = true, mine = true,
    duration = 15, expirationTime = M.now + 15, points = { 40 } } }
M.RunTimers()
H.check("learned: 5 ticks of 40", Hots.Remaining(ann.unit, M.now), 200)
H.checkTrue("shown", ann.raidHots:IsShown())
H.check("on health's scale", select(2, ann.raidHots:GetMinMaxValues()), 1000)
H.check("value", ann.raidHots:GetValue(), 200)

-- Ticks pass: the segment shrinks; it ends with the HoT.
M.Tick(3.1)
H.check("a tick later", Hots.Remaining(ann.unit, M.now), 160)
H.check("the segment follows the tick", ann.raidHots:GetValue(), 160)
M.Tick(12)
H.check("over", Hots.Remaining(ann.unit, M.now), 0)
H.check("hidden", ann.raidHots:IsShown(), false)

-- In combat: the learned amount, aura unreadable; target by name.
M.combat = true
cast(nil, 6074, "g2", "Bob")
H.check("by the sent name", Hots.Remaining(bob.unit, M.now), 200)
-- Not one of ours (no cell, unknown name): nothing.
cast(nil, 6074, "g3", "Stranger")
H.check("a stranger: nothing on Ann", Hots.Remaining(ann.unit, M.now), 0)
-- Not a HoT: nothing.
cast(ann, 2050, "g4")
H.check("a direct heal: nothing", Hots.Remaining(ann.unit, M.now), 0)
-- The cast's own target wins over the cell under the mouse.
cast(ann, 6074, "g7", "Bob")
H.check("named Bob, mouse on Ann: Bob", Hots.Remaining(bob.unit, M.now), 200)
H.check("named Bob, mouse on Ann: not Ann", Hots.Remaining(ann.unit, M.now), 0)
-- Yourself in a raid: your raid token, as your cell shows.
cast(nil, 6074, "g8", "Me")
H.check("yourself: on your cell's unit", Hots.Remaining(me.unit, M.now), 200)
H.check("yourself: not on player", Hots.Remaining("player", M.now), 0)
-- A death ends it.
M.units[bob.unit].dead = true
M.FireEvent("UNIT_HEALTH", bob.unit)
H.check("dead: gone", Hots.Remaining(bob.unit, M.now), 0)
M.units[bob.unit].dead = false
M.combat = false
-- Combat ends: the HoTs stay with their people.
M.FireEvent("PLAYER_REGEN_ENABLED")
H.checkTrue("after combat: still on your cell", Hots.Remaining(me.unit, M.now) > 0)

-- Off: hidden.
cast(ann, 6074, "g5")
H.checkTrue("on again", ann.raidHots:IsShown())
RC.Set("r10", "hotPrediction", false)
H.check("off: hidden", ann.raidHots:IsShown(), false)
RC.Set("r10", "hotPrediction", true)

-- The tooltip's numbers, any order, the period telling which is which.
H.check("tick from text", Hots.TickFromLines({ { leftText = "Heals 1,234 damage every 3 sec." } }, 3), 1234)
H.check("period first", Hots.TickFromLines({ { leftText = "Alle 3 Sek. 40 Punkte" } }, 3), 40)
H.check("no period: nothing", Hots.TickFromLines({ { leftText = "15 sec 40" } }, 3), nil)

-- New gear forgets the amounts.
M.FireEvent("PLAYER_EQUIPMENT_CHANGED", 5, true)
local learned = ForeverUnitFramesDB.raidHotAmounts[ns.RaidProfiles.CharKey()]
H.check("after new gear: forgotten", next(learned), nil)
