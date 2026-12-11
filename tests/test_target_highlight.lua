-- The party member you have targeted gets a bright band around its frame.
local M = H.M
local ns = H.LoadAddon()
M.FireEvent("PLAYER_LOGIN")
M.RunTimers()
local S, C = ns.Settings, ns.Config

local def = S.Get("targetHighlight")
H.check("code", def.code, "TG")
H.checkTrue("on party", S.AppliesTo(def, "party"))
H.check("not on target", S.AppliesTo(def, "target"), false)
C.Use({})
H.check("on by default", C.Get("party", "targetHighlight"), true)

local header = ns.Party.Create()
M.units.party1 = { name = "Ann", health = 1, healthMax = 1 }
M.units.party2 = { name = "Bob", health = 1, healthMax = 1 }
M.SetGroup({ "party1", "party2" })
local a, b = header:GetAttribute("child1"), header:GetAttribute("child2")
H.check("nobody targeted: off", a.targetHighlight.frame:IsShown(), false)

M.units.target = M.units.party2
M.FireEvent("PLAYER_TARGET_CHANGED")
H.check("targeted member: shown", b.targetHighlight.frame:IsShown(), true)
H.check("the other: hidden", a.targetHighlight.frame:IsShown(), false)

M.units.target = M.units.party1
M.FireEvent("PLAYER_TARGET_CHANGED")
H.check("switch: new one shown", a.targetHighlight.frame:IsShown(), true)
H.check("switch: old one hidden", b.targetHighlight.frame:IsShown(), false)

-- Secret answer: the band's opacity follows it without a comparison.
local isUnit = UnitIsUnit
_G.UnitIsUnit = function(x, y) return M.Secret(isUnit(x, y)) end
M.FireEvent("PLAYER_TARGET_CHANGED")
H.check("secret: band shown", a.targetHighlight.frame:IsShown(), true)
H.check("secret: opacity from the answer", a.targetHighlight.frame:GetAlpha(), 1)
H.check("secret: other opacity 0", b.targetHighlight.frame:GetAlpha(), 0)
_G.UnitIsUnit = isUnit

C.Set("party", "targetHighlight", false)
M.FireEvent("PLAYER_TARGET_CHANGED")
H.check("off: hidden", a.targetHighlight.frame:IsShown(), false)
C.Set("party", "targetHighlight", true)

-- Above the threat glow.
H.checkTrue("above threat", a.targetHighlight.frame:GetFrameLevel() > a.threat.frame:GetFrameLevel())

-- Test mode: pretend member 1 is targeted.
ns.TestMode.Set(true)
H.check("test: member 1 highlighted", ns.Party.fakes[1].targetHighlight.frame:IsShown(), true)
ns.TestMode.Set(false)

-- The focus (GitHub #3): its own band, off by default, below the target's.
H.check("focus: off by default", C.Get("party", "focusHighlight"), false)
M.units.focus = M.units.party2
M.FireEvent("PLAYER_FOCUS_CHANGED")
H.check("focus off: no band", b.focusHighlight.frame:IsShown(), false)
C.Set("party", "focusHighlight", true)
M.FireEvent("PLAYER_FOCUS_CHANGED")
H.check("focus member: band", b.focusHighlight.frame:IsShown(), true)
H.check("the other: none", a.focusHighlight.frame:IsShown(), false)
H.checkTrue("below the target band", a.focusHighlight.frame:GetFrameLevel() < a.targetHighlight.frame:GetFrameLevel())
H.check("violet", ns.Border.GlowPieces(b.focusHighlight.frame)[1]._color[3], 1)
M.units.focus = nil
M.FireEvent("PLAYER_FOCUS_CHANGED")
H.check("no focus: none", b.focusHighlight.frame:IsShown(), false)
ns.TestMode.Set(true)
H.check("test: member 2 is the focus", ns.Party.fakes[2].focusHighlight.frame:IsShown(), true)
ns.TestMode.Set(false)
C.Set("party", "focusHighlight", false)

-- Colour: General for every frame, overridable per frame; white by default.
local cdef = S.Get("targetHighlightColor")
H.check("colour code", cdef.code, "TK")
H.check("colour inherited", cdef.scope, "inherit")
H.check("white by default", C.Get("party", "targetHighlightColor")[1], 1)
C.Set("general", "targetHighlightColor", { 1, 0.8, 0, 1 })
M.units.target = M.units.party1
M.FireEvent("PLAYER_TARGET_CHANGED")
local piece = ns.Border.GlowPieces(a.targetHighlight.frame)[1]
H.check("band takes the colour", piece._color[3], 0)
-- The band's file is the white fade: a colour multiplies it, and the black
-- shadow file stayed black whatever colour was set (a report).
H.check("band drawn from the white fade", piece._texture, ns.Border.GLOW)
H.checkTrue("not the black shadow", piece._texture ~= ns.Border.SHADOW)

-- Thickness: a party setting, 3 pixels by default.
do
    local sdef = S.Get("targetHighlightSize")
    H.check("thickness code", sdef.code, "TJ")
    H.checkTrue("thickness on party", S.AppliesTo(sdef, "party"))
    H.check("thickness not on target", S.AppliesTo(sdef, "target"), false)
    H.check("thickness default", C.Get("party", "targetHighlightSize"), 3)
    local function thickness()
        -- The top edge: as tall as the band is thick.
        return ns.Border.GlowPieces(a.targetHighlight.frame)[1]:GetHeight()
    end
    local before = thickness()
    C.Set("party", "targetHighlightSize", 8)
    H.checkTrue("thicker band", thickness() > before)
    C.Set("party", "targetHighlightSize", 3)
    H.check("back", thickness(), before)
    local found
    for _, tab in ipairs(ns.Schema.Tabs("party")) do
        for _, sec in ipairs(tab.sections or {}) do
            if sec.id == "highlights" then found = tab.id .. ":" .. table.concat(sec.keys, ",") end
        end
    end
    H.check("with the other highlights on the status tab", found,
        "status:targetHighlight,targetHighlightColor,targetHighlightSize,focusHighlight,focusHighlightColor,focusHighlightSize,dispelHighlight,dispelPulse,hoverHighlight")
end

-- A target change reaches every party and pet frame, pets beside their
-- owner too (they were left out once).
do
    local seen, update = {}, ns.TargetHighlight.Update
    ns.TargetHighlight.Update = function(frame) seen[frame] = true end
    local pet = { key = ns.Party.PET_KEY }
    ns.PartyPets.beside = ns.PartyPets.beside or {}
    table.insert(ns.PartyPets.beside, pet)
    M.FireEvent("PLAYER_TARGET_CHANGED")
    H.checkTrue("pet beside its owner updated", seen[pet])
    H.checkTrue("party member updated", seen[a])
    table.remove(ns.PartyPets.beside)
    ns.TargetHighlight.Update = update
end
