-- A spell on the game's self-cast key (Alt by default) is cast by a macro
-- aimed at the frame: the client otherwise casts it on you whatever unit
-- the button names (CurseForge: Alt-right Cure Poison hit the druid).
local M = H.M
local ns = H.LoadAddon()
local RC, Header, Cell, CC = ns.RaidConfig, ns.RaidHeader, ns.RaidCell, ns.ClickCast
ns.Config.Use({})
ns.RaidProfiles.Attach({})
ns.RaidSize.Update()
Header.Create()
M.SetRaidRoster({ { name = "M1", class = "PRIEST", subgroup = 1, unit = { health = 100, healthMax = 100 } } })
M.RunTimers()
local cell = Cell.buttons[1]
M.known[2061] = true
RC.Set("general", "click2Alt", "spell:Flash Heal")
RC.Set("general", "click2Shift", "spell:Flash Heal")
H.check("alt: a macro", cell:GetAttribute("alt-type2"), "macro")
H.check("alt: aimed at the frame", cell:GetAttribute("alt-macrotext2"), "/cast [@mouseover] Flash Heal")
H.check("alt: no spell attribute", cell:GetAttribute("alt-spell2"), nil)
H.check("shift: the spell as before", cell:GetAttribute("shift-type2"), "spell")
-- Another self-cast key: the slots follow at the next update.
M.modifiedClicks.SELFCAST = "SHIFT"
M.FireEvent("UPDATE_BINDINGS")
M.RunTimers()
H.check("shift now a macro", cell:GetAttribute("shift-type2"), "macro")
H.check("alt the spell again", cell:GetAttribute("alt-spell2"), "Flash Heal")
M.modifiedClicks.SELFCAST = "NONE"
M.FireEvent("UPDATE_BINDINGS")
M.RunTimers()
H.check("no self-cast key: spells", cell:GetAttribute("shift-type2") .. cell:GetAttribute("alt-type2"), "spellspell")
