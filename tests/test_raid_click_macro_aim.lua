-- Macros picked for click-casting are aimed at the frame clicked
-- (Raid/ClickCast.lua AimMacro).
local ns = H.LoadAddon()
local aim = ns.ClickCast.AimMacro
H.check("plain cast", aim("/cast Flash Heal"), "/cast [@mouseover] Flash Heal")
H.check("use", aim("/use Major Healing Potion"), "/use [@mouseover] Major Healing Potion")
H.check("conditions", aim("/cast [combat] Flash Heal; Heal"), "/cast [@mouseover,combat] Flash Heal; [@mouseover] Heal")
H.check("empty brackets", aim("/cast [] Renew"), "/cast [@mouseover] Renew")
H.check("own unit kept", aim("/cast [@player] Renew"), "/cast [@player] Renew")
H.check("target= kept", aim("/cast [target=focus] Renew"), "/cast [target=focus] Renew")
H.check("other lines kept", aim("#showtooltip\n/stopcasting\n/cast Heal"), "#showtooltip\n/stopcasting\n/cast [@mouseover] Heal")
H.check("castsequence", aim("/castsequence reset=3 Renew, Heal"), "/castsequence [@mouseover] reset=3 Renew, Heal")
H.check("CRLF and trailing newline", aim("/cast Heal\r\n"), "/cast [@mouseover] Heal")
H.check("case of the command", aim("/CAST Heal"), "/CAST [@mouseover] Heal")
