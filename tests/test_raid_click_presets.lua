-- Click-casting presets (Raid/ClickPresets.lua): offered per class, they
-- fill empty slots only and leave every binding the player has.
local M = H.M
local ns = H.LoadAddon()
M.units.player = { name = "Me", class = "PRIEST", health = 1, healthMax = 1 }
-- Flash Heal, Greater Heal, Lesser Heal (no Heal), Renew, Shield, Dispel
-- Magic, Cure Disease (no Abolish); no Resurrection.
for _, id in ipairs({ 2061, 2060, 2050, 139, 17, 527, 528 }) do M.known[id] = true end
M.FireEvent("PLAYER_LOGIN")
M.RunTimers()
local RC, P, L = ns.RaidConfig, ns.RaidClickPresets, ns.L

H.check("two layouts for a priest", #P.For(), 2)
H.check("none for a warrior", #P.For("WARRIOR"), 0)

-- A binding the player made stays.
RC.Set("general", "click1Ctrl", "spell:Renew")
local printed = {}
local print = ns.Print
ns.Print = function(text) printed[#printed + 1] = text end
local filled = P.Apply("MODIFIERS")
ns.Print = print

H.check("shift-left: Flash Heal", RC.Get("general", "click1Shift"), "spell:Flash Heal")
H.check("ctrl-left kept", RC.Get("general", "click1Ctrl"), "spell:Renew")
H.check("alt-left: the first known of Heal / Lesser Heal", RC.Get("general", "click1Alt"), "spell:Lesser Heal")
H.check("Renew bound already: not twice", RC.Get("general", "click2Shift"), "")
H.check("ctrl-right: Shield", RC.Get("general", "click2Ctrl"), "spell:Power Word: Shield")
H.check("alt-right: Dispel Magic", RC.Get("general", "click2Alt"), "spell:Dispel Magic")
H.check("shift-ctrl-left: Cure Disease (no Abolish)", RC.Get("general", "click1ShiftCtrl"), "spell:Cure Disease")
H.check("no resurrection learned: empty", RC.Get("general", "click1ShiftAlt"), "")
H.check("plain left still targets", RC.Get("general", "click1"), "target")
H.check("plain right still opens the menu", RC.Get("general", "click2"), "menu")
H.check("five filled", filled, 5)
H.check("chat: filled and kept", printed[1], L.RAID_CLICK_PRESET_DONE:format(5, 1))
H.checkTrue("chat: what is missing", printed[2] and printed[2]:find("2006", 1, true) ~= nil)

-- One change: Undo takes the preset back, and only the preset.
H.checkTrue("undo offered", ns.RaidTemplates.CanUndo())
ns.RaidTemplates.Undo()
H.check("undo: shift-left empty again", RC.Get("general", "click1Shift"), "")
H.check("undo: the own binding stays", RC.Get("general", "click1Ctrl"), "spell:Renew")
ns.Print = function() end
P.Apply("MODIFIERS")
ns.Print = print

-- Again: everything is taken now, nothing changes.
ns.Print = function() end
H.check("twice: nothing more", P.Apply("MODIFIERS"), 0)
-- The other layout binds only what is not bound yet: Greater Heal, whose
-- slot was taken.
H.check("buttons: one more", P.Apply("BUTTONS"), 1)
H.check("buttons: middle stays empty (Flash Heal is bound)", RC.Get("general", "click3"), "")
H.check("buttons: shift-middle: Greater Heal", RC.Get("general", "click3Shift"), "spell:Greater Heal")
ns.Print = print

-- Never in combat.
M.combat = true
RC.Set("general", "click4Ctrl", "")
ns.Print = function() end
H.check("combat: nothing", P.Apply("BUTTONS"), 0)
ns.Print = print
M.combat = false

-- The tab offers them.
ns.RaidOptions.Open(10, "clickCast")
local row
for _, r in ipairs(ns.RaidOptions.rows) do if r.key == "clickPreset" then row = r end end
H.checkTrue("the tab has the preset row", row)
H.check("no errors", #M.errors, 0)
