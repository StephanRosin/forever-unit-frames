local ns, M = H.LoadAddon(), H.M
local C = ns.Config
C.Use({})
M.units.player = { name = "Caster", health = 10, healthMax = 10, power = 80, powerMax = 100 }
ns.Single.CreateAll()
local f = ns.Frames.player
local bar = f.castbar
H.check("position appended", ns.Settings.Get("castbarPosition").values[5], "INSIDE")
C.Set("player", "castbarEnabled", true)
C.Set("player", "castbarPosition", "INSIDE")
C.Set("player", "footerHeight", 12)
C.Set("player", "portraitMode", "LEFT")
C.Set("player", "castbarHeight", 60)
local h, p = f.healthHeight, f.powerHeight
H.check("idle", bar:IsShown(), false)
H.check("no outer slot", ns.Castbar.DockedDepth("player"), 0)
M.SetCombat(true)
ns.Castbar.Preview(f, true)
H.checkTrue("health makes room", f.healthHeight < h)
H.checkTrue("power makes room", f.powerHeight < p)
H.check("same total", f.healthHeight + f.powerHeight + bar:GetHeight(), h + p)
H.check("above footer", select(5, bar:GetPoint(1)), f.footerHeight)
H.check("beside portrait", select(4, bar:GetPoint(1)), f.titleLeft + bar:GetHeight())
H.check("power above cast", select(5, f.power:GetPoint(1)), f.footerHeight + bar:GetHeight())
ns.Castbar.Preview(f, false)
H.check("restored health", f.healthHeight, h)
H.check("restored power", f.powerHeight, p)
M.SetCombat(false)
C.Set("player", "powerEnabled", false)
C.Set("player", "castbarAlwaysShow", true)
H.checkTrue("holds place", bar:IsShown() and f.healthHeight > 0)
H.check("power remains off", f.powerHeight, 0)
C.Set("player", "castbarPosition", "BELOW")
H.check("dock restores height", f.healthHeight, h + p)

-- A target without a power bar gains its former gap. The castbar icon
-- keeps the same height as the space the bars actually give up.
local t = ns.Frames.target
C.Set("target", "height", 40)
C.Set("target", "titlePercent", 30)
C.Set("target", "spacingPower", 8)
C.Set("target", "boxBorderShow", false)
C.Set("target", "castbarEnabled", true)
C.Set("target", "castbarAlwaysShow", true)
C.Set("target", "castbarPosition", "INSIDE")
C.Set("target", "castbarHeight", 60)
t.powerEmpty = true
ns.Single.LayoutBars(t)
H.check("no power gap under the cast", t.castbar.insideHeight, t.castbar:GetHeight())
H.check("reclaimed gap goes to health", t.healthHeight + t.castbar:GetHeight(), 36)
