-- The buff watch window's font, size and width (Raid/BuffWatchWindow.lua):
-- unset it looks as before they existed; changed, a window already built
-- follows at once, and the size it tells its mover is the one it draws.
local M = H.M
local ns = H.LoadAddon()
M.units.player = { name = "Me", class = "PRIEST", className = "Priest", isPlayer = true, auras = {} }
M.known[1243] = true
M.FireEvent("PLAYER_LOGIN")
M.RunTimers()
local RC, Win = ns.RaidConfig, ns.RaidBuffWindow
ns.RaidTestMode.Set(true)
M.Tick(1)
local f, row = Win.frame, Win.rows[1]
local FRIZ = ns.Media.Font("Friz Quadrata")

local function font(fs)
    local path, size = fs:GetFont()
    return path .. " " .. size
end
local function agrees(what)
    local w, h = Win.Size()
    H.check(what .. ": the width it tells", f:GetWidth(), w)
    H.check(what .. ": the height it tells", f:GetHeight(), h)
end
H.check("default: names", font(row.lines[1]), FRIZ .. " 11")
H.check("default: title", font(Win.title), FRIZ .. " 12")
H.check("default: width", f:GetWidth(), 260)
H.check("default: icon", row.icon:GetWidth(), 18)
H.check("default: header and a row", f:GetHeight(), 6 + 18 + 4 + 20 + 6)
agrees("default")

RC.Set("general", "buffWatchFont", "Arial Narrow")
RC.Set("general", "buffWatchFontSize", 20)
RC.Set("general", "buffWatchWidth", 400)
M.Tick(1)
local ARIAL = ns.Media.Font("Arial Narrow")
H.check("names: font and size", font(row.lines[1]), ARIAL .. " 20")
H.check("title: one larger", font(Win.title), ARIAL .. " 21")
H.check("width", f:GetWidth(), 400)
H.check("the row's width", row:GetWidth(), 400 - 2 * Win.PADDING)
H.check("the icon grows", row.icon:GetWidth(), 27)
H.check("the names stay clear of it", select(4, row.lines[1]:GetPoint(1)), 27 + Win.GAP)
H.check("header and row grow", f:GetHeight(), 6 + 27 + 4 + 29 + 6)
agrees("changed")
-- Two lines of names: the second below the first, not over it.
local function top(line) return select(5, line:GetPoint(1)) end
H.check("second line: a line lower", top(row.lines[1]) - top(row.lines[2]), 23)
for n, line in ipairs(row.lines) do
    H.check("line " .. n .. ": held by its top corners", line:GetPoint(1) .. " " .. line:GetPoint(2), "TOPLEFT TOPRIGHT")
    H.check("line " .. n .. ": a line high", line:GetHeight(), 23)
end

-- A theme's title font gives way to a chosen one only.
RC.Set("general", "buffWatchFont", "")
local cellTheme = ns.RaidCell.Theme
ns.RaidCell.Theme = function() return "FROST" end
Win.Refresh()
H.check("automatic: the theme's title", (Win.title:GetFont()), ns.Media.Font(ns.Themes.CellLook("FROST", "fontFace")))
H.check("automatic: names as before", font(row.lines[1]), FRIZ .. " 20")
RC.Set("general", "buffWatchFont", "Arial Narrow")
Win.Refresh()
H.check("chosen: the title too", (Win.title:GetFont()), ARIAL)
ns.RaidCell.Theme = cellTheme

-- In combat nothing moves; the change comes after it.
RC.Set("general", "buffWatchFont", "")
M.Tick(1)
M.FireEvent("PLAYER_REGEN_DISABLED")
M.SetCombat(true)
RC.Set("general", "buffWatchWidth", 300)
M.Tick(1)
H.check("combat: kept", f:GetWidth(), 400)
H.check("nothing blocked", #M.blocked, 0)
M.SetCombat(false)
M.Tick(1)
H.check("after combat: the new width", f:GetWidth(), 300)
H.check("no error", #M.errors, 0)
