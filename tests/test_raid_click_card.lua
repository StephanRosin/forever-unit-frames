-- The binding card (Raid/ClickCard.lua): hovering a cell lists its bound
-- clicks and keys, when switched on.
local M = H.M
local ns = H.LoadAddon()
M.units.player = { name = "Me", class = "PRIEST", health = 1, healthMax = 1 }
for _, id in ipairs({ 2061, 139 }) do M.known[id] = true end
M.FireEvent("PLAYER_LOGIN")
M.RunTimers()
M.SetRaidRoster({ { name = "Ann", class = "PRIEST", subgroup = 1, unit = { health = 1, healthMax = 1 } } })
M.RunTimers()
local RC, L = ns.RaidConfig, ns.L
local cell = ns.RaidHeader.headers[1]:GetAttribute("child1")

RC.Set("general", "click1Shift", "spell:Flash Heal")
RC.Set("general", "clickKey1", "F")
RC.Set("general", "clickKey1Bind", "spell:Renew")
M.RunTimers()
local function hover()
    GameTooltip:Hide()
    M.tooltipLines = {}
    cell:GetScript("OnEnter")(cell)
    return table.concat(M.tooltipLines, "\n")
end
H.check("off by default", RC.Get("general", "clickCard"), false)
H.check("off: no card", hover():find(L.RAID_CLICK_CARD_TITLE, 1, true), nil)
RC.Set("general", "clickCard", true)
local text = hover()
H.checkTrue("title", text:find(L.RAID_CLICK_CARD_TITLE, 1, true))
H.checkTrue("shift-left", text:find("Flash Heal", 1, true))
H.checkTrue("the key", text:find("F | ", 1, true) and text:find("Renew", 1, true))
H.checkTrue("plain left: target", text:find(L.RAID_CLICK_target, 1, true))
-- Blizzard's tooltip builds itself again while the mouse stays: the card
-- goes on again with it.
_G.UnitFrame_UpdateTooltip = function(f)
    M.tooltipLines = { "unit" }
    f.UpdateTooltip = _G.UnitFrame_UpdateTooltip
end
GameTooltip:Hide()
_G.UnitFrame_UpdateTooltip(cell)
ns.ClickCast.ShowCard(cell)
cell.UpdateTooltip(cell)
H.checkTrue("after a refresh: still there", table.concat(M.tooltipLines, "\n"):find("Flash Heal", 1, true))
H.check("after a refresh: ours again", cell.UpdateTooltip ~= _G.UnitFrame_UpdateTooltip, true)
H.check("no errors", #M.errors, 0)
