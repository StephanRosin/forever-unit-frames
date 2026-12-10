-- Favourites (Raid/Lists.lua, Raid/SpecialPanels.lua): a second list of
-- your own, beside my tanks and independent of it; a player on both shows
-- in both panels and in their group.
local M = H.M
local ns = H.LoadAddon()
M.units.player = { name = "Me", class = "MAGE", health = 1, healthMax = 1 }
M.FireEvent("PLAYER_LOGIN")
M.RunTimers()
local RC, RS, Lists = ns.RaidConfig, ns.RaidSettings, ns.RaidLists
local P, T = ns.RaidSpecialPanels.panels.favourites, ns.RaidSpecialPanels.panels.myTanks

local list = RS.Get("favouriteNames")
H.check("list code", list.code, "GN")
H.check("list per character", RS.AppliesTo(list, "general"), true)
local CODES = { favouritesShow = "GS", favouritesTitle = "GT", favouritesPerLine = "GL", favouritesGrowth = "GG",
    favouritesX = "GX", favouritesY = "GY" }
for key, code in pairs(CODES) do H.check(key .. " code", RS.Get(key) and RS.Get(key).code, code) end
H.check("off", RC.Get("r20", "favouritesShow"), false)
H.check("beside my tanks", RC.Get("r20", "favouritesX") .. "," .. RC.Get("r20", "favouritesY"), "240,150")
H.check("the fourth panel", ns.Raid.PANELS[4].id, "favourites")
H.check("its list", Lists.KEYS.favourites, "favouriteNames")

Lists.Add("favourites", "Bob")
Lists.Add("myTanks", "Cid")
H.check("its own list", RC.Get("general", "favouriteNames"), "Bob")
H.check("my tanks apart", RC.Get("general", "myTankNames"), "Cid")
Lists.Add("favourites", "Cid")

local function member(name, subgroup)
    return { name = name, class = "PRIEST", subgroup = subgroup, unit = { health = 100, healthMax = 100, powerType = 0 } }
end
M.SetRaidRoster({ member("Ann", 1), member("Bob", 1), member("Cid", 2) })
RC.Set("r10", "favouritesShow", true)
RC.Set("r10", "myTanksShow", true)
M.RunTimers()
local h = P.headers[1]
H.check("anchor", P.anchor:GetName(), "ForeverUnitFramesRaidFavourites")
H.check("the list", h:GetAttribute("nameList"), "Bob,Cid")
H.check("in the list's order", h:GetAttribute("sortMethod"), "NAMELIST")
H.check("its players", P.Count(1), 2)
H.check("Cid in my tanks too", T.Count(1), 1)
H.check("and in his group", ns.RaidHeader.Count(2), 1)
H.check("title", P.decor[1].title:GetText(), "Favorites")
Lists.Remove("favourites", "Bob")
M.RunTimers()
H.check("removed", P.Count(1), 1)
H.check("my tanks kept", T.Count(1), 1)

local tab = ns.RaidSchema.TABS[8]
H.check("its section", tab.sections[4].id, "favourites")
H.check("its list first", tab.sections[4].keys[1], "favouriteNames")
H.check("the list's words", ns.RaidSchema.Label("favouriteNames"), "Names")
-- Classic 2.0 puts the block's title on its slate band, stretched, as high as the title.
RC.Set("general", "cellTheme", "CLASSIC2")
M.RunTimers()
local band = P.decor[1].themeBanner and P.decor[1].themeBanner.band
H.check("classic 2.0: title on its band", band and band:IsShown() and (band._texture:match("[^\\]+$") .. " "
    .. band:GetHeight() .. " " .. tostring(band._horizTile)), "Classic2Banner " .. ns.Pixel.Snap(ns.RaidPanel.TITLE_HEIGHT)
    .. " false")
-- The band's ornamented end at its right (no buttons there), only where a
-- centred title keeps room: not over a block one cell wide.
local orn = P.decor[1].themeBanner.ornament
local ornW = math.floor(band:GetHeight() * LibForeverThemes.THEMES.CLASSIC2.bannerOrnamentAspect + 0.5)
H.checkTrue("classic 2.0: one cell is narrow", P.decor[1]:GetWidth() < 4 * ornW)
H.check("classic 2.0: no ornament on a narrow block", orn ~= nil and orn:IsShown(), false)
H.check("classic 2.0: the title over the whole block", select(4, P.decor[1].title:GetPoint(1)), 0)
Lists.Add("favourites", "Ann")
Lists.Add("favourites", "Bob")
RC.Set("r10", "favouritesGrowth", "RIGHT")
M.RunTimers()
orn = P.decor[1].themeBanner.ornament
H.checkTrue("classic 2.0: three cells are wide", P.decor[1]:GetWidth() >= 4 * ornW)
local point, rel = orn:GetPoint(1)
H.check("classic 2.0: the ornament right, band high", tostring(orn:IsShown()) .. " " .. point .. " "
    .. tostring(rel == P.decor[1]) .. " " .. orn:GetWidth() .. "x" .. orn:GetHeight() .. " "
    .. orn._texture:match("[^\\]+$"), "true TOPRIGHT true " .. ornW .. "x" .. band:GetHeight() .. " Classic2BannerOrnament")
H.check("classic 2.0: the title clear of it on both sides", select(4, P.decor[1].title:GetPoint(1)) .. " "
    .. select(4, P.decor[1].title:GetPoint(2)), ornW .. " " .. -ornW)
-- The panel's large corners, on its ring only (else they lie on the cells).
local corners = P.panel.themeCorners
local function cornersShown()
    local n = 0
    for _, c in ipairs(corners or {}) do
        if c:IsShown() and c._texture:match("[^\\]+$") == "Classic2CornerLarge" and c:GetWidth() == 18 then n = n + 1 end
    end
    return n
end
H.check("classic 2.0: four large corners on the panel's ring", cornersShown(), 4)
local extent = ns.Border.Extent(P.panelScope)
H.check("classic 2.0: at the ring's outer corner", select(4, corners[1]:GetPoint(1)) .. "," .. select(5, corners[1]:GetPoint(1)),
    -extent .. "," .. extent)
RC.Set("r10", "panelBorder", false)
M.RunTimers()
H.check("classic 2.0: no ring, no corners", cornersShown(), 0)
RC.Set("r10", "panelBorder", true)
M.RunTimers()
RC.Set("general", "cellTheme", "UNITS")
M.RunTimers()
H.check("classic: no band", band:IsShown(), false)
H.check("classic: no large corners", cornersShown(), 0)
H.check("classic: no band ornament", orn ~= nil and orn:IsShown(), false)
H.check("nothing blocked", #M.blocked, 0)
H.check("no error", #M.errors, 0)
