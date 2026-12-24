local ns, M = H.LoadAddon(), H.M
local C = ns.Config
C.Use({})
M.units.player = { name = "Tester", class = "DRUID", className = "Druid", level = 42, health = 70,
    healthMax = 100, power = 21, powerMax = 80, isPlayer = true }
ns.Single.CreateAll()
local f = ns.Frames.player
local function set(key, value) return C.Set("player", key, value) end
H.check("old index unchanged", ns.Codec.Decode("1;pNT12").player.titleText, "NAME_GROUP")
for _, bad in ipairs({ "[bogus]", "[name", "a]", "|Ticon|t", ("[name]"):rep(9), "a\nb", "" }) do
    H.check("invalid template refused", set("textTemplate", bad), false)
end
local text = "[level] [first] [class] [health]/[maxhealth] [power]/[maxpower] 100%;"
H.checkTrue("template accepted", set("textTemplate", text))
set("textPowerRight", "NONE")
set("titleText", "CUSTOM")
local title = f.texts.title
H.check("combined values", string.format(title._fmt, unpack(title._args)), "42 Tester Druid 70/100 21/80 100%;")
M.units.player.power = 54
M.FireEvent("UNIT_POWER_FREQUENT", "player")
H.check("power in title", string.format(title._fmt, unpack(title._args)), "42 Tester Druid 70/100 54/80 100%;")
M.units.player.health = 90
M.FireEvent("UNIT_HEALTH", "player")
H.check("health in title", string.format(title._fmt, unpack(title._args)), "42 Tester Druid 90/100 54/80 100%;")
set("comboPoints", true)
set("comboShape", "SEGMENTS")
set("druidManaSplit", true)
set("druidManaWidth", 50)
set("castbarPosition", "INSIDE")
local decoded, err, rejected = ns.Codec.Decode(ns.Codec.Encode(C.Profile()))
H.check("no rejected fields", rejected, 0)
for key, value in pairs(C.Profile().player) do
    H.check("profile round trip " .. key, decoded.player[key], value)
end
set("textTemplate", "[name]")
H.check("edit applies", string.format(title._fmt, unpack(title._args)), "Tester")
set("titleText", "NAME")
H.check("template removed", f.template, nil)
set("titleText", "CUSTOM")
M.units.player.name = "Two Words"
M.units.player.surname = M.Secret("Surname")
set("textTemplate", "[name] [first]")
H.check("separate surname", title._fmt, "%s %s %s")
H.check("secret surname reaches font string",title._args[2], M.units.player.surname)
H.check("first name preserved", title._args[3], "Two Words")
M.units.player.surname = nil
M.units.player.isPlayer = false
M.regionalUniqueNames = true
M.FireEvent("UNIT_NAME_UPDATE", "player")
H.check("NPC preserved", title._args[2], "Two Words")
M.units.player.isPlayer = true
M.FireEvent("UNIT_NAME_UPDATE", "player")
H.check("regional player abbreviated", title._args[2], "Two")
set("textHealthLeft", "NAME")
set("textHealthRight", "CUSTOM")
set("textTemplate", "[health] [power]")
M.units.player.dead = true
M.FireEvent("UNIT_HEALTH", "player")
H.check("dead overrides template", f.texts.healthRight:GetText(), ns.L.STATUS_DEAD)
M.FireEvent("UNIT_POWER_FREQUENT", "player")
H.check("still dead on power change", f.texts.healthRight:GetText(), ns.L.STATUS_DEAD)

-- Long text in a right-hand slot stays inside its own half without
-- measuring the potentially secret glyphs.
set("textTemplate", ("x"):rep(90))
set("titleTextRight", "CUSTOM")
local function leftAnchor(fs)
    for i = 1, #fs._points do
        local point, _, relative = fs:GetPoint(i)
        if point == "LEFT" then return relative end
    end
end
H.check("bounded right title", leftAnchor(f.texts.titleRight), "CENTER")
H.check("bounded right health", leftAnchor(f.texts.healthRight), "CENTER")
set("textHealthLeft", "NONE")
H.check("alone gets whole row", leftAnchor(f.texts.healthRight), "LEFT")
