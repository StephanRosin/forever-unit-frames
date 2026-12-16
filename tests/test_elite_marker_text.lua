-- The elite / rare style TEXT: always the word, with a portrait too, so a
-- Rare and a Rare Elite read apart (CurseForge).
local M = H.M
local ns = H.LoadAddon()
local S, C = ns.Settings, ns.Config
local def = S.Get("eliteMarkerStyle")
H.check("appended (stored by index)", table.concat(def.values, ","), "MARKER,BORDER,TEXT")
H.check("default unchanged", S.Default(def, "target"), "MARKER")
H.check("label", ns.Schema.EnumText(def, "TEXT"), "Text")

_G.ForeverUnitFramesDB = nil
M.FireEvent("PLAYER_LOGIN")
M.RunTimers()
local f = ns.Frames.target
C.Set("target", "portraitMode", "LEFT")
local function target(kind)
    M.units.target = { name = "Ogre", health = 1, healthMax = 1, classification = kind }
    M.FireEvent("PLAYER_TARGET_CHANGED")
end
target("rareelite")
H.check("marker with a portrait: the badge", f.eliteIcon:IsShown(), true)
C.Set("target", "eliteMarkerStyle", "TEXT")
H.check("text: no badge", f.eliteIcon:IsShown(), false)
H.check("text: the word shows", f.eliteText:IsShown(), true)
H.check("rare elite", f.eliteText:GetText(), "Rare Elite")
-- Its size is its own: the badge's (49 in the shipped profile) stays out.
local auto = ns.Classification.FontSize("target")
C.Set("target", "eliteMarkerSize", 49)
H.check("badge size does not reach the word", ns.Classification.TextSize("target"), auto)
C.Set("target", "eliteTextSize", 20)
H.check("own size", select(2, f.eliteText:GetFont()), 20)
target("rare")
H.check("rare", f.eliteText:GetText(), "Rare")
target("normal")
H.check("normal: nothing", f.eliteText:IsShown(), false)
C.Set("target", "eliteMarkerStyle", "MARKER")
target("rareelite")
H.check("back to the badge", f.eliteIcon:IsShown() and not f.eliteText:IsShown(), true)
