-- Big raids (GitHub #7, Stephan: a 10 is no problem): from 20 on range
-- checks raid cells in turns, at 40 the castbar time text is thinned.
local M = H.M
local ns = H.LoadAddon()
M.units.player = { name = "Me", class = "PRIEST", className = "Priest", isPlayer = true, level = 60,
    health = 100, healthMax = 100 }
M.FireEvent("ADDON_LOADED", "ForeverUnitFrames")
M.FireEvent("PLAYER_LOGIN")
M.RunTimers()
local Size, Header = ns.RaidSize, ns.RaidHeader

local function raid(n)
    local members = {}
    for i = 1, n do
        members[i] = { name = "M" .. i, class = "MAGE", subgroup = math.floor((i - 1) / 5) + 1,
            unit = { guid = "Player-1-" .. i, inRange = true } }
    end
    M.SetRaidRoster(members)
    M.RunTimers()
end

-- The size test.
raid(5)
H.check("a 10: not at least 20", Size.AtLeast(20), false)
raid(15)
H.check("a 20: at least 20", Size.AtLeast(20), true)
H.check("a 20: not at least 40", Size.AtLeast(40), false)

-- Range: every raid cell checked in two turns in a 20.
local function faded(n)
    local count = 0
    for _, header in ipairs(Header.headers) do
        for i = 1, 5 do
            local cell = header:GetAttribute("child" .. i)
            if cell and cell.unit and cell:GetAlpha() < 1 then count = count + 1 end
        end
    end
    return count
end
M.Tick(0.25)
H.check("20: all in range", faded(), 0)
for i = 1, 15 do M.units["raid" .. i].inRange = false end
M.Tick(0.25)
local first = faded()
H.checkTrue("20: one turn fades some, not all", first > 0 and first < 15)
M.Tick(0.25)
H.check("20: the next turn the rest", faded(), 15)

raid(5)
M.Tick(0.25)
for i = 1, 5 do M.units["raid" .. i].inRange = false end
M.Tick(0.25)
H.check("10: all at once", faded(), 5)

-- Castbar: in a 40 the time text follows every 100 ms, the fill every frame.
local bar = ns.Frames.target.castbar
local function cast()
    M.units.target = { name = "Foe", health = 1, healthMax = 1,
        cast = { name = "Fireball", texture = 135812, startMs = M.now * 1000, endMs = M.now * 1000 + 3000 } }
    M.FireEvent("UNIT_SPELLCAST_START", "target", "cast-" .. M.now, 133)
end
raid(30)
H.check("a 40", Size.AtLeast(40), true)
cast()
H.check("40: time at the start", bar.time._args[1], 3)
M.Tick(0.05)
H.check("40: fill after 50 ms", bar:GetValue(), M.now * 1000)
H.check("40: time not yet", bar.time._args[1], 3)
M.Tick(0.06)
H.checkTrue("40: time after 110 ms", math.abs(bar.time._args[1] - 2.89) < 1e-6)

raid(15)
cast()
M.Tick(0.05)
H.checkTrue("20: time every frame", math.abs(bar.time._args[1] - 2.95) < 1e-6)
