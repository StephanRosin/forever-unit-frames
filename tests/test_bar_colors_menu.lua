-- Inactive palettes take no space. The active one adds one closed fold.
local M, ns = H.M, H.LoadAddon()
M.units.player = { name = "Me", class = "PRIEST", health = 1, healthMax = 1 }
M.FireEvent("PLAYER_LOGIN")
M.RunTimers()
local O, R, C, RC = ns.Options, ns.RaidOptions, ns.Config, ns.RaidConfig
local function row(window, key)
    for _, r in ipairs(window.rows) do if r.key == key then return r end end
end
local function click(fold)
    fold.button:GetScript("OnClick")(fold.button)
end

O.Open("player", "bars")
local height = O.page.height
local gradient, step = row(O, "healthGradientMid"), row(O, "healthThreshold1")
H.check("no gradient fold", gradient.fold:IsShown(), false)
H.check("no step fold", step.fold:IsShown(), false)
H.check("no inactive steps", step:IsShown(), false)
C.Set("player", "healthColorMode", "GRADIENT")
H.check("only a fold added", O.page.height, height + gradient.fold:GetHeight())
H.check("gradient closed", gradient:IsShown(), false)
click(gradient.fold)
H.check("gradient open", gradient:IsShown(), true)
H.check("no steps in gradient", step:IsShown(), false)
C.Set("player", "healthColorMode", "THRESHOLDS")
H.check("gradient hidden again", gradient:IsShown(), false)
H.check("thresholds folded", step:IsShown(), false)
O.Reveal({ scope = "player", tab = "bars", key = "healthThreshold1" })
H.check("search opens the active fold", step:IsShown(), true)
H.check("power independent", row(O, "powerStepBase").fold:IsShown(), false)
C.Set("player", "healthColorMode", "STATIC")
H.check("same scroll height again", O.page.height, height)
O.Close()

R.Open(10, "cell")
local power = row(R, "powerStep1")
height = R.page.height
H.check("raid default", power.fold:IsShown(), false)
RC.Set("r10", "powerColorMode", "THRESHOLDS")
H.check("raid fold alone", R.page.height, height + power.fold:GetHeight())
click(power.fold)
H.check("raid steps open", power:IsShown(), true)
R.SelectSize(20)
H.check("new size hides old fold", power.fold:IsShown(), false)
H.check("new size hides old controls", power:IsShown(), false)
R.SelectSize(10)
H.check("back to first size", power:IsShown(), true)
RC.Set("r10", "powerStrip", "OFF")
H.check("no power editor without strip", power.fold:IsShown(), false)
H.check("raid original height", R.page.height, height)
H.check("no blocked actions", #M.blocked, 0)
