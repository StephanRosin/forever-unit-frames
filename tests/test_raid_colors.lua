-- The raid cell's bar texture and colours (Raid/Settings.lua,
-- Raid/Cell.lua, Elements/Texts.lua): the texture, the fixed health
-- colour, the background, the name's colour (or its class colour) and
-- the second line's, per raid size. The party frame's do not count.
local M = H.M
local ns = H.LoadAddon()
local RC, C, RS, Header = ns.RaidConfig, ns.Config, ns.RaidSettings, ns.RaidHeader
C.Use({})
ns.RaidProfiles.Attach({})
ns.RaidSize.Update()

-- The settings, per size, at today's look.
local function default(key)
    local v = RS.Default(RS.Get(key), "r10")
    if type(v) == "table" then return table.concat(v, " ") end
    return v
end
H.check("texture", default("barTexture"), "Raid")
H.check("fixed health colour", default("healthColor"), "0.2 0.75 0.3 1")
H.check("background", default("backgroundColor"), "0 0 0 0.6")
H.check("name colour", default("nameColor"), "1 1 1 1")
H.check("second line colour", default("secondLineColor"), "1 1 1 1")
local codes = {}
for i, key in ipairs({ "barTexture", "healthColor", "backgroundColor", "nameColor", "secondLineColor" }) do
    codes[i] = RS.Get(key).code
end
H.check("codes", table.concat(codes, " "), "TX HC BG NA SC")

-- The cell asks the raid profile.
H.check("cell texture", C.Get("raid", "barTexture"), "Raid")
RC.Set("r10", "healthColor", { 0.1, 0.2, 0.3, 1 })
H.check("cell health colour", C.Get("raid", "healthColor")[3], 0.3)
H.check("cell background", C.Get("raid", "backgroundColor")[4], 0.6)
C.Set("party", "barTexture", "Flat")
C.Set("party", "healthColor", { 1, 0, 0, 1 })
H.check("not the party frame's texture", C.Get("raid", "barTexture"), "Raid")
H.check("not the party frame's colour", C.Get("raid", "healthColor")[1], 0.1)

-- A cell in a raid.
local function member(name, class, subgroup)
    return { name = name, class = class, subgroup = subgroup, unit = { health = 60, healthMax = 100,
        healthMissing = 40, powerType = 0 } }
end
Header.Create()
M.SetRaidRoster({ member("Ann", "MAGE", 1), member("Bob", "PRIEST", 1) })
local cell = Header.headers[1]:GetAttribute("child1")
local function color(c) return table.concat({ c[1], c[2], c[3], c[4] }, " ") end
H.check("health texture", cell.health._texture, "Interface\\RaidFrame\\Raid-Bar-Hp-Fill")
H.check("background colour", color(cell.healthBg._color), "0 0 0 0.6")
H.check("name white", color(cell.texts.healthLeft._color), "1 1 1 1")
H.check("second line white", color(cell.texts.healthRight._color), "1 1 1 1")

RC.Set("r10", "healthColorMode", "STATIC")
RC.Set("r10", "barTexture", "Flat")
RC.Set("r10", "backgroundColor", { 0.1, 0.1, 0.1, 0.8 })
RC.Set("r10", "nameColor", { 1, 0.8, 0, 1 })
RC.Set("r10", "secondLineColor", { 0.6, 0.6, 0.6, 1 })
H.check("health in the fixed colour", table.concat(cell.health._color, " ", 1, 3), "0.1 0.2 0.3")
H.check("texture follows", cell.health._texture, "Interface\\Buttons\\WHITE8X8")
H.check("background follows", color(cell.healthBg._color), "0.1 0.1 0.1 0.8")
H.check("name colour", color(cell.texts.healthLeft._color), "1 0.8 0 1")
H.check("second line colour", color(cell.texts.healthRight._color), "0.6 0.6 0.6 1")
-- The level is part of the name and keeps its colour even when the
-- party frame uses difficulty colours. The second line stays independent.
C.Set("party", "levelColorMode", "DIFFICULTY")
M.units.raid1.level = 28
RC.Set("r10", "nameText", "NAME_LEVEL")
local name = cell.texts.healthLeft
H.check("plain level and name", name._fmt:format(unpack(name._args)), "28 Ann")
H.check("custom name colour with level", color(name._color), "1 0.8 0 1")
H.check("second line unchanged", cell.texts.healthRight:GetText(), "40")
M.units.raid1.level = 29
M.FireEvent("UNIT_LEVEL", "raid1")
H.check("level up", name._args[1], "29")
M.units.raid1.level = M.Secret(29)
M.FireEvent("UNIT_LEVEL", "raid1")
H.check("hidden level leaves the name", name:GetText(), "Ann")
M.units.raid1.level = 29
RC.Set("r10", "nameClassColor", true)
H.check("class colour with plain level", name._args[1], "29")
local r, g, b = ns.Health.UnitColor(cell.unit, "CLASS")
H.check("a mage's blue", r < 1, true)
H.check("class colour wins", color(cell.texts.healthLeft._color), table.concat({ r, g, b, 1 }, " "))
H.check("second line keeps its colour", color(cell.texts.healthRight._color), "0.6 0.6 0.6 1")

-- Missing health in colour (Elements/Health.lua): the fill dark (the
-- background colour, its alpha folded in, opaque), the background in
-- the class or fixed colour; the value stays what the client gave.
local function rgb(c) return string.format("%.2f %.2f %.2f %s", c[1], c[2], c[3], tostring(c[4])) end
RC.Set("r10", "healthColorMode", "INVERTED_CLASS")
H.check("inverted: the class colour behind", color(cell.healthBg._color), table.concat({ r, g, b, 1 }, " "))
H.check("inverted: the fill dark", rgb(cell.health._color), "0.08 0.08 0.08 nil")
H.check("inverted: value untouched", cell.health:GetValue(), 60)
RC.Set("r10", "healthColorMode", "INVERTED_STATIC")
H.check("inverted fixed: the fixed colour behind", color(cell.healthBg._color), "0.1 0.2 0.3 1")
H.check("inverted fixed: the fill dark", rgb(cell.health._color), "0.08 0.08 0.08 nil")
H.check("inverted: the cell knows", ns.Health.IsInverted(cell), true)
M.units[cell.unit].dead = true
ns.Single.UpdateAll(cell)
local grey = ns.UnitStatus.GREY
local greyText = table.concat({ grey[1], grey[2], grey[3] }, " ")
H.check("inverted dead: background grey", table.concat(cell.healthBg._color, " ", 1, 3), greyText)
H.check("inverted dead: fill grey", table.concat(cell.health._color, " ", 1, 3), greyText)
M.units[cell.unit].dead = nil
M.units[cell.unit].offline = true
ns.Single.UpdateAll(cell)
H.check("inverted offline: background grey", table.concat(cell.healthBg._color, " ", 1, 3), greyText)
H.check("inverted offline: fill grey", table.concat(cell.health._color, " ", 1, 3), greyText)
M.units[cell.unit].offline = nil
RC.Set("r10", "healthColorMode", "CLASS")
H.check("back: background colour again", color(cell.healthBg._color), "0.1 0.1 0.1 0.8")
H.check("back: fill in the class colour", table.concat(cell.health._color, " ", 1, 3), table.concat({ r, g, b }, " "))

-- Own class colours (General > Colors, shared with the unit frames) reach
-- the cells at once: health and the name in the class colour.
M.units[cell.unit].isPlayer = true   -- the roster's stand-ins are not players by default
C.Set("general", "classColorsCustom", true)
C.Set("general", "classColorMAGE", { 0.1, 0.3, 0.9, 1 })
M.RunTimers()
H.check("own class colour: health", table.concat(cell.health._color, " ", 1, 3), "0.1 0.3 0.9")
H.check("own class colour: name", color(cell.texts.healthLeft._color), "0.1 0.3 0.9 1")
C.Set("general", "classColorsCustom", false)
M.units[cell.unit].isPlayer = nil
ns.Single.UpdateAll(cell)

-- Test mode shows it: each pretend member's class colour behind.
RC.Set("r10", "healthColorMode", "INVERTED_CLASS")
M.units.player = { name = "Me", class = "MAGE", isPlayer = true, health = 50, healthMax = 100, healthMissing = 50 }
ns.RaidTestMode.Set(true)
local fake = ns.RaidCell.fakes[1]
local c = RAID_CLASS_COLORS[fake.sample.class]
H.check("pretend: its class colour behind", color(fake.healthBg._color), table.concat({ c.r, c.g, c.b, 1 }, " "))
H.check("pretend: the fill dark", rgb(fake.health._color), "0.08 0.08 0.08 nil")
ns.RaidTestMode.Set(false)

-- A unit frame keeps white texts.
local party = CreateFrame("Button", nil, UIParent, "SecureUnitButtonTemplate")
party.key = "party"
for _, el in ipairs(ns.Elements) do el.Build(party) end
ns.Single.StyleContent(party)
M.units.player = { name = "Me", class = "MAGE", isPlayer = true, health = 50, healthMax = 100, healthMissing = 50 }
ns.Single.SetUnit(party, "player")
ns.Single.UpdateAll(party)
H.check("unit frame: value text white", color(party.texts.healthRight._color), "1 1 1 1")

-- In the window.
local function tab(id)
    for _, t in ipairs(ns.RaidSchema.TABS) do
        if t.id == id then return t end
    end
end
H.check("bars section", table.concat(tab("cell").sections[2].keys, ","),
    "healthColorMode,healthGradientLow,healthGradientMid,healthGradientHigh,healthStepBase,healthThreshold1,"
    .. "healthStep1,healthThreshold2,healthStep2,healthThreshold3,healthStep3,healthColor,barTexture,backgroundColor,"
    .. "healthMissingCustom,healthMissingColor,fillVertical,"
    .. "fillReverse,powerStrip,powerStripHeight,powerFill")
H.check("texts section", table.concat(tab("texts").sections[1].keys, ","),
    "nameText,nameClassColor,nameColor,secondLine,secondLineColor")
H.check("fixed colour choice", ns.RaidSchema.EnumText(RS.Get("healthColorMode"), "STATIC"), "Fixed color")
H.check("label", ns.RaidSchema.Label("nameColor"), "Name color")
H.check("the cell tab: no note any more", ns.RaidSchema.Note("cell"), nil)
H.check("power colours: the unit frames' word", ns.RaidSchema.Label("powerColorMana"), "Mana")
H.check("power colour mode: the unit frames' choice", ns.RaidSchema.EnumText(RS.Get("powerColorMode"), "CLASS"),
    "Class (players)")
H.check("nothing blocked", #M.blocked, 0)

