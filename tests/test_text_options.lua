-- Compact values ("1234/1234"), a size of their own for value texts, and
-- INFO with only the class (players) or creature type (reaction colour)
-- coloured, e.g. "30[red] Druid[orange] Night Elf[white]".
local M = H.M
local ns = H.LoadAddon()
local S, C = ns.Settings, ns.Config
C.Use({})
M.units.player = { name = "Me", level = 30, class = "PRIEST", className = "Priest", isPlayer = true,
    health = 1234, healthMax = 1234, power = 500, powerMax = 900, powerType = 0 }
M.units.target = { name = "Leaf", level = 30, class = "DRUID", className = "Druid", race = "Night Elf",
    isPlayer = true, health = 800, healthMax = 1000, power = 1, powerMax = 1 }
ns.Single.CreateAll()
local p, t = ns.Frames.player, ns.Frames.target

for key, code in pairs({ textCompact = "TC", textShortNumbers = "TN", valueFontSize = "TV",
    healthFontSize = "YU", powerFontSize = "YV", infoClassColor = "NK" }) do
    H.check("code of " .. key, S.Get(key).code, code)
end

-- Compact --------------------------------------------------------------------------
C.Set("player", "textHealthLeft", "CURRENT_MAX")
H.check("spaced by default", p.texts.healthLeft._fmt, "%s / %s")
C.Set("general", "textCompact", true)
H.check("compact", p.texts.healthLeft._fmt, "%s/%s")

-- Short numbers: K and M, secret or not --------------------------------------------
local function arg(fs, i) return M.Reveal(fs._args[i]) end
local function shows(health)
    M.units.player.health = health
    M.FireEvent("UNIT_HEALTH", "player")
    return arg(p.texts.healthLeft, 1)
end
C.SetKeys("player", { { "textPowerLeft", "CURRENT_MAX" }, { "textHealthRight", "CURRENT_MAX_DEFICIT" } })
H.check("off: the whole number", arg(p.texts.healthLeft, 1), "1234")
C.Set("general", "textShortNumbers", true)
H.check("health and its maximum", arg(p.texts.healthLeft, 1) .. " " .. arg(p.texts.healthLeft, 2), "1.2K 1.2K")
H.check("power below a thousand", arg(p.texts.powerLeft, 1) .. " " .. arg(p.texts.powerLeft, 2), "500 900")
for value, text in pairs({ [0] = "0", [999] = "999", [1000] = "1K", [3499] = "3.4K", [12345] = "12K",
    [1234567] = "1.2M", [12345678] = "12M" }) do
    H.check("short " .. value, shows(value), text)
end
H.check("a secret value is short too", shows(M.Secret(3400)), "3.4K")
H.checkTrue("and stays secret", M.IsSecret(p.texts.healthLeft._args[1]))
local clientLocale = GetLocale
for _, code in ipairs({ "koKR", "zhCN", "zhTW" }) do
    _G.GetLocale = function() return code end
    H.check(code .. ": the client's own", shows(12345), "12345~")
end
_G.GetLocale = clientLocale
C.Set("player", "textShortNumbers", false)
H.check("one frame without", shows(3400), "3400")
M.units.player.health = 1234
C.ClearOverride("player", "textShortNumbers")
C.Set("general", "textShortNumbers", false)
C.SetKeys("player", { { "textPowerLeft", "NONE" }, { "textHealthRight", "PERCENT" } })

-- Value size -----------------------------------------------------------------------
C.Set("player", "fontSize", 12)
C.Set("player", "titleText", "NAME")
C.Set("player", "titlePercent", 30)
local function size(fs) return select(2, fs:GetFont()) end
H.check("auto: the font size", size(p.texts.healthLeft), 12)
C.Set("player", "valueFontSize", 16)
H.check("numbers bigger", size(p.texts.healthLeft), 16)
H.check("the name keeps the font size", size(p.texts.title), 12)
C.Set("player", "textHealthRight", "INFO")
H.check("level/class/race keeps the font size", size(p.texts.healthRight), 12)

-- Font sizes follow the value, even outside its usual bar.
C.SetKeys("player", { { "textPowerCenter", "PERCENT" }, { "titleTextRight", "POWER_CURRENT_MAX" } })
H.check("old value size also covers power", size(p.texts.powerCenter), 16)
C.Set("general", "powerFontSize", 10)
H.check("inherited power size", size(p.texts.powerCenter), 10)
H.check("power on the title row", size(p.texts.titleRight), 10)
H.check("health keeps the shared size", size(p.texts.healthLeft), 16)
C.SetKeys("player", { { "powerFontSize", 9 }, { "healthFontSize", 18 } })
H.check("health override", size(p.texts.healthLeft), 18)
H.check("power override", size(p.texts.powerCenter), 9)
H.check("name unchanged", size(p.texts.title), 12)
H.check("info on health bar unchanged", size(p.texts.healthRight), 12)
local saved = assert(ns.Codec.Decode(ns.Codec.Encode(C.Profile())))
H.check("saved general power size", saved.general.powerFontSize, 10)
H.check("saved player power size", saved.player.powerFontSize, 9)
H.check("saved player health size", saved.player.healthFontSize, 18)
C.SetKeys("player", { { "healthFontSize", 0 }, { "powerFontSize", 0 } })
H.check("health auto", size(p.texts.healthLeft), 16)
H.check("power auto overrides general power", size(p.texts.powerCenter), 16)
C.Set("player", "valueFontSize", 0)
H.check("power uses regular size when both auto", size(p.texts.powerCenter), 12)
C.ClearOverride("player", "powerFontSize")
H.check("reset follows general power again", size(p.texts.powerCenter), 10)

-- INFO with the class coloured ----------------------------------------------------
C.Set("target", "textPowerLeft", "INFO")
C.Set("target", "levelColorMode", "DIFFICULTY")
H.check("plain by default", t.texts.powerLeft._fmt, "%s %s %s")
C.Set("target", "infoClassColor", true)
local druid = RAID_CLASS_COLORS.DRUID
local hex = ("%02x%02x%02x"):format(druid.r * 255, druid.g * 255, druid.b * 255)
H.check("class wrapped in its colour", t.texts.powerLeft._fmt, "%s |cff" .. hex .. "%s|r %s")
H.check("class passed as it is", t.texts.powerLeft._args[2], "Druid")
H.check("race plain", t.texts.powerLeft._args[3], "Night Elf")
H.checkTrue("level keeps its difficulty colour", t.texts.powerLeft._args[1]:find("^|cff") ~= nil)
-- A creature: its type in the reaction colour.
M.units.target = { name = "Lumberjack", level = 30, creatureType = "Humanoid", reaction = 5, health = 5,
    healthMax = 10 }
M.FireEvent("PLAYER_TARGET_CHANGED")
ns.Single.UpdateAll(t)
local g = C.Get("target", "reactionFriendlyColor")
local ghex = ("%02x%02x%02x"):format(g[1] * 255, g[2] * 255, g[3] * 255)
H.check("creature type in the friendly colour", t.texts.powerLeft._fmt, "%s |cff" .. ghex .. "%s|r")
-- A secret class token: no colour, the class still shows.
M.units.target = { name = "Leaf", level = 30, class = M.Secret("DRUID"), className = M.Secret("Druid"),
    race = "Night Elf", isPlayer = true, health = 800, healthMax = 1000 }
M.FireEvent("PLAYER_TARGET_CHANGED")
ns.Single.UpdateAll(t)
H.check("secret class: plain", t.texts.powerLeft._fmt, "%s %s %s")
