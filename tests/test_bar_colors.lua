-- The client evaluates percentages. Only the mock client knows what
-- the secrets contain. A refused call must repaint, even in combat.
local M, ns = H.M, H.LoadAddon()
local C, RC = ns.Config, ns.RaidConfig
C.Use(assert(ns.Codec.Decode("1;tHM4")))
ns.RaidProfiles.Attach({})
ns.RaidSize.Update()
local target = { name = "Target", health = M.Secret(50), healthMax = 100,
    power = M.Secret(40), powerMax = 100, powerType = 3, powerPercent = M.Secret(0.4) }
M.units.target = target
ns.Single.CreateAll()
local frame = ns.Frames.target
local function rgb(bar) return table.concat(bar._color, " ", 1, 3) end
local function health(pct)
    target.healthPercent = M.Secret(pct)
    ns.Health.Update(frame)
    return rgb(frame.health)
end

-- Capture the points the client receives, including an old saved gradient.
local originalHP, originalPower = UnitHealthPercent, UnitPowerPercent
local captured
UnitHealthPercent = function(unit, predicted, curve)
    captured = curve
    return originalHP(unit, predicted, curve)
end
health(0.5)
local function point(i)
    local p = captured.points[i]
    return table.concat({ p[1], p[2].r, p[2].g, p[2].b }, " ")
end
H.check("unchanged profile", ns.Codec.Encode(C.Profile()), "1;tHM4")
H.check("old red", point(1), "0 0.85 0.2 0.2")
H.check("old yellow", point(2), "0.5 0.9 0.8 0.25")
H.check("old green", point(3), "1 0.2 0.75 0.3")
local previous = captured
health(0.3)
H.check("reuses curve between events", captured, previous)
C.Set("general", "healthGradientMid", { 1, 0, 1, 1 })
health(0.5)
H.check("inherited gradient updates", point(2), "0.5 1 0 1")
UnitHealthPercent = originalHP
C.Set("target", "healthColorMode", "THRESHOLDS")
H.check("below first", health(0.199), "1 0.1 0.1")
H.check("at first", health(0.2), "1 0.45 0")
H.check("at second", health(0.4), "1 0.9 0.1")
H.check("at last", health(0.7), "0.2 0.75 0.3")
C.Set("target", "healthThreshold1", 65)
C.Set("target", "healthStep1", { 0, 1, 1, 1 })
H.check("crossed percentages keep their own colours", health(0.4), "1 0.9 0.1")
H.check("custom step", health(0.65), "0 1 1")
C.Set("target", "healthThreshold2", 65)
H.check("tie uses last entry", health(0.65), "1 0.9 0.1")
C.Set("target", "powerColorMode", "THRESHOLDS")
C.Set("target", "powerStep2", { 1, 0, 1, 1 })
ns.Power.Update(frame)
H.check("independent power curve", rgb(frame.power), "1 0 1")
local copy = ns.Codec.Decode(ns.Codec.Encode(C.Profile()))
H.check("threshold saved", copy.target.healthThreshold1, 65)
H.check("step saved", copy.target.powerStep2[3], 1)
H.check("gradient saved", copy.general.healthGradientMid[1], 1)

C.Set("target", "healthColor", { 0.5, 0.6, 0.7, 1 })
C.Set("target", "powerColorEnergy", { 0.2, 0.3, 0.4, 1 })
local function refused() error("secret value") end
local function secretRGB()
    return { GetRGB = function() return M.Secret(0.8), M.Secret(0.7), M.Secret(0.6) end }
end
local function fallback(label)
    ns.Health.Update(frame)
    ns.Power.Update(frame)
    H.check(label .. " health", rgb(frame.health), "0.5 0.6 0.7")
    H.check(label .. " power", rgb(frame.power), "0.2 0.3 0.4")
end
M.SetCombat(true)
for label, fn in pairs({
    refused = refused,
    missing = function() return nil end,
    rejectedRGB = function() return { GetRGB = refused } end,
    missingRGB = function() return { GetRGB = function() return 1, nil, 0 end } end,
}) do
    UnitHealthPercent, UnitPowerPercent = fn, fn
    fallback(label)
end
UnitHealthPercent, UnitPowerPercent = secretRGB, secretRGB
ns.Health.Update(frame)
ns.Power.Update(frame)
H.check("secret red passed through", M.IsSecret(frame.health._color[1]), true)
H.check("secret blue passed through", M.IsSecret(frame.power._color[3]), true)
local set = frame.health.SetStatusBarColor
local function plainOnly(self, r, g, b)
    if M.IsSecret(r) then refused() end
    set(self, r, g, b)
end
frame.health.SetStatusBarColor, frame.power.SetStatusBarColor = plainOnly, plainOnly
fallback("widget refused")
UnitHealthPercent, UnitPowerPercent = originalHP, originalPower
H.check("health recovers", health(0.65), "1 0.9 0.1")
ns.Power.Update(frame)
H.check("power recovers", rgb(frame.power), "1 0 1")
M.SetCombat(false)
C.Set("target", "healthColorMode", "GRADIENT")
C.Set("target", "powerColorMode", "GRADIENT")
local create = C_CurveUtil.CreateColorCurve
C_CurveUtil.CreateColorCurve = refused
ns.ConfigTouched()
fallback("no curve")
C_CurveUtil.CreateColorCurve = create

-- The raid size has its own colours, including while previewing.
RC.Set("r10", "healthColorMode", "THRESHOLDS")
RC.Set("r10", "healthStep3", { 0.3, 0.4, 0.5, 1 })
RC.Set("r10", "powerColorMode", "THRESHOLDS")
RC.Set("r10", "powerStep2", { 0.5, 0.4, 0.3, 1 })
local cell = { unit = "target", key = "raid", health = M.newWidget("StatusBar"), power = M.newWidget("StatusBar") }
cell.health.preview, cell.sample = true, { health = 0.85 }
ns.Health.Update(cell)
ns.Power.Update(cell)
H.check("raid sample", rgb(cell.health), "0.3 0.4 0.5")
H.check("raid power", rgb(cell.power), "0.5 0.4 0.3")
H.check("other size unchanged", RC.Get("r20", "healthColorMode"), "CLASS")
H.check("no blocked actions", #M.blocked, 0)
