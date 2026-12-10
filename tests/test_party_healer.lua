-- The party frames' healer helpers, as the raid cells have them: your HoTs
-- still to come (Raid/CellHots.lua), the power bar red on low mana
-- (Raid/CellLowMana.lua), the binding card on hover (Raid/ClickCard.lua).
local M = H.M
local ns = H.LoadAddon()
M.units.player = { name = "Me", class = "PRIEST", isPlayer = true, health = 100, healthMax = 100 }
for _, id in ipairs({ 2061, 139 }) do M.known[id] = true end
M.FireEvent("ADDON_LOADED", "ForeverUnitFrames")
M.FireEvent("PLAYER_LOGIN")
M.RunTimers()
M.units.party1 = { name = "Ann", class = "WARRIOR", health = 500, healthMax = 1000 }
M.units.party2 = { name = "Bob", class = "MAGE", health = 800, healthMax = 1000, powerPercent = 0.5 }
M.SetGroup({ "party1", "party2" })
M.RunTimers()
M.FireEvent("PLAYER_ENTERING_WORLD")
M.Tick(10)
local C, Hots = ns.Config, ns.RaidHots
local ann, bob = ns.Party.buttons[1], ns.Party.buttons[2]

-- Settings: party only, on by default; pets and the player have none.
for _, key in ipairs({ "hotPrediction", "lowManaWarn" }) do
    H.check(key .. " on", C.Get("party", key), true)
    H.check(key .. " not on the player", ns.Settings.AppliesTo(ns.Settings.Get(key), "player"), false)
end
H.checkTrue("party: a HoT segment", ann.raidHots)
H.checkTrue("party: a low mana layer", bob.raidLowMana)
H.check("player frame: none", ns.Frames.player.raidHots, nil)

-- HoTs: learned out of combat from the aura, then shown on the party frame.
local function cast(frame, id, guid, name)
    if frame then frame._mouseOver = true end
    M.FireEvent("UNIT_SPELLCAST_SENT", "player", name or "", guid, id)
    if frame then frame._mouseOver = false end
    M.FireEvent("UNIT_SPELLCAST_SUCCEEDED", "player", guid, id)
end
M.units.party1.auras = { { auraInstanceID = 5, name = "Renew", spellId = 139, isHelpful = true, mine = true,
    duration = 15, expirationTime = M.now + 15, points = { 40 } } }
cast(ann, 139, "p1")
M.RunTimers()
H.check("party HoT: 5 ticks of 40", Hots.Remaining(ann.unit, M.now), 200)
H.checkTrue("shown", ann.raidHots:IsShown())
H.check("on the health scale", select(2, ann.raidHots:GetMinMaxValues()), 1000)
-- By name in combat.
M.combat = true
cast(nil, 139, "p2", "Bob")
H.check("by name: Bob", Hots.Remaining(bob.unit, M.now), 200)
M.combat = false
C.Set("party", "hotPrediction", false)
H.check("off: hidden", ann.raidHots:IsShown(), false)
C.Set("party", "hotPrediction", true)

-- Low mana: Bob, a mage, below 20 %.
M.FireEvent("UNIT_POWER_UPDATE", bob.unit, "MANA")
H.check("half: clear", bob.raidLowMana.holder:GetAlpha(), 0)
M.units.party2.powerPercent = 0.1
M.FireEvent("UNIT_POWER_UPDATE", bob.unit, "MANA")
H.check("low: red", bob.raidLowMana.holder:GetAlpha(), 1)
H.checkTrue("low: shown", bob.raidLowMana.holder:IsShown())
-- The red lies under the bar's texts.
local text = bob.power and bob.power.texts and bob.power.texts.center
if text and text.GetParent then
    H.checkTrue("under the texts", bob.raidLowMana.holder:GetFrameLevel() <= text:GetParent():GetFrameLevel())
end
C.Set("party", "lowManaWarn", false)
M.FireEvent("UNIT_POWER_UPDATE", bob.unit, "MANA")
H.check("off: nothing", bob.raidLowMana.holder:IsShown(), false)
C.Set("party", "lowManaWarn", true)
-- A warrior has no mana: nothing.
M.units.party1.powerPercent = 0
M.FireEvent("UNIT_POWER_UPDATE", ann.unit, "MANA")
H.check("warrior: nothing", ann.raidLowMana.holder:IsShown(), false)

-- Test mode: the party's pretend members show a HoT segment.
ns.TestMode.Set(true)
local fake = ns.Party.fakes and ns.Party.fakes[1]
H.checkTrue("test mode: a pretend member", fake and fake.raidHots)
H.checkTrue("test mode: HoT sample", fake and fake.raidHots:IsShown())
ns.TestMode.Set(false)

-- The binding card on a party frame, also after Blizzard's tooltip
-- builds itself again.
local RC, L = ns.RaidConfig, ns.L
RC.Set("general", "click1Shift", "spell:Flash Heal")
RC.Set("general", "clickCard", true)
M.RunTimers()
GameTooltip:Hide()
M.tooltipLines = {}
ann:GetScript("OnEnter")(ann)
H.checkTrue("party card", table.concat(M.tooltipLines, "\n"):find(L.RAID_CLICK_CARD_TITLE, 1, true))
_G.UnitFrame_UpdateTooltip = function(f)
    M.tooltipLines = { "unit" }
    f.UpdateTooltip = _G.UnitFrame_UpdateTooltip
end
ann.UpdateTooltip = _G.UnitFrame_UpdateTooltip
ns.ClickCast.ShowCard(ann)
ann.UpdateTooltip(ann)
H.checkTrue("party card after a refresh", table.concat(M.tooltipLines, "\n"):find("Flash Heal", 1, true))
H.check("no error", #M.errors, 0)
