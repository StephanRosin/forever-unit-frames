-- A raid layout refresh (Raid/Panel.lua) styles as many cells as fit in the
-- frame's time budget and the rest over the next frames: 40 cells at once
-- tripped "script ran too long". Sizes are set at once.
local M = H.M
local ns = H.LoadAddon()
local roster = {}
for i = 1, 20 do roster[i] = { name = "M" .. i, class = "PRIEST", subgroup = math.ceil(i / 5) } end
M.SetRaidRoster(roster)
M.FireEvent("ADDON_LOADED", "ForeverUnitFrames")
M.FireEvent("PLAYER_LOGIN")
M.RunTimers()
local P = ns.RaidHeader
local cells = #P.Cells()
H.checkTrue("cells", cells >= 20)

-- Each cell costs 10 ms on the clock.
local now = 0
_G.debugprofilestop = function() return now end
local styled = 0
local orig = ns.Single.StyleContent
ns.Single.StyleContent = function(frame)
    styled = styled + 1
    now = now + 10
    return orig(frame)
end
P.Refresh()
H.checkTrue("some at once", styled > 0)
H.checkTrue("not all at once", styled < cells)
M.RunTimers()
H.check("all after the next frames", styled, cells)

-- A newer refresh replaces an unfinished one.
styled = 0
P.Refresh()
local first = styled
P.Refresh()
M.RunTimers()
H.check("the older run stops", styled, first + cells)

-- Combat in between: the rest (all again) after it.
styled = 0
P.Refresh()
M.combat = true
M.RunTimers()
local before = styled
H.checkTrue("stopped in combat", before < cells)
M.combat = false
M.FireEvent("PLAYER_REGEN_ENABLED")
M.RunTimers()
H.check("all again after combat", styled, before + cells)
_G.debugprofilestop = nil
ns.Single.StyleContent = orig
H.check("no error", #M.errors, 0)

-- All panels at once tripped "script ran too long" on entering a
-- battleground: the main one now, the others over the next frames.
local Panel = ns.RaidPanel
local saved = Panel.list
local refreshed = 0
local fakes = {}
for i = 1, 5 do
    fakes[i] = { Refresh = function() refreshed = refreshed + 1; now = now + 30 end }
end
Panel.list = fakes
_G.debugprofilestop = function() return now end
Panel.RefreshAll()
H.check("main panel at once", refreshed, 1)
M.RunTimers()
H.check("every panel after the next frames", refreshed, 5)
Panel.list = saved
_G.debugprofilestop = nil
