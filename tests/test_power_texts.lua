local M = H.M
local ns = H.LoadAddon()
ns.Config.Use({})
M.units.player = { name = "Tester", level = 60, class = "WARLOCK", className = "Warlock", isPlayer = true,
    health = M.Secret(900), healthMax = M.Secret(1000), healthPercent = M.Secret(0.9), healthMissing = M.Secret(100),
    power = M.Secret(400), powerMax = M.Secret(500), powerPercent = M.Secret(0.8), powerType = 0 }
ns.Single.CreateAll()
local f = ns.Frames.player

local _, _, ph = ns.Layout.Rows(46, 30, 45, 25, true)
H.check("power height", f.power:GetHeight(), ph)
H.check("power value secret passthrough", f.power:GetValue(), M.units.player.power)
H.check("mana colour", f.power._color[3], ns.Config.Get("player", "powerColorMana")[3])

-- Player defaults: title NAME_LEVEL, health left CURRENT_MAX, health right
-- PERCENT, power right CURRENT.
local t = f.texts
H.check("name level format", t.title._fmt, "%s %s")
H.check("name level level arg", t.title._args[1], "60")
H.check("current/max format", t.healthLeft._fmt, "%s / %s")
H.check("current/max passes secret", t.healthLeft._args[1], M.units.player.health)
H.check("percent on the right", t.healthRight._fmt, "%.0f%%")
H.check("power current secret", t.powerRight._text, M.units.player.power)
H.check("unused slot empty", t.powerLeft._text, "")

-- Readable values are abbreviated.
M.units.player.health, M.units.player.healthMax = 12345, 20000
M.FireEvent("UNIT_HEALTH", "player")
H.check("abbreviated when readable", t.healthLeft._args[1], "12.3k")

-- Percent uses the curve and a format, never Lua maths.
ns.Config.Set("player", "textHealthRight", "PERCENT")
H.check("percent format", t.healthRight._fmt, "%.0f%%")

-- Deficit via TruncateWhenZero
ns.Config.Set("player", "textHealthRight", "DEFICIT")
H.checkTrue("deficit: secret in, secret text out", M.IsSecret(t.healthRight._text))
H.check("deficit: the client's whole number", M.Reveal(t.healthRight._text), "100")

-- Current / max (deficit), GitHub #10: the bracket comes from the client,
-- empty at full, so secret numbers pass untouched.
M.units.player.powerMissing = M.Secret(984)
ns.Config.Set("player", "textPowerLeft", "CURRENT_MAX_DEFICIT")
H.check("cmd: format", t.powerLeft._fmt, "%s / %s%s")
H.check("cmd: current passes secret", t.powerLeft._args[1], M.units.player.power)
H.checkTrue("cmd: deficit secret", M.IsSecret(t.powerLeft._args[3]))
H.check("cmd: deficit in brackets", M.Reveal(t.powerLeft._args[3]), " (984)")
M.units.player.powerMissing = M.Secret(0)
M.FireEvent("UNIT_POWER_FREQUENT", "player")
H.check("cmd: full, no brackets", M.Reveal(t.powerLeft._args[3]), "")
ns.Config.Set("player", "textHealthRight", "CURRENT_MAX_DEFICIT")
H.check("cmd: on the health bar, health's deficit", M.Reveal(t.healthRight._args[3]), " (100)")
H.check("label", ns.L.ENUM_CURRENT_MAX_DEFICIT, "Current / max (deficit)")

-- Level ?? for unknown (-1) level
M.units.target = { name = "Boss", level = -1, health = 1, healthMax = 1 }
M.FireEvent("PLAYER_TARGET_CHANGED")
H.check("boss level", ns.Frames.target.texts.title._args[1], "??")

-- Power bar off hides it and health fills the frame.
ns.Config.Set("player", "powerEnabled", false)
H.check("power hidden", f.power:IsShown(), false)
H.check("health takes all below the title", f.health:GetHeight(), 46 - f.titleHeight)

-- Fonts follow config
ns.Config.Set("general", "fontSize", 15)
H.check("font size applied", t.healthLeft._font[2], 15)
-- Default SOFT: no client flag, the outline comes from shadow copies.
H.check("soft outline: no client flag", t.healthLeft._font[3], "")
ns.Config.Set("general", "fontOutline", "OUTLINE")
H.check("font outline applied", t.healthLeft._font[3], "OUTLINE")
ns.Config.Set("general", "fontOutline", "SOFT")

-- Shapeshift: UNIT_DISPLAYPOWER alone must refresh the power texts.
M.units.player.power, M.units.player.powerType = 77, 1
M.FireEvent("UNIT_DISPLAYPOWER", "player")
H.check("power text refreshed on display power change", t.powerRight._text, "77")

-- Left texts stop short of the right text on narrow bars: a second anchor
-- to the right text's left edge and no wrapping (no measuring, so secret
-- text is fine; an empty right text is zero wide).
do
    local function pointOf(fs, name)
        for i = 1, #fs._points do
            local p = { fs:GetPoint(i) }
            if p[1] == name then return p end
        end
    end
    local texts = ns.Frames.player.texts
    for _, pair in ipairs({ { "healthLeft", "healthRight" }, { "powerLeft", "powerRight" } }) do
        local left, right = texts[pair[1]], texts[pair[2]]
        local p = pointOf(left, "RIGHT")
        H.checkTrue(pair[1] .. ": right anchor", p)
        H.check(pair[1] .. ": anchored to the right text", p[2], right)
        H.check(pair[1] .. ": its left edge", p[3], "LEFT")
        H.check(pair[1] .. ": gap", p[4], -4)
        H.check(pair[1] .. ": still starts at the bar", pointOf(left, "LEFT")[2], ns.Frames.player[pair[1]:sub(1, -5) == "health" and "health" or "power"])
        H.check(pair[1] .. ": no word wrap", left:GetWordWrap(), false)
        H.check(pair[2] .. ": single anchor", #right._points, 1)
    end
end
