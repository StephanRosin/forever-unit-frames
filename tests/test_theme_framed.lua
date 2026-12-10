-- The framed themes Goblin (LibForeverThemes 10) and Classic 2.0 (14): a
-- material frame outside the ring with the ornaments on its corners, light
-- outlined texts; no banner on a unit frame, but on the Smart Buffs window
-- (Goblin's stripes, Classic 2.0's stretched band). Classic afterwards: no
-- frame, no banner.
local M = H.M
local ns = H.LoadAddon()
_G.ForeverUnitFramesDB = nil
M.units.player = { name = "Me", class = "PRIEST", className = "Priest", isPlayer = true, auras = {} }
M.FireEvent("PLAYER_LOGIN")
M.RunTimers()
local Themes = ns.Themes
local f = ns.Frames.player
local function file(tex) return tex._texture and tex._texture:match("[^\\]+$") end
local function rgb(c) return string.format("%.3f,%.3f,%.3f", c[1], c[2], c[3]) end
local function restyle()
    M.RunTimers()
    ns.Single.StyleAll(f)
    ns.Texts.Update(f)
end

-- Its files ship with the library.
local art = Themes.SPECS.GOBLIN.art
for _, name in ipairs({ art.frame, art.banner }) do
    H.checkTrue("goblin: " .. name .. ".tga shipped", H.ReadFile("Libs/LibForeverThemes/Media/Themes/" .. name .. ".tga"))
end
for _, code in ipairs({ "enUS", "deDE", "esES", "frFR", "koKR" }) do
    local L = ns.Locales[code]
    H.checkTrue(code .. " goblin: named", L.ENUM_theme_GOBLIN and L.RAID_ENUM_cellTheme_GOBLIN)
    local colour = L["THEME_COLOR_GOBLIN_" .. Themes.Colors("GOBLIN")[1]]
    H.checkTrue(code .. " goblin: colour named", colour and not colour:find("ß"))
end

-- Goblin: copper frame on four sides outside the ring, rivets on its
-- corners, light outlined texts (its soot is dark).
H.checkTrue("goblin: switch", Themes.Switch("GOBLIN"))
restyle()
local framed = 0
for _, strip in ipairs(f.themeFrame) do
    if strip:IsShown() and file(strip) == "GoblinCopper" then framed = framed + 1 end
end
H.check("goblin: copper frame on four sides", framed, 4)
local extent = ns.Border.Extent("player")
local _, _, _, x, y = f.themeFrame[1]:GetPoint(1)
H.check("goblin: frame outside the ring", x .. "/" .. y, -(extent + 5) .. "/" .. (extent + 5))
H.check("goblin: block frame waits for a docked castbar", f.themeBlockFrame[1]:IsShown(), false)
H.check("goblin: no banner on a unit frame", f.themeBanner, nil)
H.check("goblin: rivets", file(f.themeOrnaments[1]), "Rivet")
H.check("goblin: light name, outlined", select(3, f.texts.title:GetFont()), "OUTLINE")

-- Classic 2.0: hammered gold frame as wide as Goblin's, gold corners 1.4
-- times Goblin's, a 1 px ring in its rim colour, Friz, its own bar.
for _, name in ipairs({ "Classic2Frame", "Classic2Banner", "Classic2Corner", "Classic2Back" }) do
    H.checkTrue("classic 2.0: " .. name .. ".tga shipped", H.ReadFile("Libs/LibForeverThemes/Media/Themes/" .. name .. ".tga"))
end
local NAMES = { enUS = { "Classic 2.0", "Gold" }, deDE = { "Klassisch 2.0", "Gold" }, esES = { "Clásico 2.0", "Oro" },
    frFR = { "Classique 2.0", "Or" }, koKR = { "클래식 2.0", "골드" } }
for code, n in pairs(NAMES) do
    local L = ns.Locales[code]
    H.check(code .. " classic 2.0: named", L.ENUM_theme_CLASSIC2 .. "/" .. L.RAID_ENUM_cellTheme_CLASSIC2 .. "/"
        .. L.THEME_COLOR_CLASSIC2_GOLD, n[1] .. "/" .. n[1] .. "/" .. n[2])
end
H.checkTrue("classic 2.0: switch", Themes.Switch("CLASSIC2"))
restyle()
framed = 0
for _, strip in ipairs(f.themeFrame) do
    if strip:IsShown() and file(strip) == "Classic2Frame" then framed = framed + 1 end
end
H.check("classic 2.0: gold frame on four sides", framed, 4)
extent = ns.Border.Extent("player")
_, _, _, x, y = f.themeFrame[1]:GetPoint(1)
H.check("classic 2.0: frame as wide as Goblin's", x .. "/" .. y, -(extent + 5) .. "/" .. (extent + 5))
local corners = 0
for _, o in ipairs(f.themeOrnaments) do
    if o:IsShown() and file(o) == "Classic2Corner" and o:GetWidth() == 13 then corners = corners + 1 end
end
H.check("classic 2.0: four gold corners, 13 px", corners, 4)
local C = ns.Config
H.check("classic 2.0: ring", C.Get("player", "borderStyle") .. " " .. C.Get("player", "borderSize") .. " "
    .. table.concat(C.Get("player", "borderColor"), ","), "FLAT 1 0.55,0.4,0.16,1")
H.check("classic 2.0: Friz", C.Get("player", "fontFace"), "Friz Quadrata")
H.check("classic 2.0: its bar", ns.Media.StatusBar(C.Get("player", "barTexture")):match("[^\\]+$"), "Classic2Bar")
H.check("classic 2.0: no banner on a unit frame", f.themeBanner, nil)

H.checkTrue("classic: switch", Themes.Switch("CLASSIC"))
restyle()
H.check("classic: no frame", f.themeFrame[1]:IsShown(), false)

-- The Smart Buffs window (raid test mode shows it): Goblin's stripes in
-- the padding, the title and the blocks where they were.
local RC, Win = ns.RaidConfig, ns.RaidBuffWindow
M.known[1243] = true
ns.RaidTestMode.Set(true)
M.Tick(1)
local w = Win.frame
local plainTop = Win.Top()
RC.Set("general", "cellTheme", "GOBLIN")
M.Tick(1)
local banner = w.themeBanner
H.check("window goblin: stripes 5 high, repeating", file(banner.band) .. " " .. banner.band:GetHeight() .. " "
    .. tostring(banner.band._horizTile), "GoblinHazard 5 true")
H.check("window goblin: no ends", banner.ends[1]:IsShown(), false)
H.check("window goblin: title in place, light", select(4, Win.title:GetPoint(1)) .. " "
    .. rgb({ Win.title:GetTextColor() }), Win.PADDING .. " 0.900,0.900,0.900")
H.check("window goblin: the rule", Win.rule:IsShown(), true)
H.check("window goblin: blocks where they were", Win.Top(), plainTop)
-- Classic 2.0: its slate band stretched over the whole header, the
-- title gold on it, the blocks below it.
RC.Set("general", "cellTheme", "CLASSIC2")
M.Tick(1)
H.check("window classic 2.0: band stretched, full header high", file(banner.band) .. " " .. banner.band:GetHeight()
    .. " " .. tostring(banner.band._horizTile), "Classic2Banner " .. (Win.HEADER_H + 2 * Win.PADDING) .. " false")
H.check("window classic 2.0: no ends", banner.ends[1]:IsShown(), false)
H.check("window classic 2.0: title gold", rgb({ Win.title:GetTextColor() }), "1.000,0.820,0.000")
H.check("window classic 2.0: no rule", Win.rule:IsShown(), false)
H.check("window classic 2.0: blocks below the band", Win.Top(), plainTop + Win.PADDING)
-- The band's ornamented end stays off: the gear sits there.
H.check("window classic 2.0: no band ornament under the gear", banner.ornament ~= nil and banner.ornament:IsShown(), false)
-- Below 120 px it is a small frame: no large corners; from there on a
-- window with them, arms as wide as the frame (a priest's three buffs make
-- 100 px: the bar lowered to that for the test).
H.checkTrue("window classic 2.0: small", w:GetHeight() < Win.CORNERS_MIN_H)
H.check("window classic 2.0: small, no large corners", w.themeCorners ~= nil and w.themeCorners[1]:IsShown(), false)
M.known[14752], M.known[976] = true, true
RC.Set("general", "buffShadowProtection", true)
M.Tick(1)
local minH = Win.CORNERS_MIN_H
Win.CORNERS_MIN_H = w:GetHeight()
Win.Refresh()
H.check("window classic 2.0: three buffs, 100 px", w:GetHeight(), 100)
local large = 0
for i, c in ipairs(w.themeCorners) do
    if c:IsShown() and file(c) == "Classic2CornerLarge" and c:GetWidth() == 18 then large = large + 1 end
    if i == 2 then H.check("window classic 2.0: the corner mirrored", table.concat(c._texCoord, ","), "1,0,0,1") end
end
H.check("window classic 2.0: four large corners, 18 px", large, 4)
H.check("window classic 2.0: corners untinted", table.concat(w.themeCorners[1]._color, ","), "1,1,1,1")
RC.Set("general", "cellTheme", "GOBLIN")
M.Tick(1)
H.check("window goblin: no large corners", w.themeCorners[1]:IsShown(), false)
Win.CORNERS_MIN_H = minH
RC.Set("general", "cellTheme", "OWN")
M.Tick(1)
H.check("window classic: no banner", banner.band:IsShown() or banner.ends[1]:IsShown(), false)
H.check("no error", #M.errors, 0)
