-- A battleground can be entered with only part of the instance roster
-- ready. Model the data catching up without another header event.
local M = H.M
local ns = H.LoadShipped()
local Header, RC = ns.RaidHeader, ns.RaidConfig
M.units.player = { name = "Me", class = "PRIEST", health = 100, healthMax = 100 }
M.FireEvent("ADDON_LOADED", "ForeverUnitFrames")
M.FireEvent("PLAYER_LOGIN")
M.RunTimers()
RC.Set("r20", "debuffRow", true)
RC.Set("r20", "dispelTint", true)
RC.Set("r20", "dispelBorder", true)
RC.Set("r20", "dispelPulse", true)
RC.Set("r40", "debuffRow", true)

local function roster(n)
    local members = {}
    for i = 1, n do
        members[i] = { name = "Member" .. i, subgroup = math.ceil(i / 5), class = "MAGE",
            unit = { guid = "guid-" .. i, auras = { { isHelpful = false, spellId = 500 + i } } } }
    end
    return members
end

-- Publish the roster without notifying the headers again.
local function finishRoster(n)
    M.raid = roster(n)
    M.raidMembers = n
    for i, member in ipairs(M.raid) do
        local data = member.unit
        data.name, data.class, data.health, data.healthMax = member.name, member.class, 100, 100
        M.units["raid" .. i] = data
    end
end

-- Arathi Basin: three members in two groups under a single 10-player
-- header at first. The full 15 arrive while aura buttons are locked.
RC.Set("r10", "groupBy", "NONE")
M.instance = { type = "pvp", maxPlayers = 15 }
local early = roster(3)
early[1].subgroup, early[3].subgroup = 2, 2
M.SetRaidRoster(early)
M.FireEvent("PLAYER_ENTERING_WORLD")
M.FireEvent("LOADING_SCREEN_DISABLED")
M.RunTimers(0)
H.check("initial group filter", Header.headers[1]:GetAttribute("groupFilter"), "1,2")
H.check("initial members", Header.Count(1), 3)
finishRoster(15)
M.aurasSecret = true
M.RunTimers()
H.check("late roster: active profile", ns.RaidSize.Current(), 20)
H.check("late roster: second group", Header.Count(2), 5)
H.check("late roster: third group", Header.Count(3), 5)
local first = Header.headers[1]:GetAttribute("child1").raidAuras.container
H.check("late roster: row of the active profile", first._groups.debuffs and first._groups.debuffs.enabled, true)
-- New slots can start the pulse before the lock. The existing slots
-- must not lose their debuffs if a later change has to wait.
local last = Header.headers[3]:GetAttribute("child5").raidAuras.container
H.check("restricted entry: all members", Header.VisibleMembers(), 15)
H.checkTrue("restricted entry: tint initialised", last._slots.tint.frame.tint.fufPulse)
H.check("restricted entry: last unit", last:GetUnit(), "raid15")
H.check("restricted entry: last debuff", M.AuraContainerShows(last, "debuffs")[1], 515)
H.check("restricted entry: no Lua errors", #M.errors, 0)
M.aurasSecret = false
M.FireEvent("ADDON_RESTRICTION_STATE_CHANGED", Enum.AddOnRestrictionType.Map, Enum.AddOnRestrictionState.Inactive)
M.RunTimers()
H.checkTrue("unlocked: tint pulses", last._slots.tint.frame.tint.fufPulse:IsPlaying())
RC.Set("r10", "groupBy", "GROUP")

-- Same profile before and after loading. Blizzard's headers skip
-- members without names even if the count is already correct.
local partial = roster(15)
for i = 6, 15 do partial[i].name = nil end
M.SetRaidRoster(partial)
M.RunTimers()
H.check("names pending: first group only", Header.Count(2), 0)
M.FireEvent("LOADING_SCREEN_DISABLED")
finishRoster(15)
M.RunTimers()
H.check("late names: second group", Header.Count(2), 5)
H.check("late names: third group", Header.Count(3), 5)

-- A normal roster must not pay for repeated layout changes.
M.SetRaidRoster(roster(15))
M.RunTimers()
local updates = M.headerUpdates
M.FireEvent("LOADING_SCREEN_DISABLED")
M.RunTimers()
H.check("complete: no relayout", M.headerUpdates, updates)

-- Groups moved to own panels count too. Duplicates should count once.
RC.Set("r20", "panel2Show", true)
RC.Set("r20", "panel2Blocks", "2")
RC.Set("r20", "panel3Show", true)
RC.Set("r20", "panel3GroupBy", "CLASS")
RC.Set("r20", "panel3Blocks", "MAGE")
M.RunTimers()
updates = M.headerUpdates
M.FireEvent("PLAYER_ENTERING_WORLD")
M.RunTimers()
H.check("own panels: no relayout", M.headerUpdates, updates)
H.check("own panels: distinct raid members", Header.VisibleMembers(), 15)
RC.Set("r20", "panel2Show", false)
RC.Set("r20", "panel3Show", false)
RC.Set("general", "sizeMode", "10")
M.RunTimers()
updates = M.headerUpdates
M.FireEvent("LOADING_SCREEN_DISABLED")
M.RunTimers()
H.check("fixed profile stays fixed", ns.RaidSize.Current(), 10)
H.check("fixed: no relayout", M.headerUpdates, updates)
RC.Set("general", "sizeMode", "AUTO")
M.RunTimers()

-- A queued check must not touch the next zone.
M.FireEvent("LOADING_SCREEN_DISABLED")
M.instance = { type = "none", maxPlayers = 0 }
M.FireEvent("PLAYER_ENTERING_WORLD")
finishRoster(40)
M.RunTimers()
H.check("left battleground: old timers dropped", ns.RaidSize.Current(), 20)
M.instance = { type = "pvp", maxPlayers = 40 }
M.SetRaidRoster(roster(15))
M.RunTimers()

-- Protected changes wait for combat to end, even when all the
-- checks fire during combat.
M.SetCombat(true)
M.FireEvent("LOADING_SCREEN_DISABLED")
finishRoster(40)
M.RunTimers()
H.check("combat: no protected changes", #Header.blocks, 4)
M.SetCombat(false)
M.RunTimers()
H.check("after combat: 40-player profile", ns.RaidSize.Current(), 40)
H.check("after combat: last group", Header.Count(8), 5)
H.check("after combat: containers ready", Header.headers[8]:GetAttribute("child5").raidAuras.container:GetUnit(), "raid40")
H.check("nothing blocked", #M.blocked, 0)

-- A secure header can assign a token before UnitExists. The aura
-- container must follow it even if no further roster event arrives.
M.SetRaidRoster(roster(15))
M.RunTimers()
local b = Header.headers[2]:GetAttribute("child1")
local c = b.raidAuras.container
local exists = UnitExists
_G.UnitExists = function(unit) return unit ~= "raid6" and exists(unit) end
ns.RaidCell.OnUnitChanged(b, nil)
ns.RaidCell.OnUnitChanged(b, "raid6")
_G.UnitExists = exists
H.check("late unit: aura events follow the secure token", c:GetUnit(), "raid6")
H.check("late unit: ordinary debuff reaches the row", M.AuraContainerShows(c, "debuffs")[1], 506)
M.chat = {}
SlashCmdList.FOREVERUNITFRAMES("raiddebug")
local report = table.concat(M.chat, " ")
H.checkTrue("debug: coverage", report:find("visible=15/15", 1, true))
H.checkTrue("debug: live settings", report:find("profile=20 row=PRIORITY", 1, true))
H.checkTrue("debug: aura assignments", report:find("bound=15/15", 1, true))
H.checkTrue("debug: live rows", report:find("rows=15", 1, true))
H.check("debug: no names", report:find("Member1", 1, true), nil)
ns.RaidCell.OnUnitChanged(b, nil)
H.check("vacated: unbound", c:GetUnit(), "none")
H.check("no errors", #M.errors, 0)

-- Enter from the five-player raid view. The instance roster takes
-- over from the party only after the loading screen.
M.SetRaidRoster({})
RC.Set("general", "showInParty", true)
M.SetGroup({ "party1" })
M.RunTimers()
H.check("before entry: party layout", #Header.blocks, 1)
M.FireEvent("ZONE_CHANGED_NEW_AREA")
M.RunTimers(0)
M.SetRaid(true)
finishRoster(10)
M.RunTimers()
H.check("late instance raid: two groups", #Header.blocks, 2)
H.check("late instance raid: every member", Header.VisibleMembers(), 10)
H.check("late instance raid: second group bound", Header.headers[2]:GetAttribute("child5").raidAuras.container:GetUnit(), "raid10")
H.check("no errors during the transition", #M.errors, 0)
