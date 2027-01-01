local _, ns = ...

-- The one list of every unit-frame setting. Config, Codec, the options
-- window and the tests all read from here. A setting's `code` is written
-- into saved and exported strings: once released it must never change or
-- be reused. The registry itself is Core/Registry.lua.
local Settings = ns.NewRegistry(
    { "general", "player", "target", "targettarget", "targettargettarget", "pet", "pettarget", "focus", "focustarget", "party", "boss" },
    { general = "g", player = "p", target = "t", targettarget = "o", targettargettarget = "z", pet = "e", pettarget = "a", focus = "f", party = "y",
      boss = "b", focustarget = "u" })
ns.Settings = Settings

-- Definitions -----------------------------------------------------------------
-- Order here is the order of the options pages; codes are permanent.

-- Stored by index: new tags go at the end. INFO: level, class and race
-- ("60 Mage Gnome"); creatures: level and type ("60 Humanoid").
-- POWER_CURRENT_MAX: power on any row; ROLE: the group role's icon.
local TEXT_TAGS = { "NONE", "NAME", "NAME_LEVEL", "LEVEL", "CURRENT", "CURRENT_MAX", "PERCENT", "DEFICIT", "INFO",
    "POWER_CURRENT_MAX", "ROLE", "NAME_GROUP",
    "CURRENT_MAX_DEFICIT" }
-- The anchor points a placed icon or group chooses from.
Settings.POINTS = { "TOPLEFT", "TOP", "TOPRIGHT", "LEFT", "CENTER", "RIGHT", "BOTTOMLEFT", "BOTTOM", "BOTTOMRIGHT" }

-- General appearance (inherited by every frame, overridable per frame)
-- The font settings, in the order the options page lists them.
Settings.FONT_KEYS = { "fontFace", "fontSize", "fontOutline", "fontShadow" }
-- What "Apply to all frames" hands back to General: the font settings of
-- the section the button sits in (the display options have their own).
Settings.TEXT_STYLE_KEYS = { "fontFace", "fontSize", "valueFontSize", "healthFontSize", "powerFontSize",
    "fontOutline", "fontShadow" }
Settings.Define({ key = "fontFace", code = "FF", scope = "inherit", type = "media", mediaKind = "font", default = "Friz Quadrata" })
Settings.Define({ key = "fontSize", code = "FS", scope = "inherit", type = "int", min = 6, max = 32, default = 12 })
Settings.Define({ key = "fontOutline", code = "FO", scope = "inherit", type = "enum",
    values = { "NONE", "OUTLINE", "THICKOUTLINE", "MONOCHROME", "SOFT" }, default = "SOFT" })
Settings.Define({ key = "fontShadow", code = "FH", scope = "inherit", type = "bool", default = false })
-- Secondary name (surname) next to the first name, like Blizzard's frames.
Settings.Define({ key = "showSurname", code = "SN", scope = "inherit", type = "bool", default = true })
-- Blizzard's AFK or DND icon (as in the friends list) right after the name
-- in the title text.
Settings.Define({ key = "awayBadge", code = "AK", scope = "inherit", type = "bool", default = true })
-- Class icon at the right end of the title row (players only).
-- Only players have a class: no class icon settings for the pet frame.
local CLASS_UNITS = { player = true, target = true, targettarget = true, targettargettarget = true, focustarget = true, pettarget = true, focus = true, party = true }
Settings.Define({ key = "titleClassIcon", only = CLASS_UNITS, code = "CL", scope = "inherit", type = "bool", default = true })
-- The icon is a round badge on the frame's top right corner: its size and
-- the offset of its centre from that corner. The defaults put it slightly
-- inside horizontally and mostly above the top edge.
Settings.Define({ key = "classIconSize", only = CLASS_UNITS, code = "KS", scope = "inherit", type = "int", min = 10, max = 48, default = 28 })
Settings.Define({ key = "classIconX", only = CLASS_UNITS, code = "KX", scope = "inherit", type = "int", min = -64, max = 64, default = -6 })
Settings.Define({ key = "classIconY", only = CLASS_UNITS, code = "KY", scope = "inherit", type = "int", min = -64, max = 64, default = 2 })
-- The badge's own round ring, independent of the frame border: thickness
-- (0 turns it off, the icon then fills the badge) and colour.
Settings.Define({ key = "classIconRing", only = CLASS_UNITS, code = "KR", scope = "inherit", type = "int", min = 0, max = 4, default = 2 })
Settings.Define({ key = "classIconRingColor", only = CLASS_UNITS, code = "KC", scope = "inherit", type = "color",
    default = { 0.78, 0.78, 0.8, 1 } })
Settings.Define({ key = "barTexture", code = "BT", scope = "inherit", type = "media", mediaKind = "statusbar", default = "Flat" })
Settings.Define({ key = "backgroundColor", code = "BC", scope = "inherit", type = "color", default = { 0, 0, 0, 0.6 } })
-- The title row (name, level) takes the background colour too; off, it is
-- clear and only the bars keep a background (their empty part stays seen).
Settings.Define({ key = "titleBackground", code = "NB", scope = "inherit", type = "bool", default = true })
-- The health bar's empty part (missing health) in a colour of its own
-- (CurseForge wish); off, it shows the background colour as before, which
-- the themes set.
Settings.Define({ key = "healthMissingCustom", code = "HZ", scope = "inherit", type = "bool", default = false })
Settings.Define({ key = "healthMissingColor", code = "HQ", scope = "inherit", type = "color", default = { 0.45, 0.08, 0.08, 0.8 } })
-- Outer border (Core/Border.lua): one ring around the unit, a docked
-- castbar included. Hidden keeps size and padding for later. Styles are
-- stored by index: append only.
Settings.Define({ key = "borderShow", code = "BV", scope = "inherit", type = "bool", default = true })
Settings.Define({ key = "borderStyle", code = "BY", scope = "inherit", type = "enum",
    values = { "FLAT", "GOLD", "BRONZE", "SHADED" }, default = "FLAT" })
-- From 1: no border is borderShow's job; a 0 of an earlier version
-- loads as borderShow off (Registry: Upgrade).
Settings.Define({ key = "borderSize", code = "BS", scope = "inherit", type = "int", min = 1, max = 8, default = 1,
    offBelowMin = "borderShow" })
Settings.Define({ key = "borderColor", code = "BO", scope = "inherit", type = "color", default = { 0, 0, 0, 1 } })
Settings.Define({ key = "borderPadding", code = "BP", scope = "inherit", type = "int", min = 0, max = 8, default = 0 })
-- Soft drop shadow around the ring: strength in percent, size in pixels.
Settings.Define({ key = "shadowEnabled", code = "SE", scope = "inherit", type = "bool", default = false })
Settings.Define({ key = "shadowAlpha", code = "SA", scope = "inherit", type = "int", min = 0, max = 100, default = 50 })
Settings.Define({ key = "shadowSize", code = "SZ", scope = "inherit", type = "int", min = 1, max = 16, default = 4 })
Settings.Define({ key = "cornerRadius", code = "CR", scope = "inherit", type = "int", min = 0, max = 12, default = 0 })
-- The whole frame's opacity (Elements/Range.lua): range and out-of-combat
-- fading scale it down further.
Settings.Define({ key = "frameAlpha", code = "OA", scope = "inherit", type = "int", min = 10, max = 100, default = 100 })

-- Colors
Settings.Define({ key = "healthColorMode", code = "HM", scope = "inherit", type = "enum",
    values = { "CLASS", "REACTION", "STATIC", "GRADIENT", "THRESHOLDS" }, default = "STATIC" })
Settings.Define({ key = "healthColor", code = "HC", scope = "inherit", type = "color", default = { 0.2, 0.75, 0.3, 1 } })
-- The reaction colours (health bar and title "by reaction").
Settings.Define({ key = "reactionFriendlyColor", code = "RG", scope = "inherit", type = "color",
    default = { 0.2, 0.75, 0.3, 1 } })
Settings.Define({ key = "reactionNeutralColor", code = "RN", scope = "inherit", type = "color",
    default = { 0.9, 0.8, 0.25, 1 } })
Settings.Define({ key = "reactionHostileColor", code = "RH", scope = "inherit", type = "color",
    default = { 0.85, 0.2, 0.2, 1 } })
-- Colour of the shield's stripes; the shield darkens the bar under them.
Settings.Define({ key = "absorbColor", code = "AC", scope = "inherit", type = "color", default = { 1, 1, 1, 0.65 } })
Settings.Define({ key = "healMyColor", code = "MC", scope = "inherit", type = "color", default = { 0.3, 0.95, 0.45, 0.65 } })
Settings.Define({ key = "healOtherColor", code = "OC", scope = "inherit", type = "color", default = { 0.15, 0.65, 0.3, 0.55 } })
-- Where the shield shows: after the health fill (only where health is
-- missing, the client's own look), or from the bar's right end over the
-- health, so it also shows at full health.
Settings.Define({ key = "absorbMode", code = "AP", scope = "inherit", type = "enum", values = { "AFTER", "END" },
    default = "AFTER" })
-- Power bar colours per power type (Elements/Power.lua).
Settings.Define({ key = "powerColorMana", code = "UM", scope = "inherit", type = "color", default = { 0.25, 0.5, 1, 1 } })
Settings.Define({ key = "powerColorRage", code = "UG", scope = "inherit", type = "color", default = { 0.85, 0.2, 0.2, 1 } })
Settings.Define({ key = "powerColorFocus", code = "UF", scope = "inherit", type = "color", default = { 1, 0.5, 0.25, 1 } })
Settings.Define({ key = "powerColorEnergy", code = "UE", scope = "inherit", type = "color", default = { 1, 0.85, 0.2, 1 } })
-- CLASS: a player's bar in their class colour, everyone else's by power type.
Settings.Define({ key = "powerColorMode", code = "UT", scope = "inherit", type = "enum", values = { "TYPE", "CLASS", "GRADIENT", "THRESHOLDS" },
    default = "TYPE" })

-- Independent palettes for the two modes. The health gradient starts
-- with the original three colours. The order is also the editor order.
Settings.BAR_COLOR_KEYS = {}
Settings.PALETTES = {}
local function barColors(bar, full)
    local gradient = { selector = bar .. "ColorMode", mode = "GRADIENT" }
    local steps = { selector = bar .. "ColorMode", mode = "THRESHOLDS" }
    local function define(editor, suffix, healthCode, powerCode, value)
        local key = bar .. suffix
        local percent = type(value) == "number"
        Settings.Define({ key = key, code = bar == "health" and healthCode or powerCode, scope = "inherit",
            type = percent and "int" or "color", default = value, min = percent and 1 or nil, max = percent and 99 or nil })
        Settings.PALETTES[key] = editor
        table.insert(Settings.BAR_COLOR_KEYS, key)
    end
    define(gradient, "GradientLow", "GA", "GJ", { 0.85, 0.2, 0.2, 1 })
    define(gradient, "GradientMid", "GH", "GK", { 0.9, 0.8, 0.25, 1 })
    define(gradient, "GradientHigh", "GI", "GV", full)
    define(steps, "StepBase", "XA", "XN", { 1, 0.1, 0.1, 1 })
    define(steps, "Threshold1", "AH", "NH", 20)
    define(steps, "Step1", "XG", "XQ", { 1, 0.45, 0, 1 })
    define(steps, "Threshold2", "AI", "NI", 40)
    define(steps, "Step2", "XI", "XU", { 1, 0.9, 0.1, 1 })
    define(steps, "Threshold3", "AJ", "NJ", 70)
    define(steps, "Step3", "XJ", "XK", { unpack(full) })
end
barColors("health", { 0.2, 0.75, 0.3, 1 })
barColors("power", { 0.25, 0.5, 1, 1 })

-- Own class colours (CurseForge wish: classes hard to tell apart on a TV):
-- off, Blizzard's colours as before. Each starts at Blizzard's colour on
-- this client. Personal: every theme's set and every profile keeps them.
-- A class that is secret (target of target in combat) keeps Blizzard's.
Settings.CLASSES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }
local CLASS_CODES = { WARRIOR = "WW", PALADIN = "WN", HUNTER = "WU", ROGUE = "WR", PRIEST = "WI", SHAMAN = "WK",
    MAGE = "WM", WARLOCK = "WL", DRUID = "WD" }
-- Blizzard's colours where the client has none at load (tests).
local FALLBACK_CLASS_COLORS = { WARRIOR = { 0.78, 0.61, 0.43 }, PALADIN = { 0.96, 0.55, 0.73 },
    HUNTER = { 0.67, 0.83, 0.45 }, ROGUE = { 1, 0.96, 0.41 }, PRIEST = { 1, 1, 1 }, SHAMAN = { 0, 0.44, 0.87 },
    MAGE = { 0.25, 0.78, 0.92 }, WARLOCK = { 0.53, 0.53, 0.93 }, DRUID = { 1, 0.49, 0.04 } }
local function blizzardClassColor(class)
    local c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if c then return { c.r, c.g, c.b, 1 } end
    local f = FALLBACK_CLASS_COLORS[class]
    return { f[1], f[2], f[3], 1 }
end
Settings.Define({ key = "classColorsCustom", code = "WC", scope = "general", type = "bool", personal = true,
    default = false })
for _, class in ipairs(Settings.CLASSES) do
    Settings.Define({ key = "classColor" .. class, code = CLASS_CODES[class], scope = "general", type = "color",
        personal = true, default = blizzardClassColor(class) })
end
-- Pets in a colour by kind (health and texts coloured "by class"): one for
-- every hunter pet, one per warlock demon. Off, pets keep the reaction
-- colour as before. Elements/Health.lua tells the kinds apart.
Settings.Define({ key = "petColorsCustom", code = "WJ", scope = "general", type = "bool", personal = true,
    default = false })
Settings.Define({ key = "petColorHunter", code = "WO", scope = "general", type = "color", personal = true,
    default = { 0.67, 0.83, 0.45, 1 } })
Settings.Define({ key = "petColorImp", code = "WQ", scope = "general", type = "color", personal = true,
    default = { 1, 0.5, 0.15, 1 } })
Settings.Define({ key = "petColorVoidwalker", code = "WV", scope = "general", type = "color", personal = true,
    default = { 0.45, 0.3, 0.85, 1 } })
Settings.Define({ key = "petColorSuccubus", code = "WX", scope = "general", type = "color", personal = true,
    default = { 0.9, 0.35, 0.6, 1 } })
Settings.Define({ key = "petColorFelhunter", code = "WY", scope = "general", type = "color", personal = true,
    default = { 0.3, 0.75, 0.35, 1 } })
Settings.Define({ key = "petColorIncubus", code = "WB", scope = "general", type = "color", personal = true,
    default = { 0.65, 0.25, 0.55, 1 } })
Settings.Define({ key = "petColorFelguard", code = "WZ", scope = "general", type = "color", personal = true,
    default = { 0.55, 0.75, 0.2, 1 } })
Settings.Define({ key = "petColorDoomguard", code = "QW", scope = "general", type = "color", personal = true,
    default = { 0.75, 0.15, 0.15, 1 } })
Settings.Define({ key = "petColorInfernal", code = "QP", scope = "general", type = "color", personal = true,
    default = { 0.4, 0.8, 0.25, 1 } })

Settings.Define({ key = "globalScale", code = "SX", scope = "general", type = "int", min = 50, max = 200, default = 100 })

-- The master switch "Use unit frames": off, every unit frame counts as
-- switched off (ns.FrameEnabled), each frame's own "enabled" kept as it
-- is, so switching it back on restores them. The raid frames do not
-- depend on it.
Settings.Define({ key = "unitFrames", code = "UU", scope = "general", type = "bool", default = true })
-- The look of every unit frame, each with a whole set of settings of its
-- own (Core/Themes.lua). CLASSIC is the player's own layout. Stored by
-- index: append only.
Settings.THEMES = { "CLASSIC", "WOOD", "TECH", "PARCHMENT", "RUNESTONE", "GLASS", "COMIC", "FROST", "PIXEL", "SWISS",
    "CONSOLE", "PITWALL", "WOOD_HD", "TECH_HD", "PARCHMENT_HD", "RUNESTONE_HD", "GLASS_HD", "COMIC_HD", "FROST_HD",
    "GOBLIN", "CLASSIC2" }
Settings.Define({ key = "theme", code = "XT", scope = "general", type = "enum", values = Settings.THEMES,
    default = "CLASSIC" })
-- The theme's font beyond the unit frames: some of Blizzard's texts
-- (Core/BlizzardFonts.lua) and Platynator's nameplates
-- (Core/PlatynatorFonts.lua). Off until switched on. Personal: every
-- theme's set and every profile keeps the player's choice.
Settings.Define({ key = "themeBlizzardFonts", code = "XB", scope = "general", type = "bool", personal = true,
    default = false })
Settings.Define({ key = "themePlatynatorFont", code = "XP", scope = "general", type = "bool", personal = true,
    default = false })
-- Click-casting on the unit frames (decision 76): the raid window's
-- bindings (Raid/ClickCast.lua) on the player, pet, target, target of
-- target, focus, party member and party pet buttons. One switch on General, each
-- frame may override it. With the default bindings nothing changes.
Settings.Define({ key = "clickCast", code = "CK", scope = "inherit", type = "bool", default = true })

-- Frame layout
-- The pet's target (0.29.0), the target of target of target (0.37.0) and the
-- focus's target (0.49.0): off until switched on, so an update shows nothing new.
Settings.Define({ key = "enabled", code = "E", scope = "frame", type = "bool", default = { targettargettarget = false, focustarget = false, pettarget = false, _ = true } })
-- The player frame hidden in a party or raid (e.g. you are shown in the
-- party frames instead); the game's own visibility driver, combat included.
-- The focus frame hides while your focus is in your party or raid (the
-- focus highlight shows it there): GitHub #3.
Settings.Define({ key = "focusHideInGroup", code = "FB", scope = "frame", only = { focus = true }, type = "bool",
    default = false })
Settings.Define({ key = "playerHideInGroup", code = "HG", scope = "frame", only = { player = true }, type = "bool",
    default = false })
-- With ours off, Blizzard's frame comes back unless this is set (e.g. the
-- player shown in the party frames instead). Frames Blizzard has one of.
Settings.Define({ key = "hideBlizzardFrame", code = "HB", scope = "frame", type = "bool", default = false,
    only = { player = true, target = true, targettarget = true, pet = true, focus = true, party = true, boss = true } })
Settings.Define({ key = "width", code = "W", scope = "frame", type = "int", min = 40, max = 600,
    default = { player = 220, target = 220, focus = 160, party = 160, boss = 160, _ = 120 } })
Settings.Define({ key = "height", code = "H", scope = "frame", type = "int", min = 8, max = 200,
    default = { player = 46, target = 46, focus = 36, party = 46, boss = 36, _ = 28 } })
-- Rows, top to bottom: title, health, power; each a share of the frame
-- height, and together they fill it (Layout.Rows). A title of 0 is the
-- two-row layout.
Settings.Define({ key = "titlePercent", code = "TP", scope = "frame", type = "int", min = 0, max = 60,
    default = { player = 30, target = 30, focus = 30, party = 30, boss = 30, _ = 0 } })
Settings.Define({ key = "healthPercent", code = "HP", scope = "frame", type = "int", min = 10, max = 100,
    default = { player = 45, target = 45, focus = 45, party = 45, boss = 45, _ = 75 } })
Settings.Define({ key = "powerPercent", code = "PP", scope = "frame", type = "int", min = 0, max = 90, default = 25 })
-- The cost of the spell being cast, faded over the end of the player's
-- power bar (Elements/PowerCost.lua), on by default as on Blizzard's
-- player frame. The colour lies over the bar's own: a light veil.
local POWER_COST = { player = true }
Settings.Define({ key = "powerCostPrediction", code = "PC", scope = "frame", only = POWER_COST, type = "bool",
    default = true })
Settings.Define({ key = "powerCostColor", code = "PQ", scope = "frame", only = POWER_COST, type = "color",
    default = { 1, 1, 1, 0.45 } })
Settings.Define({ key = "powerEnabled", code = "PE", scope = "frame", type = "bool", default = true })
-- NPCs without any power (most beasts) show no empty power bar: the health
-- bar takes its row. Players always have power, so it only ever acts on NPCs.
-- Off by default: the look stays as it was until switched on.
Settings.Define({ key = "powerHideEmpty", code = "PN", scope = "frame",
    only = { target = true, targettarget = true, targettargettarget = true, focustarget = true, pettarget = true, focus = true, boss = true }, type = "bool", default = false })
Settings.Define({ key = "absorbEnabled", code = "AB", scope = "frame", type = "bool", default = true })
-- Incoming heals; the overheal lane gives the end of the health row to
-- heals past full health.
Settings.Define({ key = "healPrediction", code = "IH", scope = "frame", type = "bool", default = true })
Settings.Define({ key = "healOverflow", code = "OV", scope = "frame", type = "bool", default = false })
-- Incoming heals drawn in full, past the frame's right edge when they
-- overheal (up to one more bar width).
Settings.Define({ key = "healBeyond", code = "OB", scope = "frame", type = "bool", default = false })
-- Health and power fill from bottom to top (barVertical) and/or the other
-- way (barReverse: right to left, or top to bottom), e.g. a target frame
-- as the player's mirror image; heals, shields, spell cost, the overheal
-- lane follow (Layout.Fill); the power bar too unless powerFill says else.
Settings.Define({ key = "barVertical", code = "FV", scope = "frame", type = "bool", default = false })
Settings.Define({ key = "barReverse", code = "RV", scope = "frame", type = "bool", default = false })
-- The power bar's own fill (a druid's mana and the spell cost follow it);
-- HEALTH: as the health bar.
Settings.POWER_FILLS = { "HEALTH", "LEFT_TO_RIGHT", "RIGHT_TO_LEFT", "BOTTOM_TO_TOP", "TOP_TO_BOTTOM" }
Settings.Define({ key = "powerFill", code = "FZ", scope = "frame", type = "enum", values = Settings.POWER_FILLS,
    default = "HEALTH" })
-- With the overheal lane: the power bar ends where the health bar ends.
Settings.Define({ key = "powerMatchesHealth", code = "OM", scope = "frame", type = "bool", default = false })
-- The health and power bars narrower than their row, each in per cent of
-- it, both placed in the row by barAlign; the room beside a narrow bar
-- shows the frame's background.
Settings.Define({ key = "healthBarWidth", code = "HW", scope = "frame", type = "int", min = 20, max = 100, default = 100 })
Settings.Define({ key = "powerBarWidth", code = "PI", scope = "frame", type = "int", min = 20, max = 100, default = 100 })
Settings.Define({ key = "barAlign", code = "BJ", scope = "frame", type = "enum", values = { "LEFT", "CENTER", "RIGHT" },
    default = "LEFT" })
-- The frame's parts apart (Elements/Boxes.lua): four gaps, each the
-- room the player sees between two borders. Any gap above 0 sets every
-- part apart (title row, portrait, health, power, footer, a docked
-- castbar and threat bar), each with a border and background of its own;
-- the frame grows by the gaps. All 0: one block. Title: below the title
-- row and above the footer row; power: between health and power;
-- portrait: between portrait and bars; docked: between the frame and a
-- docked castbar or threat bar, and between those two.
Settings.Define({ key = "spacingTitle", code = "GT", scope = "frame", type = "int", min = 0, max = 8, default = 0 })
Settings.Define({ key = "spacingPower", code = "GP", scope = "frame", type = "int", min = 0, max = 8, default = 0 })
Settings.Define({ key = "spacingPortrait", code = "GQ", scope = "frame", type = "int", min = 0, max = 8, default = 0 })
Settings.Define({ key = "spacingDocked", code = "GD", scope = "frame", type = "int", min = 0, max = 8, default = 0 })
-- The parts' own border while they stand apart, independent of the
-- frame's: as the frame border's defaults (one black pixel, square). A
-- theme other than CLASSIC keeps its own border art on the parts; size,
-- colour and radius are the plain look's.
Settings.Define({ key = "boxBorderShow", code = "BU", scope = "frame", type = "bool", default = true })
Settings.Define({ key = "boxBorderSize", code = "BK", scope = "frame", type = "int", min = 1, max = 8, default = 1 })
Settings.Define({ key = "boxBorderColor", code = "BX", scope = "frame", type = "color", default = { 0, 0, 0, 1 } })
Settings.Define({ key = "boxCornerRadius", code = "BR", scope = "frame", type = "int", min = 0, max = 12, default = 0 })
-- Apart, the gaps filled: one plate in spacingFillColor behind all parts,
-- reaching spacingFillPadding past their borders, as one block with
-- seams (Elements/Boxes.lua). Off: the gaps show nothing.
Settings.Define({ key = "spacingFill", code = "GU", scope = "frame", type = "bool", default = false })
Settings.Define({ key = "spacingFillColor", code = "GW", scope = "frame", type = "color", default = { 0, 0, 0, 1 } })
Settings.Define({ key = "spacingFillPadding", code = "GC", scope = "frame", type = "int", min = 0, max = 8, default = 2 })
Settings.Define({ key = "x", code = "X", scope = "frame", type = "int", min = -4000, max = 4000,
    default = { player = -300, target = 300, targettarget = 480, targettargettarget = 604, pet = -352, pettarget = -222, focus = -300, focustarget = -152, party = -760, boss = 560, _ = 0 } })
Settings.Define({ key = "y", code = "Y", scope = "frame", type = "int", min = -4000, max = 4000,
    default = { player = -220, target = -220, targettarget = -220, targettargettarget = -220, pet = -272, pettarget = -272, focus = -120, focustarget = -120, party = 120, boss = 40, _ = 0 } })
-- The boss frames (boss1 to boss5, Units/Single.lua) stand in a column,
-- boss1 on top; x and y are the column's centre.
Settings.Define({ key = "bossSpacing", code = "BG", scope = "frame", only = { boss = true }, type = "int", min = 0,
    max = 60, default = 12 })

-- Portrait
Settings.Define({ key = "portraitMode", code = "PM", scope = "frame", type = "enum",
    values = { "OFF", "LEFT", "RIGHT", "TOP" }, default = "OFF" })
-- CLASS: a player's class icon; units without a class get the 2D picture.
Settings.Define({ key = "portraitStyle", code = "PS", scope = "frame", type = "enum",
    values = { "2D", "3D", "CLASS" }, default = "2D" })
-- The game's 2D picture is round; square crops its inner square (a CurseForge wish).
Settings.Define({ key = "portraitSquare", code = "QQ", scope = "frame", type = "bool", default = false })
-- The 2D picture mirrored: the face looks the other way (a CurseForge wish).
-- A 3D model cannot be mirrored, only turned; it faces the camera anyway.
Settings.Define({ key = "portraitMirror", code = "QI", scope = "frame", type = "bool", default = false })
-- TOP: a strip as wide as the frame between title row and health bar; the
-- frame grows by its height.
Settings.Define({ key = "portraitHeight", code = "QH", scope = "frame", type = "int", min = 10, max = 120, default = 30 })
-- The 3D model's camera: zoom in percent of the client's portrait framing,
-- and a vertical shift of the view in pixels (to bring the eyes in).
Settings.Define({ key = "portraitZoom", code = "QZ", scope = "frame", type = "int", min = 50, max = 400, default = 100 })
Settings.Define({ key = "portraitOffsetY", code = "QV", scope = "frame", type = "int", min = -100, max = 100, default = 0 })
-- Portrait aura (Elements/Portrait.lua): the unit's crowd control big on
-- its portrait, its big defensives too when asked; a CurseForge wish.
local PORTRAIT_AURA = { player = true, target = true, focus = true, party = true }
Settings.Define({ key = "portraitAura", code = "QC", scope = "frame", only = PORTRAIT_AURA, type = "bool",
    default = false })
Settings.Define({ key = "portraitAuraDefensive", code = "QK", scope = "frame", only = PORTRAIT_AURA, type = "bool",
    default = false })

-- Elite / rare marker: frames that show units other than you, your pet and
-- your party (players are never elite).
Settings.Define({ key = "eliteMarker", code = "EM", scope = "frame",
    only = { target = true, targettarget = true, targettargettarget = true, focustarget = true, pettarget = true, focus = true, boss = true }, type = "bool", default = true })
-- How: the marker (badge on the portrait, or a word without one), a thin
-- ring around the frame, gold for elites and bosses, silver for rares, or
-- always the word. Stored by index: append only.
-- Grey health bar while a creature is tapped by someone else (you get
-- no experience or loot from it), as Blizzard's target frame shows it.
Settings.Define({ key = "tapDenied", code = "TD", scope = "frame",
    only = { target = true, targettarget = true, targettargettarget = true, focustarget = true, pettarget = true, focus = true, boss = true }, type = "bool", default = true })
Settings.Define({ key = "eliteMarkerStyle", code = "EZ", scope = "frame",
    only = { target = true, targettarget = true, targettargettarget = true, focustarget = true, pettarget = true, focus = true, boss = true }, type = "enum", values = { "MARKER", "BORDER", "TEXT" },
    default = "MARKER" })
Settings.Define({ key = "eliteBorderSize", code = "EU", scope = "frame",
    only = { target = true, targettarget = true, targettargettarget = true, focustarget = true, pettarget = true, focus = true, boss = true }, type = "int", min = 1, max = 6, default = 2 })
-- Where the marker (MARKER and TEXT style) sits: AUTO, the default, is the place it
-- always had (Elements/Classification.lua); X and Y then move it from
-- there. A point on the frame instead puts the marker's own point there.
-- Stored by index: append only.
local ELITE = { target = true, targettarget = true, targettargettarget = true, focustarget = true, pettarget = true, focus = true, boss = true }
local ELITE_POINTS = { "AUTO" }
for _, point in ipairs(Settings.POINTS) do ELITE_POINTS[#ELITE_POINTS + 1] = point end
Settings.Define({ key = "eliteMarkerFramePoint", code = "MF", scope = "frame", only = ELITE, type = "enum",
    values = ELITE_POINTS, default = "AUTO" })
Settings.Define({ key = "eliteMarkerPoint", code = "MO", scope = "frame", only = ELITE, type = "enum",
    values = Settings.POINTS, default = "CENTER" })
Settings.Define({ key = "eliteMarkerX", code = "MX", scope = "frame", only = ELITE, type = "int", min = -200, max = 200,
    default = 0 })
Settings.Define({ key = "eliteMarkerY", code = "MY", scope = "frame", only = ELITE, type = "int", min = -200, max = 200,
    default = 0 })
-- Its size: the badge's, or the word's font size. 0, Automatic, is the
-- size it always had (Elements/Classification.lua).
Settings.Define({ key = "eliteMarkerSize", code = "MZ", scope = "frame", only = ELITE, type = "int", min = 0, lowest = 8,
    max = 64, default = 0, zeroText = "AUTO" })
-- The word's font size in the TEXT style, apart from the badge's: the
-- shipped profile's badge is 49. 0, Automatic: a little below the frame's.
Settings.Define({ key = "eliteTextSize", code = "ET", scope = "frame", only = ELITE, type = "int", min = 0, lowest = 8,
    max = 64, default = 0, zeroText = "AUTO" })
-- Damage and heal numbers inside the frame (Blizzard shows them on the
-- player and pet frames).
-- Not on the target of target and the pet's target: the client sends no
-- UNIT_COMBAT for them (Elements/CombatFeedback.lua).
local COMBAT_NUMBERS = { player = true, target = true, pet = true, focus = true, party = true }
Settings.Define({ key = "combatFeedback", code = "CF", scope = "frame", only = COMBAT_NUMBERS, type = "bool",
    default = { player = true, pet = true, _ = false } })
-- Their place on the frame: CENTER is where they always were (over the
-- portrait when there is one, else mid health bar); LEFT and RIGHT are the
-- health bar's edges. Plus an offset.
Settings.Define({ key = "combatFeedbackPoint", code = "CG", scope = "frame", only = COMBAT_NUMBERS, type = "enum",
    values = { "LEFT", "CENTER", "RIGHT" }, default = "CENTER" })
Settings.Define({ key = "combatFeedbackX", code = "CJ", scope = "frame", only = COMBAT_NUMBERS,
    type = "int", min = -200, max = 200, default = 0 })
Settings.Define({ key = "combatFeedbackY", code = "CM", scope = "frame", only = COMBAT_NUMBERS,
    type = "int", min = -200, max = 200, default = 0 })
-- Their font: empty is the frame's font (fontFace).
Settings.Define({ key = "combatFeedbackFont", code = "CO", scope = "frame", only = COMBAT_NUMBERS,
    type = "media", mediaKind = "font", emptyText = "FONT_OF_FRAME", default = "" })
-- The size of a plain number; a critical one is half again as big. 0,
-- Automatic, is the size it always had: half again the frame's font size.
Settings.Define({ key = "combatFeedbackSize", code = "CS", scope = "frame", only = COMBAT_NUMBERS,
    type = "int", min = 0, lowest = 6, max = 48, default = 0, zeroText = "AUTO" })
-- FRAME: the frame's outline (fontOutline).
Settings.Define({ key = "combatFeedbackOutline", code = "CU", scope = "frame", only = COMBAT_NUMBERS, type = "enum",
    values = { "FRAME", "NONE", "OUTLINE", "THICKOUTLINE", "MONOCHROME", "SOFT" }, default = "FRAME" })

-- Party block (party only)
local PARTY = { party = true }
Settings.Define({ key = "partyOrientation", code = "OR", scope = "frame", only = PARTY, type = "enum",
    values = { "VERTICAL", "HORIZONTAL" }, default = "VERTICAL" })
-- Grow the other way: up from the block's bottom edge (left from its
-- right edge when horizontal). Member 1 then sits at that edge.
Settings.Define({ key = "partyGrowReverse", code = "GR", scope = "frame", only = PARTY, type = "bool", default = false })
-- Grow from the middle: the header hangs from the block's centre line and
-- stays centred on it, whatever the number of members; off by default.
Settings.Define({ key = "partyGrowCenter", code = "GM", scope = "frame", only = PARTY, type = "bool", default = false })
-- Members in one line (a column, or a row when horizontal); the next ones
-- start a new line beside it (below it). 5: everyone in one line.
Settings.Define({ key = "partyPerLine", code = "PR", scope = "frame", only = PARTY, type = "int", min = 1, max = 5, default = 5 })
-- Tanks, healers, damage, no role: the party header's own grouping. The
-- pet list keeps the group's order (its header cannot group by this role).
Settings.Define({ key = "partySortRole", code = "SR", scope = "frame", only = PARTY, type = "bool", default = false })
Settings.Define({ key = "partySpacing", code = "GS", scope = "frame", only = PARTY, type = "int", min = 0, max = 60, default = 12 })
Settings.Define({ key = "partyShowPlayer", code = "SP", scope = "frame", only = PARTY, type = "bool", default = false })
Settings.Define({ key = "partyShowSolo", code = "SO", scope = "frame", only = PARTY, type = "bool", default = false })
-- Hidden while in a raid group (a visibility driver on the headers).
Settings.Define({ key = "partyHideInRaid", code = "HR", scope = "frame", only = PARTY, type = "bool", default = true })
-- Party pets (Units/PartyPets.lua): one small frame under each member
-- whose pet exists. Height in pixels; the width is the member's.
Settings.Define({ key = "partyShowPets", code = "PT", scope = "frame", only = PARTY, type = "bool", default = false })
Settings.Define({ key = "partyPetHeight", code = "PH", scope = "frame", only = PARTY, type = "int", min = 10, max = 60,
    default = 20 })
-- How the pets stand: LIST, their own packed list below the block; BESIDE,
-- each one next to its owner (a child of the member's button, like the
-- party targets), on the side partyPetSide.
Settings.Define({ key = "partyPetLayout", code = "PL", scope = "frame", only = PARTY, type = "enum",
    values = { "LIST", "BESIDE" }, default = "LIST" })
Settings.Define({ key = "partyPetSide", code = "PB", scope = "frame", only = PARTY, type = "enum",
    values = { "RIGHT", "LEFT" }, default = "RIGHT" })
-- Width of a pet frame; 0: the members' width.
Settings.Define({ key = "partyPetWidth", code = "PW", scope = "frame", only = PARTY, type = "int", min = 0, max = 300,
    default = 0, zeroText = "AUTO" })
-- Room between two pets in the list, and between the block and the list
-- or a member and its pet (ring to ring).
Settings.Define({ key = "partyPetGap", code = "PG", scope = "frame", only = PARTY, type = "int", min = 0, max = 40,
    default = 2 })
-- The pets' health bar texts (Units/PartyPets.lua); PARTY: the party's own.
Settings.Define({ key = "partyPetTextLeft", code = "PD", scope = "frame", only = PARTY, type = "enum", values = TEXT_TAGS,
    default = "NAME" })
local LIKE_PARTY = { "PARTY" }
for _, tag in ipairs(TEXT_TAGS) do LIKE_PARTY[#LIKE_PARTY + 1] = tag end
Settings.LIKE_PARTY_TAGS = LIKE_PARTY
Settings.Define({ key = "partyPetTextRight", code = "PF", scope = "frame", only = PARTY, type = "enum",
    values = LIKE_PARTY, default = "PARTY" })
-- The centre takes room from both sides: the party's centre text left a
-- pet's name only "...".
Settings.Define({ key = "partyPetTextCenter", code = "PO", scope = "frame", only = PARTY, type = "enum",
    values = LIKE_PARTY, default = "PARTY" })
-- Moves the whole pet list from its place below the block (positive:
-- right, up), e.g. past buffs that hang below the members.
Settings.Define({ key = "partyPetsX", code = "PJ", scope = "frame", only = PARTY, type = "int", min = -400, max = 400,
    default = 0 })
Settings.Define({ key = "partyPetsY", code = "PK", scope = "frame", only = PARTY, type = "int", min = -400, max = 400,
    default = 0 })
-- Buffs and debuffs on the pet frames: one row beside the pet, centred on
-- it, debuffs first (Units/PartyPets.lua). The members' layout does not
-- fit a frame this low: their groups landed on top of each other. Size,
-- side and offset (positive: right, up) of their own; filters and the
-- maximum are the party's.
Settings.Define({ key = "partyPetAuras", code = "PA", scope = "frame", only = PARTY, type = "bool", default = false })
Settings.Define({ key = "partyPetAuraSize", code = "PU", scope = "frame", only = PARTY, type = "int", min = 8, max = 40,
    default = 14 })
-- How many buffs and how many debuffs a pet shows; 0: as the party.
Settings.Define({ key = "partyPetAuraMax", code = "PZ", scope = "frame", only = PARTY, type = "int", min = 0, max = 16,
    default = 0, zeroText = "AUTO" })
Settings.Define({ key = "partyPetAuraSide", code = "PV", scope = "frame", only = PARTY, type = "enum",
    values = { "RIGHT", "LEFT" }, default = "RIGHT" })
Settings.Define({ key = "partyPetAuraX", code = "PX", scope = "frame", only = PARTY, type = "int", min = -200, max = 200,
    default = 2 })
Settings.Define({ key = "partyPetAuraY", code = "PY", scope = "frame", only = PARTY, type = "int", min = -200, max = 200,
    default = 0 })

-- Party targets (Units/PartyTargets.lua): what each member has targeted, a
-- small frame beside the member. Off by default (it clutters). Side: where
-- it sits, border to border; X / Y move it from there.
Settings.Define({ key = "partyTargets", code = "YA", scope = "frame", only = PARTY, type = "bool", default = false })
Settings.Define({ key = "partyTargetWidth", code = "YW", scope = "frame", only = PARTY, type = "int", min = 40, max = 300,
    default = 100 })
Settings.Define({ key = "partyTargetHeight", code = "YH", scope = "frame", only = PARTY, type = "int", min = 10, max = 60,
    default = 24 })
Settings.Define({ key = "partyTargetSide", code = "YS", scope = "frame", only = PARTY, type = "enum",
    values = { "RIGHT", "LEFT", "ABOVE", "BELOW" }, default = "RIGHT" })
-- Offset from where the side puts it, border to border (positive: right,
-- up); a small gap to the right by default.
Settings.Define({ key = "partyTargetX", code = "YX", scope = "frame", only = PARTY, type = "int", min = -200, max = 200,
    default = 4 })
Settings.Define({ key = "partyTargetY", code = "YY", scope = "frame", only = PARTY, type = "int", min = -200, max = 200,
    default = 0 })
-- The targets' health bar texts (Units/PartyTargets.lua).
Settings.Define({ key = "partyTargetTextLeft", code = "YL", scope = "frame", only = PARTY, type = "enum", values = TEXT_TAGS,
    default = "NAME" })
Settings.Define({ key = "partyTargetTextRight", code = "YR", scope = "frame", only = PARTY, type = "enum", values = TEXT_TAGS,
    default = "PERCENT" })
Settings.Define({ key = "partyTargetTextCenter", code = "YC", scope = "frame", only = PARTY, type = "enum",
    values = Settings.LIKE_PARTY_TAGS, default = "PARTY" })

-- Castbar (off by default on the player and pet frames)
local CASTBAR = { player = true, target = true, targettarget = true, targettargettarget = true, focustarget = true, pet = true, pettarget = true, focus = true, party = true,
    boss = true }
Settings.Define({ key = "castbarEnabled", code = "CE", scope = "frame", only = CASTBAR, type = "bool",
    default = { player = false, pet = false, _ = true } })
-- Party only: no castbar on your own entry (party "show yourself" or
-- "show when solo"; CurseForge 21.11.2026: the player's cast shows on
-- Blizzard's bar already). Its room stays, the members line up.
Settings.Define({ key = "castbarHideOwn", code = "CC", scope = "frame", only = { party = true },
    type = "bool", default = false })
-- Player only: conceals Blizzard's PlayerCastingBarFrame. Independent of
-- castbarEnabled -- some players want both cast bars shown at once.
Settings.Define({ key = "hideBlizzardCastbar", code = "CB", scope = "frame", only = { player = true },
    type = "bool", default = false })
-- Player only: conceals Blizzard's buff and debuff frames at the minimap
-- (BuffFrame, DebuffFrame), for those who show them on the player frame.
Settings.Define({ key = "hideBlizzardAuras", code = "BF", scope = "frame", only = { player = true },
    type = "bool", default = false })
-- Player only: right-click on one of your buffs cancels it
-- (AuraContainers.Clicks). Off by default: Shift + right-click (the aura
-- menu) cancels too, the client knows no modifiers there.
Settings.Define({ key = "cancelBuffs", code = "RC", scope = "frame", only = { player = true },
    type = "bool", default = false })
-- Single frames may detach their castbar (own mover) or lay it over their
-- portrait; party and boss castbars dock above or below each frame.
local CASTBAR_SINGLE = { player = true, target = true, targettarget = true, targettargettarget = true, focustarget = true, pet = true, pettarget = true, focus = true }
Settings.Define({ key = "castbarPosition", code = "CP", scope = "frame", only = CASTBAR_SINGLE, type = "enum",
    values = { "BELOW", "ABOVE", "DETACHED", "PORTRAIT", "INSIDE" }, default = "BELOW" })
Settings.Define({ key = "castbarDock", code = "CD", scope = "frame", only = { party = true, boss = true }, type = "enum",
    values = { "BELOW", "ABOVE" }, default = "BELOW" })
Settings.Define({ key = "castbarX", code = "CX", scope = "frame", only = CASTBAR_SINGLE, type = "int", min = -4000, max = 4000,
    default = { target = 300, targettarget = 480, targettargettarget = 604, pet = -352, pettarget = -222, focus = -300, focustarget = -152, _ = 0 } })
Settings.Define({ key = "castbarY", code = "CY", scope = "frame", only = CASTBAR_SINGLE, type = "int", min = -4000, max = 4000,
    default = { player = -160, focus = -170, _ = -300 } })
-- A detached castbar's width, icon included; 0: the frame's (a CurseForge wish).
Settings.Define({ key = "castbarWidth", code = "TA", scope = "frame", only = CASTBAR_SINGLE, type = "int", min = 0,
    max = 800, default = 0, zeroText = "AUTO" })
Settings.Define({ key = "castbarHeight", code = "CH", scope = "frame", only = CASTBAR, type = "int", min = 4, max = 60,
    default = { player = 18, target = 16, focus = 16, _ = 12 } })
Settings.Define({ key = "castbarIcon", code = "CI", scope = "frame", only = CASTBAR, type = "bool", default = true })
Settings.Define({ key = "castbarName", code = "CN", scope = "frame", only = CASTBAR, type = "bool", default = true })
-- The spell's rank after its name ("Heal (Rank 3)"): GitHub #2.
Settings.Define({ key = "castbarRank", code = "RK", scope = "frame", only = CASTBAR, type = "bool", default = false })
Settings.Define({ key = "castbarTime", code = "CT", scope = "frame", only = CASTBAR, type = "bool", default = true })
-- Latency zone on the player's castbar: where casting again is safe. END
-- is the side the bar runs out on (right for a cast, left for a channel).
local CASTBAR_LATENCY = { player = true }
Settings.Define({ key = "castbarLatency", code = "CV", scope = "frame", only = CASTBAR_LATENCY, type = "bool", default = false })
Settings.Define({ key = "castbarLatencyPoint", code = "CW", scope = "frame", only = CASTBAR_LATENCY, type = "enum",
    values = { "END", "LEFT", "RIGHT" }, default = "END" })
Settings.Define({ key = "castbarLatencyX", code = "CZ", scope = "frame", only = CASTBAR_LATENCY, type = "int", min = -200, max = 200,
    default = 0 })
-- A strip on the bar while your interrupt is ready and the cast can be
-- interrupted (Elements/Castbar.lua).
Settings.Define({ key = "castbarInterrupt", code = "CQ", scope = "frame", only = { target = true, focus = true, boss = true }, type = "bool", default = true })
-- Keeps an empty bar in place while nothing is cast, so what is anchored
-- below it does not jump.
Settings.Define({ key = "castbarAlwaysShow", code = "CA", scope = "frame", only = CASTBAR, type = "bool", default = false })

-- Texts. With a title row the name moves up there and the health bar
-- shows values.
-- Miniature party pets and targets keep the original choices. Only the
-- main frame has a template editor. Append to preserve every saved index.
local FRAME_TAGS = { unpack(TEXT_TAGS) }
FRAME_TAGS[#FRAME_TAGS + 1] = "CUSTOM"
Settings.TEXT_TAGS = FRAME_TAGS
Settings.Define({ key = "textTemplate", code = "TT", scope = "frame", type = "text", maxLetters = 120,
    default = "[level] [name] · [class]", check = ns.TextTemplate.Valid })
Settings.Define({ key = "titleText", code = "NT", scope = "frame", type = "enum", values = FRAME_TAGS,
    default = { player = "NAME_LEVEL", target = "NAME_LEVEL", party = "NAME_LEVEL", _ = "NAME" } })
-- A second title text at the row's right end (the left one ends where it
-- begins), like the left and right texts on the bars.
Settings.Define({ key = "titleTextRight", code = "NR", scope = "frame", type = "enum", values = FRAME_TAGS,
    default = "NONE" })
Settings.Define({ key = "titleColorMode", code = "NC", scope = "frame", type = "enum",
    values = { "CLASS", "REACTION", "WHITE" }, default = "CLASS" })
-- The level number: the text's colour, or by difficulty (red, orange,
-- yellow, green, grey against your level), whatever colour the line has.
Settings.Define({ key = "levelColorMode", code = "LV", scope = "frame", type = "enum",
    values = { "TEXT", "DIFFICULTY" }, default = "TEXT" })
-- "1234/1234" instead of "1234 / 1234".
Settings.Define({ key = "textCompact", code = "TC", scope = "inherit", type = "bool", default = false })
-- "3.4K" instead of "3400" (a CurseForge wish).
Settings.Define({ key = "textShortNumbers", code = "TN", scope = "inherit", type = "bool", default = false })
-- Auto follows the shared value size, which in turn follows the regular
-- font size. Existing profiles keep their shared size without migration.
local function valueFont(key, code)
    Settings.Define({ key = key, code = code, scope = "inherit", type = "int", min = 0, max = 32, default = 0,
        zeroText = "AUTO" })
end
valueFont("valueFontSize", "TV")
valueFont("healthFontSize", "YU")
valueFont("powerFontSize", "YV")
-- In "Level, class and race" the class (players) or creature type in the
-- class colour or the reaction colour; race and the rest keep theirs.
Settings.Define({ key = "infoClassColor", code = "NK", scope = "inherit", type = "bool", default = false })
-- Colour of names on the health and power bars (the name tags and INFO);
-- value texts stay white.
Settings.Define({ key = "barNameColorMode", code = "NY", scope = "frame", type = "enum",
    values = { "WHITE", "CLASS", "REACTION" }, default = "WHITE" })
Settings.Define({ key = "textHealthLeft", code = "TL", scope = "frame", type = "enum", values = FRAME_TAGS,
    default = { player = "CURRENT_MAX", target = "CURRENT_MAX", focus = "NONE", party = "NONE", _ = "NAME" } })
Settings.Define({ key = "textHealthRight", code = "TR", scope = "frame", type = "enum", values = FRAME_TAGS,
    default = { player = "PERCENT", target = "PERCENT", focus = "PERCENT", party = "PERCENT", _ = "NONE" } })
Settings.Define({ key = "textPowerLeft", code = "UL", scope = "frame", type = "enum", values = FRAME_TAGS, default = "NONE" })
Settings.Define({ key = "textPowerRight", code = "UR", scope = "frame", type = "enum", values = FRAME_TAGS,
    default = { player = "CURRENT", _ = "NONE" } })
-- A centre text on each row (Elements/Texts.lua), empty by default: while
-- one is set, the left and right texts of its row keep to their third.
Settings.Define({ key = "titleTextCenter", code = "NM", scope = "frame", type = "enum", values = FRAME_TAGS,
    default = "NONE" })
Settings.Define({ key = "textHealthCenter", code = "TM", scope = "frame", type = "enum", values = FRAME_TAGS,
    default = "NONE" })
Settings.Define({ key = "textPowerCenter", code = "UC", scope = "frame", type = "enum", values = FRAME_TAGS,
    default = "NONE" })
-- Footer row below the power bar, as wide as the frame: its own height
-- (0: none), the frame grows by it. Its values are health's, like the
-- title row's.
Settings.Define({ key = "footerHeight", code = "FY", scope = "frame", type = "int", min = 0, max = 40, default = 0 })
Settings.Define({ key = "footerTextLeft", code = "FL", scope = "frame", type = "enum", values = FRAME_TAGS,
    default = "NONE" })
Settings.Define({ key = "footerTextCenter", code = "FX", scope = "frame", type = "enum", values = FRAME_TAGS,
    default = "NONE" })
Settings.Define({ key = "footerTextRight", code = "FR", scope = "frame", type = "enum", values = FRAME_TAGS,
    default = "NONE" })
-- Each text moved from its place (a CurseForge wish): <text>X / <text>Y,
-- pixels (Elements/Texts.lua). Codes: S + a letter for X, U + one for Y.
Settings.TEXT_KEYS = { "titleText", "titleTextCenter", "titleTextRight", "textHealthLeft", "textHealthCenter",
    "textHealthRight", "textPowerLeft", "textPowerCenter", "textPowerRight", "footerTextLeft", "footerTextCenter",
    "footerTextRight" }
local TEXT_X_CODES, TEXT_Y_CODES = "BCDFGHIJKLMQ", "ABDHIJKNOPQS"
for i, key in ipairs(Settings.TEXT_KEYS) do
    Settings.Define({ key = key .. "X", code = "S" .. TEXT_X_CODES:sub(i, i), scope = "frame", type = "int",
        min = -200, max = 200, default = 0 })
    Settings.Define({ key = key .. "Y", code = "U" .. TEXT_Y_CODES:sub(i, i), scope = "frame", type = "int",
        min = -100, max = 100, default = 0 })
end

-- The border around every aura icon (plain colour on buffs, the dispel
-- colour on debuffs). General, overridable per frame.
Settings.Define({ key = "auraBorder", code = "AZ", scope = "inherit", type = "bool", default = true })
-- Its thickness in pixels.
Settings.Define({ key = "auraBorderSize", code = "AW", scope = "inherit", type = "int", min = 1, max = 6, default = 1 })
-- The time left on every aura icon, moved from the icon's centre.
Settings.Define({ key = "auraTimeX", code = "AT", scope = "inherit", type = "int", min = -32, max = 32, default = 0 })
Settings.Define({ key = "auraTimeY", code = "AU", scope = "inherit", type = "int", min = -32, max = 32, default = 0 })
-- Its size, in per cent of the icon's (the stack count stays at half).
Settings.Define({ key = "auraTimeScale", code = "AS", scope = "inherit", type = "int", min = 30, max = 100, default = 50 })
-- One short unit ("15m") instead of the client's own format ("15 min",
-- "12:45"), which can be wider than the icon.
Settings.Define({ key = "auraTimeShort", code = "AF", scope = "inherit", type = "bool", default = false })
-- Its colour: white as the client's, gold reads better on bright icons (CurseForge).
Settings.Define({ key = "auraTimeColor", code = "AQ", scope = "inherit", type = "color", default = { 1, 1, 1, 1 } })

-- Auras. Buffs and debuffs are two groups with the same settings, each
-- configured on its own. Codes: J + letter for buffs, D + letter for
-- debuffs (the letter is the same for both groups). Anchor OTHER is the
-- other group.
-- A third group on the party frames, "dispels" (codes I + letter): the
-- debuffs you can dispel, with their own size and place; while it is on,
-- the debuffs group leaves them out. Its OTHER is the debuffs.
Settings.AURA_GROUPS = { "buffs", "debuffs", "dispels" }
-- Tracking and sensing spells (Classic IDs): profession finds, hunter,
-- druid, paladin and warlock tracking. Left out by "Hide tracking".
Settings.TRACKING_SPELLS = {
    2383, 2580, 2481, -- Find Herbs, Find Minerals, Find Treasure
    1494, 19878, 19879, 19880, 19882, 19883, 19884, 19885, -- hunter: Track ...
    5225, -- druid: Track Humanoids
    5502, -- paladin: Sense Undead
    5500, -- warlock: Sense Demons
}
-- Stored by index: append only. FREE: on the screen, on a handle of its
-- own; single frames only (valueOnly): the party and boss members share a
-- scope, their auras would lie on top of each other.
Settings.FREE_AURA_SCOPES = CASTBAR_SINGLE
local AURA_ANCHORS = { "FRAME", "HEALTH", "POWER", "CASTBAR", "OTHER", "FREE" }
local DIRECTIONS = { "RIGHT", "LEFT", "UP", "DOWN" }
local AURA_SIZE = { party = 18, boss = 18, targettarget = 16, targettargettarget = 16, focustarget = 16, pet = 16, pettarget = 16, _ = 20 }
-- Own auras (cast by you, your pet or vehicle) are drawn this much bigger
-- by default.
local function ownSizes(sizes)
    local out = {}
    for scope, size in pairs(sizes) do out[scope] = math.floor(size * 1.3 + 0.5) end
    return out
end

-- suffix, code letter, definition without key, code and default.
local AURA_SETTINGS = {
    { "Enabled", "E", { type = "bool" } },
    { "OnlyMine", "M", { type = "bool" } },
    { "Dispellable", "V", { type = "bool" } },
    -- Leave out auras without a duration (tracking, stances, auras).
    { "HidePermanent", "P", { type = "bool" } },
    -- Leave out tracking and sensing spells (Settings.TRACKING_SPELLS).
    { "HideTracking", "K", { type = "bool" } },
    -- Leave out buffs lasting longer than this many minutes in all (hour
    -- potions, food, hour-long class buffs); 0 = off. The client then
    -- leaves out auras without a duration too.
    { "HideLonger", "L", { type = "int", min = 0, max = 120, zeroText = "ENUM_OFF" } },
    { "ShowTime", "T", { type = "bool" } },
    { "Anchor", "A", { type = "enum", values = AURA_ANCHORS, valueOnly = { FREE = Settings.FREE_AURA_SCOPES } } },
    { "FramePoint", "F", { type = "enum", values = Settings.POINTS } },
    { "Point", "O", { type = "enum", values = Settings.POINTS } },
    { "X", "X", { type = "int", min = -200, max = 200 } },
    { "Y", "Y", { type = "int", min = -200, max = 200 } },
    { "Growth", "G", { type = "enum", values = DIRECTIONS } },
    { "RowGrowth", "R", { type = "enum", values = DIRECTIONS } },
    { "Size", "S", { type = "int", min = 8, max = 64 } },
    { "Spacing", "D", { type = "int", min = 0, max = 20 } },
    -- Extra space between rows, on top of Spacing (room for the time left
    -- moved below an icon); 0 = rows as close as the icons in a row.
    { "RowGap", "J", { type = "int", min = 0, max = 30 } },
    -- 0 = Auto: as many as fit the frame's width (height when growing
    -- up or down).
    { "PerRow", "N", { type = "int", min = 0, max = 40, zeroText = "AUTO" } },
    { "Max", "C", { type = "int", min = 1, max = 40 } },
    -- Own auras first, in their own rows, at their own size.
    { "HighlightOwn", "H", { type = "bool" } },
    { "OwnSize", "B", { type = "int", min = 10, max = 64 } },
    -- Yours first, but in the same rows as the rest (as Shadowed Unit
    -- Frames shows them), not in rows of their own.
    { "OwnSameRow", "Z", { type = "bool" } },
    -- Where yours go with "mine first": WITH the rest (their own rows
    -- before them, or the same rows), or FREE: a block of their own,
    -- anchored to the frame by its own points and offsets, with its own
    -- growth and icons per row (same choices as the group's). The rest
    -- keep the group's place. Codes: the group's own-block letter (O for
    -- buffs, Z for debuffs) + a letter; stored by index: append only.
    { "OwnPlacement", "P", { type = "enum", values = { "WITH", "FREE" } }, true },
    { "OwnFramePoint", "E", { type = "enum", values = Settings.POINTS }, true },
    { "OwnPoint", "T", { type = "enum", values = Settings.POINTS }, true },
    { "OwnX", "H", { type = "int", min = -200, max = 200 }, true },
    { "OwnY", "U", { type = "int", min = -200, max = 200 }, true },
    { "OwnGrowth", "G", { type = "enum", values = DIRECTIONS }, true },
    { "OwnRowGrowth", "W", { type = "enum", values = DIRECTIONS }, true },
    { "OwnPerRow", "N", { type = "int", min = 0, max = 40, zeroText = "AUTO" }, true },
}

-- Debuffs sit above the frame, buffs above the debuffs; party and boss
-- auras to the right of each frame (they stack). Player buffs are off: Blizzard's buff frame
-- shows them.
local AURA_DEFAULTS = {
    buffs = {
        letter = "J",
        Enabled = { target = true, focus = true, party = true, _ = false },
        OnlyMine = { party = true, _ = false },
        HidePermanent = false,
        HideTracking = false,
        HideLonger = 0,
        ShowTime = true,
        Anchor = "OTHER",
        FramePoint = { party = "TOPRIGHT", boss = "TOPRIGHT", _ = "TOPLEFT" },
        Point = { party = "TOPLEFT", boss = "TOPLEFT", _ = "BOTTOMLEFT" },
        X = { party = 2, _ = 0 },
        Y = { party = 0, _ = 2 },
        Growth = "RIGHT",
        RowGrowth = { party = "DOWN", _ = "UP" },
        Size = AURA_SIZE, Spacing = 2, RowGap = 0, PerRow = 0,
        Max = { party = 4, targettarget = 6, targettargettarget = 6, focustarget = 6, pet = 6, pettarget = 6, _ = 16 },
        HighlightOwn = false, OwnSize = ownSizes(AURA_SIZE), OwnSameRow = false,
        -- Free, beside the frame's bottom edge (rows up): right of it, on
        -- the party left (the rest sits right of the members).
        ownLetter = "O",
        OwnPlacement = "WITH",
        OwnFramePoint = { party = "BOTTOMLEFT", _ = "BOTTOMRIGHT" },
        OwnPoint = { party = "BOTTOMRIGHT", _ = "BOTTOMLEFT" },
        OwnX = { party = -4, _ = 4 }, OwnY = 0,
        OwnGrowth = { party = "LEFT", _ = "RIGHT" }, OwnRowGrowth = "UP", OwnPerRow = 0,
    },
    debuffs = {
        letter = "D",
        Enabled = { targettarget = false, targettargettarget = false, focustarget = false, pettarget = false, _ = true },
        OnlyMine = false,
        Dispellable = false,
        HidePermanent = false,
        ShowTime = true,
        Anchor = "FRAME",
        FramePoint = { party = "TOPRIGHT", boss = "TOPRIGHT", _ = "TOPLEFT" },
        Point = { party = "TOPLEFT", boss = "TOPLEFT", _ = "BOTTOMLEFT" },
        X = { party = 8, boss = 8, _ = 0 },
        Y = { party = 0, boss = 0, _ = 2 },
        Growth = "RIGHT",
        RowGrowth = { party = "DOWN", boss = "DOWN", _ = "UP" },
        Size = AURA_SIZE, Spacing = 2, RowGap = 0, PerRow = 0,
        Max = { party = 6, boss = 6, targettarget = 6, targettargettarget = 6, focustarget = 6, pet = 6, pettarget = 6, _ = 16 },
        HighlightOwn = { target = true, focus = true, boss = true, _ = false }, OwnSize = ownSizes(AURA_SIZE),
        OwnSameRow = false,
        -- Free, beside the frame's top edge (rows down).
        ownLetter = "Z",
        OwnPlacement = "WITH",
        OwnFramePoint = { party = "TOPLEFT", _ = "TOPRIGHT" },
        OwnPoint = { party = "TOPRIGHT", _ = "TOPLEFT" },
        OwnX = { party = -4, _ = 4 }, OwnY = 0,
        OwnGrowth = { party = "LEFT", _ = "RIGHT" }, OwnRowGrowth = "DOWN", OwnPerRow = 0,
    },
    -- Off by default; when on, centred on the member.
    dispels = {
        letter = "I",
        only = { party = true },
        Enabled = false,
        ShowTime = true,
        Anchor = "FRAME",
        FramePoint = "CENTER",
        Point = "CENTER",
        X = 0,
        Y = 0,
        Growth = "RIGHT",
        RowGrowth = "DOWN",
        Size = 24, Spacing = 2, RowGap = 0, PerRow = 0,
        Max = 3,
    },
}

for _, group in ipairs(Settings.AURA_GROUPS) do
    local defaults = AURA_DEFAULTS[group]
    for _, entry in ipairs(AURA_SETTINGS) do
        local suffix, letter, template = entry[1], entry[2], entry[3]
        local prefix = entry[4] and defaults.ownLetter or defaults.letter
        -- A setting a group has no default for does not exist for it
        -- (only debuffs can be limited to dispellable ones).
        if defaults[suffix] ~= nil then
            local def = { key = group .. suffix, code = prefix .. letter, scope = "frame",
                only = defaults.only, default = defaults[suffix] }
            for k, v in pairs(template) do def[k] = v end
            Settings.Define(def)
        end
    end
end

-- A group anchored FREE (Elements/Auras.lua): its handle's centre from the
-- screen's centre.
for group, codes in pairs({ buffs = { "NA", "ND" }, debuffs = { "NE", "NF" } }) do
    Settings.Define({ key = group .. "FreeX", code = codes[1], scope = "frame", only = Settings.FREE_AURA_SCOPES,
        type = "int", min = -4000, max = 4000, default = 0 })
    Settings.Define({ key = group .. "FreeY", code = codes[2], scope = "frame", only = Settings.FREE_AURA_SCOPES,
        type = "int", min = -4000, max = 4000, default = group == "buffs" and 200 or 160 })
end

-- Buff borders by caster: yours in one colour, everyone else's in another
-- (the container's own/other groups tell them apart). Buffs only: debuff
-- borders show the dispel type.
Settings.Define({ key = "buffsCasterBorder", code = "JW", scope = "frame", type = "bool", default = false })
Settings.Define({ key = "buffsOwnBorderColor", code = "JQ", scope = "frame", type = "color",
    default = { 0.2, 0.85, 0.2, 1 } })
Settings.Define({ key = "buffsOtherBorderColor", code = "JU", scope = "frame", type = "color",
    default = { 0.85, 0.2, 0.2, 1 } })

-- Hidden auras (Core/AuraBlocklist.lua): spell IDs, "1234, 5678". The
-- account's list in General hides an aura on every frame and raid cell,
-- each frame's own list on that frame; both apply. Not inherited: a
-- frame's list adds to the account's rather than replacing it.
local BLOCKLIST = { type = "text", maxLetters = ns.AuraBlocklist.LETTERS, check = ns.AuraBlocklist.Check,
    blocklist = true, default = "" }
local function blocklist(key, code, scope)
    local def = { key = key, code = code, scope = scope }
    for k, v in pairs(BLOCKLIST) do def[k] = v end
    Settings.Define(def)
end
blocklist("auraBlockAccount", "BA", "general")
blocklist("auraBlock", "BL", "frame")
-- Others' auras shown too while "Only mine" is on (Elements/Auras.lua
-- allowSet): another warrior's Demoralizing Shout on your target. The same
-- editor, a plain list of spells (CurseForge request).
Settings.Define({ key = "auraAllow", code = "BW", scope = "frame", type = "text", maxLetters = ns.AuraBlocklist.LETTERS,
    check = ns.AuraBlocklist.Check, blocklist = true, spellList = true, listTexts = "AURA_ALLOW", default = "" })

-- On the target, optionally put listed debuffs beside your own even when
-- all other debuffs are visible.
Settings.Define({ key = "debuffsHighlightAllowed", code = "DL", scope = "frame", only = { target = true },
    type = "bool", default = false })

-- Listed buffs first in the row, whoever cast them, at a size of their own
-- (tracking, food, elixirs: a mail wish).
local HIGHLIGHT_BUFFS = { player = true, target = true }
Settings.Define({ key = "buffsHighlightAllowed", code = "JI", scope = "frame", only = HIGHLIGHT_BUFFS,
    type = "bool", default = false })
Settings.Define({ key = "buffsHighlightSize", code = "JV", scope = "frame", only = HIGHLIGHT_BUFFS,
    type = "int", min = 10, max = 64, default = 30 })

-- Totems (player only, Elements/Totems.lua): one icon per totem slot in a
-- row that hangs from the player's block (the frame and a docked castbar)
-- like an aura group. Right of the block by default: the shipped buffs
-- sit above the frame and the debuffs below the castbar.
local TOTEMS = { player = true }
Settings.Define({ key = "totemsEnabled", code = "QE", scope = "frame", only = TOTEMS, type = "bool", default = true })
Settings.Define({ key = "totemsSize", code = "QS", scope = "frame", only = TOTEMS, type = "int", min = 12, max = 64,
    default = 24 })
Settings.Define({ key = "totemsSpacing", code = "QD", scope = "frame", only = TOTEMS, type = "int", min = 0, max = 20,
    default = 3 })
-- A row (left to right) or a column (top to bottom). Stored by index:
-- append only.
Settings.Define({ key = "totemsDirection", code = "QG", scope = "frame", only = TOTEMS, type = "enum",
    values = { "HORIZONTAL", "VERTICAL" }, default = "HORIZONTAL" })
Settings.Define({ key = "totemsFramePoint", code = "QF", scope = "frame", only = TOTEMS, type = "enum",
    values = Settings.POINTS, default = "RIGHT" })
Settings.Define({ key = "totemsPoint", code = "QO", scope = "frame", only = TOTEMS, type = "enum",
    values = Settings.POINTS, default = "LEFT" })
Settings.Define({ key = "totemsX", code = "QX", scope = "frame", only = TOTEMS, type = "int", min = -400, max = 400,
    default = 6 })
Settings.Define({ key = "totemsY", code = "QY", scope = "frame", only = TOTEMS, type = "int", min = -400, max = 400,
    default = 0 })

-- The target keeps its existing row. The player opts in independently.
local COMBO = { target = true, player = true }
Settings.Define({ key = "comboPoints", code = "XE", scope = "frame", only = COMBO, type = "bool", default = { target = true, _ = false } })
Settings.Define({ key = "comboHideEmpty", code = "XH", scope = "frame", only = COMBO, type = "bool", default = true })
Settings.Define({ key = "comboShape", code = "XR", scope = "frame", only = COMBO, type = "enum",
    values = { "SQUARE", "ROUND", "SEGMENTS" }, default = "SQUARE" })
Settings.Define({ key = "comboSize", code = "XS", scope = "frame", only = COMBO, type = "int", min = 4, max = 40,
    default = 10 })
Settings.Define({ key = "comboSpacing", code = "XD", scope = "frame", only = COMBO, type = "int", min = 0, max = 20,
    default = 3 })
Settings.Define({ key = "comboColor", code = "XC", scope = "frame", only = COMBO, type = "color",
    default = { 1, 0.82, 0.1, 1 } })
Settings.Define({ key = "comboFramePoint", code = "XF", scope = "frame", only = COMBO, type = "enum",
    values = Settings.POINTS, default = "BOTTOMRIGHT" })
Settings.Define({ key = "comboPoint", code = "XO", scope = "frame", only = COMBO, type = "enum",
    values = Settings.POINTS, default = "TOPRIGHT" })
Settings.Define({ key = "comboX", code = "XX", scope = "frame", only = COMBO, type = "int", min = -400, max = 400,
    default = 0 })
Settings.Define({ key = "comboY", code = "XY", scope = "frame", only = COMBO, type = "int", min = -400, max = 400,
    default = -3 })

-- The shield watch (Elements/ShieldWatch.lua): the icons of your active
-- absorb shields (a Blizzard aura container) and the exact total of all
-- your absorbs, in a block of its own with a mover, on the player frame.
-- Off by default. The watched spells come in groups (each switchable) plus
-- your own additions (spell IDs, validated like the hidden auras). Texts:
-- the total (on by default), placed at a side of the icons, and the time
-- left (the icons' own countdown, off by default), at a side of each icon;
-- each with an offset, a font (empty: the frame's), a size (0: Automatic,
-- from the icon size), a font style (FRAME: the frame's) and a colour.
local SHIELDS = { player = true }
Settings.SHIELD_GROUPS = { "Priest", "Mage", "Warlock", "Items" }
-- Where a text sits: at that side, outside (CENTER: on it).
Settings.SHIELD_TEXT_POINTS = { "TOP", "BOTTOM", "LEFT", "RIGHT", "CENTER" }
local SHIELD_OUTLINES = { "FRAME", "NONE", "OUTLINE", "THICKOUTLINE", "MONOCHROME", "SOFT" }
local function shields(def)
    def.scope, def.only = "frame", SHIELDS
    Settings.Define(def)
end
shields({ key = "shieldsEnabled", code = "VB", type = "bool", default = false })
shields({ key = "shieldsPriest", code = "VC", type = "bool", default = true })
shields({ key = "shieldsMage", code = "VD", type = "bool", default = true })
shields({ key = "shieldsWarlock", code = "VI", type = "bool", default = true })
shields({ key = "shieldsItems", code = "VJ", type = "bool", default = true })
-- Spell IDs, "1234, 5678": more shields to watch (the hidden auras' editor).
shields({ key = "shieldsExtra", code = "VL", type = "text", maxLetters = ns.AuraBlocklist.LETTERS,
    check = ns.AuraBlocklist.Check, blocklist = true, spellList = true, default = "" })
-- The watched shields leave the frame's buffs while the watch is on.
shields({ key = "shieldsHideInBuffs", code = "VN", type = "bool", default = true })
shields({ key = "shieldsSize", code = "VO", type = "int", min = 8, max = 96, default = 32 })
shields({ key = "shieldsSpacing", code = "VP", type = "int", min = 0, max = 20, default = 4 })
-- Stored by index: append only.
shields({ key = "shieldsGrowth", code = "VQ", type = "enum", values = { "RIGHT", "LEFT", "UP", "DOWN" },
    default = "RIGHT" })
-- The block's centre, from the screen's centre (its mover).
shields({ key = "shieldsX", code = "VR", type = "int", min = -4000, max = 4000, default = -300 })
shields({ key = "shieldsY", code = "VS", type = "int", min = -4000, max = 4000, default = -140 })
-- Where the block is: free on its mover (shieldsX / Y), or on the player
-- frame (FRAME): its own point at a point of the frame, offset by
-- shieldsFrameX / Y (a small offset, not a screen position, so separate
-- settings). Stored by index: append only.
shields({ key = "shieldsAnchor", code = "KD", type = "enum", values = { "FREE", "FRAME" }, default = "FREE" })
shields({ key = "shieldsFramePoint", code = "KE", type = "enum", values = Settings.POINTS, default = "TOPLEFT" })
shields({ key = "shieldsPoint", code = "KF", type = "enum", values = Settings.POINTS, default = "BOTTOMLEFT" })
shields({ key = "shieldsFrameX", code = "KG", type = "int", min = -400, max = 400, default = 0 })
shields({ key = "shieldsFrameY", code = "KH", type = "int", min = -400, max = 400, default = 4 })
-- The total: before the icons by default (they grow away from it).
shields({ key = "shieldsTotal", code = "VT", type = "bool", default = true })
shields({ key = "shieldsTotalPoint", code = "VV", type = "enum", values = Settings.SHIELD_TEXT_POINTS,
    default = "LEFT" })
shields({ key = "shieldsTotalX", code = "VW", type = "int", min = -64, max = 64, default = -3 })
shields({ key = "shieldsTotalY", code = "VX", type = "int", min = -64, max = 64, default = 0 })
shields({ key = "shieldsTotalFont", code = "ZA", type = "media", mediaKind = "font", emptyText = "FONT_OF_FRAME",
    default = "" })
shields({ key = "shieldsTotalSize", code = "ZB", type = "int", min = 0, lowest = 6, max = 48, default = 0,
    zeroText = "AUTO" })
shields({ key = "shieldsTotalOutline", code = "ZD", type = "enum", values = SHIELD_OUTLINES, default = "FRAME" })
shields({ key = "shieldsTotalColor", code = "ZI", type = "color", default = { 1, 1, 1, 1 } })
shields({ key = "shieldsSwipe", code = "ZJ", type = "bool", default = true })
shields({ key = "shieldsTime", code = "ZK", type = "bool", default = false })
shields({ key = "shieldsTimePoint", code = "ZL", type = "enum", values = Settings.SHIELD_TEXT_POINTS,
    default = "TOP" })
shields({ key = "shieldsTimeX", code = "ZM", type = "int", min = -64, max = 64, default = 0 })
shields({ key = "shieldsTimeY", code = "ZQ", type = "int", min = -64, max = 64, default = 0 })
shields({ key = "shieldsTimeFont", code = "ZV", type = "media", mediaKind = "font", emptyText = "FONT_OF_FRAME",
    default = "" })
shields({ key = "shieldsTimeSize", code = "ZZ", type = "int", min = 0, lowest = 6, max = 48, default = 0,
    zeroText = "AUTO" })
shields({ key = "shieldsTimeOutline", code = "KA", type = "enum", values = SHIELD_OUTLINES, default = "FRAME" })
shields({ key = "shieldsTimeColor", code = "KB", type = "color", default = { 1, 1, 1, 1 } })
-- A vertical bar beside the first icon, as tall as it, that empties with
-- the absorb left (Elements/ShieldWatch.lua).
shields({ key = "shieldsBar", code = "KI", type = "bool", default = false })
shields({ key = "shieldsBarWidth", code = "KJ", type = "int", min = 2, max = 64, default = 6 })
shields({ key = "shieldsBarColor", code = "KK", type = "color", default = { 1, 0.85, 0.3, 1 } })
-- One colour, or a gradient red (bottom) to green (top) over the whole
-- height, seen as far as the fill reaches. Stored by index: append only.
-- Its own texture, plain colour by default: the frame's textures are
-- shaded grey, a white bar on them stayed grey (reported). Empty: the
-- frame's.
shields({ key = "shieldsBarTexture", code = "KW", type = "media", mediaKind = "statusbar",
    emptyText = "TEXTURE_OF_FRAME", default = "Flat" })
-- A bright layer added on the fill (additive), so it stands out.
shields({ key = "shieldsBarGlow", code = "KZ", type = "bool", default = false })
shields({ key = "shieldsBarColorMode", code = "KU", type = "enum", values = { "FIXED", "GRADIENT" }, default = "FIXED" })
-- Its look. Stored by index: append only.
shields({ key = "shieldsBarStyle", code = "KL", type = "enum", values = { "FLAT", "STRIPES", "SEGMENTS", "FRAMED" },
    default = "FLAT" })
-- 0: as tall as an icon.
shields({ key = "shieldsBarHeight", code = "KM", type = "int", min = 0, lowest = 4, max = 300, default = 0,
    zeroText = "AUTO" })
shields({ key = "shieldsBarX", code = "KN", type = "int", min = -200, max = 200, default = 0 })
shields({ key = "shieldsBarY", code = "KO", type = "int", min = -200, max = 200, default = 0 })
-- Beside the first icon (offset by shieldsBarX / Y), or free on its own
-- mover (shieldsBarFreeX / Y, its centre from the screen's). Stored by
-- index: append only.
shields({ key = "shieldsBarAnchor", code = "KP", type = "enum", values = { "ICONS", "FREE" }, default = "ICONS" })
-- At the icons: on their left or right (the offset counts from there).
-- Stored by index: append only.
shields({ key = "shieldsBarSide", code = "KV", type = "enum", values = { "LEFT", "RIGHT" }, default = "LEFT" })
shields({ key = "shieldsBarFreeX", code = "KQ", type = "int", min = -4000, max = 4000, default = -340 })
shields({ key = "shieldsBarFreeY", code = "KT", type = "int", min = -4000, max = 4000, default = -140 })

-- Combat and PvP icons on the other frames (Elements/UnitIcons.lua), off
-- by default. The combat icon sits left of the frame, the crest on its top
-- left corner.
local COMBAT_ICON = { target = true, targettarget = true, targettargettarget = true, focustarget = true, pettarget = true, focus = true, party = true,
    boss = true }
-- How the combat icons move (Elements/CombatAnimation.lua), the player's
-- included: our clashing swords (the default), a burst as they appear, a
-- steady pulse, or Blizzard's still icon.
Settings.Define({ key = "combatAnimation", code = "EA", scope = "inherit", type = "enum",
    only = { player = true, target = true, targettarget = true, targettargettarget = true, focustarget = true, pettarget = true, focus = true, party = true,
        boss = true },
    values = { "OFF", "BURST", "PULSE", "DUEL" }, default = "DUEL" })
local PVP_ICON = { player = true, target = true, targettarget = true, targettargettarget = true, focustarget = true, pettarget = true, focus = true, party = true }
for _, icon in ipairs({
    { key = "combatIcon", letter = "E", only = COMBAT_ICON, size = 18, framePoint = "LEFT", point = "RIGHT", x = -2, y = 0 },
    { key = "pvpIcon", letter = "H", only = PVP_ICON, size = 24, framePoint = "TOPLEFT", point = "CENTER", x = 0, y = 0 },
}) do
    local only, l = icon.only, icon.letter
    Settings.Define({ key = icon.key, code = l .. "E", scope = "frame", only = only, type = "bool", default = false })
    Settings.Define({ key = icon.key .. "Size", code = l .. "S", scope = "frame", only = only, type = "int",
        min = 8, max = 48, default = icon.size })
    Settings.Define({ key = icon.key .. "FramePoint", code = l .. "F", scope = "frame", only = only, type = "enum",
        values = Settings.POINTS, default = icon.framePoint })
    Settings.Define({ key = icon.key .. "Point", code = l .. "O", scope = "frame", only = only, type = "enum",
        values = Settings.POINTS, default = icon.point })
    Settings.Define({ key = icon.key .. "X", code = l .. "X", scope = "frame", only = only, type = "int",
        min = -200, max = 200, default = icon.x })
    Settings.Define({ key = icon.key .. "Y", code = l .. "Y", scope = "frame", only = only, type = "int",
        min = -200, max = 200, default = icon.y })
end

-- The hunter pet's happiness (pet only, Elements/PetHappiness.lua), on by
-- default as on Blizzard's pet frame: right of the frame.
local PET_HAPPINESS = { pet = true }
Settings.Define({ key = "petHappiness", code = "GE", scope = "frame", only = PET_HAPPINESS, type = "bool",
    default = true })
-- Only while the pet is not happy: the icon then asks for food.
Settings.Define({ key = "petHappinessHideHappy", code = "GN", scope = "frame", only = PET_HAPPINESS, type = "bool",
    default = false })
Settings.Define({ key = "petHappinessSize", code = "GZ", scope = "frame", only = PET_HAPPINESS, type = "int",
    min = 8, max = 48, default = 20 })
Settings.Define({ key = "petHappinessFramePoint", code = "GF", scope = "frame", only = PET_HAPPINESS, type = "enum",
    values = Settings.POINTS, default = "RIGHT" })
Settings.Define({ key = "petHappinessPoint", code = "GO", scope = "frame", only = PET_HAPPINESS, type = "enum",
    values = Settings.POINTS, default = "LEFT" })
Settings.Define({ key = "petHappinessX", code = "GX", scope = "frame", only = PET_HAPPINESS, type = "int",
    min = -200, max = 200, default = 2 })
Settings.Define({ key = "petHappinessY", code = "GY", scope = "frame", only = PET_HAPPINESS, type = "int",
    min = -200, max = 200, default = 0 })

-- The time until the player's PvP flag runs out (Elements/UnitIcons.lua),
-- left of the crest's place; on, as on Blizzard's player frame.
Settings.Define({ key = "pvpTimer", code = "HT", scope = "frame", only = { player = true }, type = "bool",
    default = true })

-- The PvP crest on flagged NPCs too (city guards, faction NPCs): attacking
-- one flags you. On by default; flagged elite guards then show the crest
-- in the elite marker's corner as well (move one of them if they clash).
Settings.Define({ key = "pvpIconNPC", code = "HN", scope = "frame",
    only = { target = true, targettarget = true, targettargettarget = true, focustarget = true, pettarget = true, focus = true, boss = true }, type = "bool", default = true })

-- Status icons (player only, Elements/StatusIcons.lua): Blizzard's combat
-- and resting icons in a row on the player's health bar, centred on it by
-- default (above the bar's texts).
local STATUS = { player = true }
Settings.Define({ key = "statusCombat", code = "ZC", scope = "frame", only = STATUS, type = "bool", default = true })
Settings.Define({ key = "statusResting", code = "ZR", scope = "frame", only = STATUS, type = "bool", default = true })
Settings.Define({ key = "statusSize", code = "ZS", scope = "frame", only = STATUS, type = "int", min = 10, max = 48,
    default = 22 })
Settings.Define({ key = "statusFramePoint", code = "ZF", scope = "frame", only = STATUS, type = "enum",
    values = Settings.POINTS, default = "CENTER" })
Settings.Define({ key = "statusPoint", code = "ZO", scope = "frame", only = STATUS, type = "enum",
    values = Settings.POINTS, default = "CENTER" })
Settings.Define({ key = "statusX", code = "ZX", scope = "frame", only = STATUS, type = "int", min = -400, max = 400,
    default = 0 })
Settings.Define({ key = "statusY", code = "ZY", scope = "frame", only = STATUS, type = "int", min = -400, max = 400,
    default = 0 })

-- Raid target markers (Elements/RaidMarker.lua): on every frame, centred
-- on the frame's top edge by default, clear of the class badge on the top
-- right corner.
Settings.Define({ key = "raidMarker", code = "RE", scope = "frame", type = "bool", default = true })
Settings.Define({ key = "raidMarkerSize", code = "RS", scope = "frame", type = "int", min = 8, max = 64,
    default = { targettarget = 16, targettargettarget = 16, focustarget = 16, pet = 16, pettarget = 16, _ = 20 } })
Settings.Define({ key = "raidMarkerFramePoint", code = "RF", scope = "frame", type = "enum",
    values = Settings.POINTS, default = "TOP" })
Settings.Define({ key = "raidMarkerPoint", code = "RO", scope = "frame", type = "enum",
    values = Settings.POINTS, default = "CENTER" })
Settings.Define({ key = "raidMarkerX", code = "RX", scope = "frame", type = "int", min = -200, max = 200,
    default = 0 })
Settings.Define({ key = "raidMarkerY", code = "RY", scope = "frame", type = "int", min = -200, max = 200,
    default = 0 })

-- Group icons (player and party, Elements/GroupIcons.lua): leader or
-- assistant, ready check and incoming resurrection, each group on its own
-- switch, in one row at the frame's top left corner by default.
local GROUP = { player = true, party = true }
Settings.Define({ key = "groupLeader", code = "LL", scope = "frame", only = GROUP, type = "bool", default = true })
Settings.Define({ key = "groupReadyCheck", code = "LR", scope = "frame", only = GROUP, type = "bool", default = true })
Settings.Define({ key = "groupResurrect", code = "LZ", scope = "frame", only = GROUP, type = "bool", default = true })
Settings.Define({ key = "groupSummon", code = "LM", scope = "frame", only = GROUP, type = "bool", default = true })
Settings.Define({ key = "groupPhase", code = "LP", scope = "frame", only = GROUP, type = "bool", default = true })
-- The assigned role (tank, healer, damage) as a fourth icon in the row, in
-- the raid cells' art; off by default.
Settings.Define({ key = "groupRole", code = "LG", scope = "frame", only = GROUP, type = "bool", default = false })
-- Whose art the role is in, the ROLE text's on these frames too: ours or
-- Blizzard's (Elements/GroupIcons.lua). Stored by index: append only.
Settings.ROLE_STYLES = { "FOREVER", "BLIZZARD" }
Settings.Define({ key = "groupRoleStyle", code = "LI", scope = "frame", only = GROUP, type = "enum",
    values = Settings.ROLE_STYLES, default = "FOREVER" })
-- The role on a corner of the portrait instead of in the row, while the
-- frame shows one (Elements/GroupIcons.lua); off by default.
Settings.Define({ key = "groupRolePortrait", code = "LQ", scope = "frame", only = GROUP, type = "bool",
    default = false })
-- The role there: its size (0, Auto: groupIconSize), its point on the
-- portrait (AUTO: the corner per portrait mode, Elements/GroupIcons.lua)
-- and an offset from it. Stored by index: append only.
local ROLE_POINTS = { "AUTO" }
for _, point in ipairs(Settings.POINTS) do ROLE_POINTS[#ROLE_POINTS + 1] = point end
Settings.Define({ key = "groupRoleSize", code = "LA", scope = "frame", only = GROUP, type = "int", min = 0, lowest = 8,
    max = 64, default = 0, zeroText = "AUTO" })
Settings.Define({ key = "groupRolePortraitPoint", code = "LT", scope = "frame", only = GROUP, type = "enum",
    values = ROLE_POINTS, default = "AUTO" })
Settings.Define({ key = "groupRoleX", code = "LH", scope = "frame", only = GROUP, type = "int", min = -200, max = 200,
    default = 0 })
Settings.Define({ key = "groupRoleY", code = "LJ", scope = "frame", only = GROUP, type = "int", min = -200, max = 200,
    default = 0 })
-- The leader's crown out of the row, at its own point on the frame (the
-- row keeps the rest); off by default.
Settings.Define({ key = "groupLeaderApart", code = "LD", scope = "frame", only = GROUP, type = "bool", default = false })
Settings.Define({ key = "groupLeaderPoint", code = "LE", scope = "frame", only = GROUP, type = "enum",
    values = Settings.POINTS, default = "TOPLEFT" })
Settings.Define({ key = "groupLeaderX", code = "LU", scope = "frame", only = GROUP, type = "int", min = -200, max = 200,
    default = 0 })
Settings.Define({ key = "groupLeaderY", code = "LK", scope = "frame", only = GROUP, type = "int", min = -200, max = 200,
    default = 0 })
Settings.Define({ key = "groupIconSize", code = "LS", scope = "frame", only = GROUP, type = "int", min = 8, max = 48,
    default = 16 })
Settings.Define({ key = "groupIconFramePoint", code = "LF", scope = "frame", only = GROUP, type = "enum",
    values = Settings.POINTS, default = "TOPLEFT" })
Settings.Define({ key = "groupIconPoint", code = "LO", scope = "frame", only = GROUP, type = "enum",
    values = Settings.POINTS, default = "LEFT" })
Settings.Define({ key = "groupIconX", code = "LX", scope = "frame", only = GROUP, type = "int", min = -200, max = 200,
    default = 2 })
Settings.Define({ key = "groupIconY", code = "LY", scope = "frame", only = GROUP, type = "int", min = -200, max = 200,
    default = 0 })

-- Range fading (Elements/Range.lua): party members and their pets, the
-- target, its target, the focus and the pet at a lower opacity while out
-- of range.
local RANGE = { party = true, target = true, focus = true, pet = true, targettarget = true, targettargettarget = true, focustarget = true, pettarget = true,
    boss = true }
-- On everywhere: every class measures enemies, by a spell or in yards.
Settings.Define({ key = "rangeFade", code = "VE", scope = "frame", only = RANGE, type = "bool", default = true })
-- The opacity: once in General for every frame, overridable per frame.
Settings.Define({ key = "rangeAlpha", code = "VA", scope = "inherit", only = RANGE, type = "int", min = 0, max = 100,
    default = 50 })
-- How range is measured, for friends and for enemies (General only):
-- AUTO is the spell, or yards when there is none; SPELL the spell only;
-- YARDS the distance in yards; OFF: units of that reaction never fade.
-- Stored by index: append only.
-- The spell fields take a name or a spell ID; empty is the class's own
-- (Range.CLASS_SPELLS).
local RANGE_MODES = { "AUTO", "SPELL", "YARDS", "OFF" }
Settings.Define({ key = "rangeFriendlyMode", code = "VG", scope = "general", type = "enum", values = RANGE_MODES,
    default = "AUTO" })
Settings.Define({ key = "rangeFriendlySpell", code = "VF", scope = "general", type = "text", default = "" })
Settings.Define({ key = "rangeFriendlyYards", code = "VY", scope = "general", type = "int", min = 5, max = 40,
    default = 40 })
Settings.Define({ key = "rangeHostileMode", code = "VK", scope = "general", type = "enum", values = RANGE_MODES,
    default = "AUTO" })
Settings.Define({ key = "rangeHostileSpell", code = "VH", scope = "general", type = "text", default = "" })
Settings.Define({ key = "rangeHostileYards", code = "VZ", scope = "general", type = "int", min = 5, max = 40,
    default = 30 })

-- Threat glow (Elements/Threat.lua): the unit's own threat on the player,
-- party and pet frames, your threat on it on the others.
Settings.Define({ key = "threatGlow", code = "TH", scope = "frame", type = "bool",
    default = { player = true, party = true, _ = false } })
-- Weapon enchants (poisons, sharpening stones, Rockbiter Weapon ...) with
-- the player's buffs: not auras, the aura container shows them as item
-- enchantments before the buffs (Elements/AuraContainers.lua).
Settings.Define({ key = "weaponEnchants", code = "WE", scope = "frame", only = { player = true }, type = "bool",
    default = true })
-- At the start of the buffs' first row instead of a row of their own
-- (CurseForge wish): the container's "lead" group keeps the room free
-- (Elements/AuraContainers.lua); the further rows start at the anchor.
Settings.Define({ key = "weaponEnchantsSameRow", code = "WS", scope = "frame", only = { player = true },
    type = "bool", default = false })
-- Threat bar (Elements/ThreatBar.lua): your threat on your target, as a
-- row below the player frame (and its docked castbar); on the pet's
-- target frame the pet's threat there. Warn: the share at which it turns
-- yellow. Solo: shown without a group too.
local PLAYER = { player = true }
local THREAT = { player = true, pettarget = true }
Settings.Define({ key = "threatBar", code = "TB", scope = "frame", only = THREAT, type = "bool",
    default = { pettarget = true, _ = false } })
Settings.Define({ key = "threatBarHeight", code = "TZ", scope = "frame", only = THREAT, type = "int", min = 6, max = 30,
    default = 12 })
Settings.Define({ key = "threatBarWarn", code = "TW", scope = "frame", only = THREAT, type = "int", min = 50, max = 99,
    default = 80 })
Settings.Define({ key = "threatBarSolo", code = "TS", scope = "frame", only = PLAYER, type = "bool", default = false })
-- On the pet's target frame: the pet's role (ThreatBar.PetRole).
Settings.Define({ key = "threatBarRole", code = "TO", scope = "frame", only = THREAT, type = "enum",
    values = { "AUTO", "TANK", "DPS" }, default = "AUTO" })
-- Target highlight (Elements/TargetHighlight.lua): the party member you
-- have targeted gets a bright band; its pets follow the party setting.
Settings.Define({ key = "targetHighlight", code = "TG", scope = "frame", only = { party = true }, type = "bool",
    default = true })
Settings.Define({ key = "targetHighlightColor", code = "TK", scope = "inherit", only = { party = true }, type = "color",
    default = { 1, 1, 1, 0.9 } })
-- The band's thickness in pixels.
Settings.Define({ key = "targetHighlightSize", code = "TJ", scope = "frame", only = { party = true }, type = "int",
    min = 1, max = 12, default = 3 })
-- Focus highlight (GitHub #3): the same band for your focus, off by default.
Settings.Define({ key = "focusHighlight", code = "FG", scope = "frame", only = { party = true }, type = "bool",
    default = false })
Settings.Define({ key = "focusHighlightColor", code = "FJ", scope = "frame", only = { party = true }, type = "color",
    default = { 0.75, 0.35, 1, 0.9 } })
Settings.Define({ key = "focusHighlightSize", code = "QJ", scope = "frame", only = { party = true }, type = "int",
    min = 1, max = 12, default = 3 })
-- The frame under the mouse lights up (Elements/HoverHighlight.lua).
Settings.Define({ key = "hoverHighlight", code = "HV", scope = "frame", type = "bool", default = false })
-- Player frame out of combat (Elements/CombatFade.lua): faded to this
-- opacity while idle.
Settings.Define({ key = "playerFadeOOC", code = "WF", scope = "frame", only = { player = true }, type = "bool",
    default = false })
Settings.Define({ key = "playerFadeAlpha", code = "WA", scope = "frame", only = { player = true }, type = "int",
    min = 0, max = 100, default = 25 })
-- A druid's mana while shapeshifted: a strip along the bottom of the power
-- bar (Elements/DruidMana.lua).
Settings.Define({ key = "druidMana", code = "MD", scope = "frame", only = { player = true }, type = "bool",
    default = true })
Settings.Define({ key = "druidManaSplit", code = "DI", scope = "frame", only = { player = true },
    type = "bool", default = false })
Settings.Define({ key = "druidManaWidth", code = "DW", scope = "frame", only = { player = true },
    type = "int", min = 15, max = 75, default = 35 })
Settings.Define({ key = "druidManaHeight", code = "MH", scope = "frame", only = { player = true }, type = "int",
    min = 2, max = 20, default = 4 })
-- The five-second rule on the player's mana bar (Elements/FiveSecondRule.lua):
-- after a spell that costs mana, a spark runs across the power bar in 5 s;
-- optional a countdown text and a dimmed fill. On with the spark by default
-- (it shows only while the rule runs).
local FSR = { player = true }
Settings.Define({ key = "fsrEnabled", code = "FE", scope = "frame", only = FSR, type = "bool", default = true })
Settings.Define({ key = "fsrSpark", code = "FK", scope = "frame", only = FSR, type = "bool", default = true })
Settings.Define({ key = "fsrSparkDirection", code = "FD", scope = "frame", only = FSR, type = "enum",
    values = { "LEFT_TO_RIGHT", "RIGHT_TO_LEFT" }, default = "LEFT_TO_RIGHT" })
Settings.Define({ key = "fsrSparkWidth", code = "FW", scope = "frame", only = FSR, type = "int", min = 2, max = 16,
    default = 3 })
-- The spark's colour (a warm glow by default).
Settings.Define({ key = "fsrSparkColor", code = "FC", scope = "frame", only = FSR, type = "color",
    default = { 1, 0.9, 0.5, 1 } })
Settings.Define({ key = "fsrText", code = "FT", scope = "frame", only = FSR, type = "bool", default = false })
Settings.Define({ key = "fsrTextPoint", code = "FP", scope = "frame", only = FSR, type = "enum",
    values = { "LEFT", "CENTER", "RIGHT" }, default = "CENTER" })
-- The last second in tenths (0.9 ... 0.1).
Settings.Define({ key = "fsrTextTenths", code = "FN", scope = "frame", only = FSR, type = "bool", default = true })
Settings.Define({ key = "fsrDim", code = "FM", scope = "frame", only = FSR, type = "bool", default = false })
-- The fill's opacity during the rule (%).
Settings.Define({ key = "fsrDimAlpha", code = "FA", scope = "frame", only = FSR, type = "int", min = 0, max = 100,
    default = 70 })
-- Independent player alerts. Both are opt-in. Icon 0 selects the shipped
-- potion. The enum order and profile codes are permanent.
local PLAYER_WARNING = { player = true }
local function warning(def)
    def.scope, def.only = "frame", PLAYER_WARNING
    Settings.Define(def)
end
warning({ key = "healthWarn", code = "OD", type = "bool", default = false })
warning({ key = "healthWarnBelow", code = "OF", type = "int", min = 5, max = 90, default = 30 })
warning({ key = "healthWarnOutOfCombat", code = "OO", type = "bool", default = false })
warning({ key = "healthWarnShow", code = "OI", type = "enum", values = { "ICON_TEXT", "ICON", "TEXT" },
    default = "ICON_TEXT" })
warning({ key = "healthWarnIcon", code = "OJ", type = "int", icon = "Interface\\Icons\\INV_Potion_54", min = 0, max = 2147483647, default = 0,
    zeroText = "HEALTH_WARN_ICON_DEFAULT" })
warning({ key = "healthWarnSize", code = "OK", type = "int", min = 16, max = 128, default = 40 })
warning({ key = "healthWarnFontSize", code = "OL", type = "int", min = 8, max = 48, default = 18 })
warning({ key = "healthWarnColor", code = "OQ", type = "color", default = { 1, 0.2, 0.2, 1 } })
warning({ key = "healthWarnPulse", code = "OS", type = "bool", default = true })
warning({ key = "healthWarnEdge", code = "OZ", type = "bool", default = false })
warning({ key = "healthWarnX", code = "OX", type = "int", min = -4000, max = 4000, default = 0 })
warning({ key = "healthWarnY", code = "OY", type = "int", min = -4000, max = 4000, default = 224 })

warning({ key = "manaWarn", code = "MB", type = "bool", default = false })
warning({ key = "manaWarnBelow", code = "ME", type = "int", min = 5, max = 90, default = 20 })
warning({ key = "manaWarnGroupOnly", code = "MG", type = "bool", default = false })
-- In combat only, unless this is on.
warning({ key = "manaWarnOutOfCombat", code = "MT", type = "bool", default = false })
warning({ key = "manaWarnShow", code = "MI", type = "enum", values = { "ICON_TEXT", "ICON", "TEXT" },
    default = "ICON_TEXT" })
warning({ key = "manaWarnIcon", code = "MJ", type = "int", icon = "Interface\\Icons\\INV_Potion_76", min = 0, max = 2147483647, default = 0,
    zeroText = "MANA_WARN_ICON_DEFAULT" })
warning({ key = "manaWarnSize", code = "MK", type = "int", min = 16, max = 128, default = 40 })
warning({ key = "manaWarnFontSize", code = "ML", type = "int", min = 8, max = 48, default = 18 })
warning({ key = "manaWarnColor", code = "MM", type = "color", default = { 0.35, 0.6, 1, 1 } })
warning({ key = "manaWarnPulse", code = "MN", type = "bool", default = true })
-- A glow along the screen's edges, in the warning's colour, with it.
warning({ key = "manaWarnEdge", code = "EG", type = "bool", default = false })
-- Fading in and out, over manaWarnFadeTime tenths of a second.
warning({ key = "manaWarnFade", code = "QA", type = "bool", default = true })
warning({ key = "manaWarnFadeTime", code = "QB", type = "int", min = 1, max = 30, default = 3 })
-- A line to the group's chat each time it comes up.
warning({ key = "manaWarnChat", code = "MP", type = "bool", default = false })
-- A sound each time it comes up (Elements/ManaWarning.lua SOUNDS).
warning({ key = "manaWarnSound", code = "QM", type = "enum", values = { "NONE", "RAID_WARNING", "READY_CHECK", "ALARM", "WHISPER" },
    default = "NONE" })
-- A click on it (with manaWarnClickKey held): the chat line, or an item, a
-- spell or a macro text (manaWarnClickWhat) through a secure button.
warning({ key = "manaWarnClick", code = "MU", type = "enum", values = { "NONE", "CHAT", "ITEM", "SPELL", "MACRO" },
    default = "NONE" })
warning({ key = "manaWarnClickKey", code = "MV", type = "enum", values = { "NONE", "SHIFT", "CTRL", "ALT" },
    default = "SHIFT" })
warning({ key = "manaWarnClickWhat", code = "MW", type = "text", maxLetters = 255, default = "" })
-- The block's centre, from the screen's centre (its mover).
warning({ key = "manaWarnX", code = "MQ", type = "int", min = -4000, max = 4000, default = 0 })
warning({ key = "manaWarnY", code = "MR", type = "int", min = -4000, max = 4000, default = 160 })
-- Back in full while you have a target: see your resources before a pull.
Settings.Define({ key = "playerFadeTarget", code = "WT", scope = "frame", only = { player = true }, type = "bool",
    default = true })
-- Back in full while hurt (the health below full); on by default. Off,
-- health is not looked at.
Settings.Define({ key = "playerFadeHurt", code = "WH", scope = "frame", only = { player = true }, type = "bool",
    default = true })
-- Never faded in a party or raid: a healer healing by mouse-over without a
-- target still sees the frame. Off by default.
Settings.Define({ key = "playerFadeGroup", code = "WG", scope = "frame", only = { player = true }, type = "bool",
    default = false })
-- The pet frame fades with it (the same opacity); off by default.
Settings.Define({ key = "playerFadePet", code = "WP", scope = "frame", only = { player = true }, type = "bool",
    default = false })

-- The party's healer helpers, as the raid cells have them (the raid
-- registry's settings of the same names, Raid/Cell.lua maps them there):
-- your HoTs still to come after the incoming heals (Raid/CellHots.lua),
-- the power bar red below a mana share (Raid/CellLowMana.lua), boss
-- debuffs and crowd control first among the debuffs (Elements/
-- AuraContainers.lua).
local PARTY = { party = true }
Settings.Define({ key = "hotPrediction", code = "YJ", scope = "frame", only = PARTY, type = "bool", default = true })
Settings.Define({ key = "hotColor", code = "YK", scope = "frame", only = PARTY, type = "color",
    default = { 0.55, 1, 0.45, 0.55 } })
Settings.Define({ key = "lowManaWarn", code = "YM", scope = "frame", only = PARTY, type = "bool", default = true })
Settings.Define({ key = "lowManaBelow", code = "YN", scope = "frame", only = PARTY, type = "int", min = 5, max = 60,
    default = 20 })
Settings.Define({ key = "lowManaPulse", code = "YO", scope = "frame", only = PARTY, type = "bool", default = true })
Settings.Define({ key = "debuffsPriority", code = "YQ", scope = "frame", only = PARTY, type = "bool", default = true })

-- Dispel highlight (Elements/Dispel.lua): the border of the player and
-- party frames tints while the unit has a debuff you can dispel.
Settings.Define({ key = "dispelHighlight", code = "HD", scope = "frame", only = { player = true, party = true },
    type = "bool", default = true })
-- The tinted border pulses (Elements/Pulse.lua); asked for on CurseForge.
Settings.Define({ key = "dispelPulse", code = "HU", scope = "frame", only = { player = true, party = true },
    type = "bool", default = false })

-- Minimap button (Options/MinimapButton.lua): General only. The angle
-- around the minimap in degrees, counter-clockwise from the right (225:
-- bottom left, LibDBIcon's default); set by dragging the button.
Settings.Define({ key = "minimapShow", code = "MS", scope = "general", type = "bool", default = true })
Settings.Define({ key = "minimapAngle", code = "MA", scope = "general", type = "int", min = 0, max = 359,
    default = 225 })

-- Language of every text (Core/Locale.lua): AUTO follows the game. Stored
-- by index: append only. Personal: an imported profile keeps the reader's
-- own language (Config.Import). inNav: its control sits at the bottom of
-- the options window's navigation, on no page.
Settings.Define({ key = "language", code = "LN", scope = "general", type = "enum", personal = true, inNav = true,
    values = { "AUTO", "enUS", "deDE", "esES", "frFR", "koKR", "zhCN", "zhTW" }, default = "AUTO" })
