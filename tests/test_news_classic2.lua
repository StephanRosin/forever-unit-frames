-- 0.85.0 announces the theme Classic 2.0: its button switches to it.
local M = H.M
local ns = H.LoadAddon()
M.FireEvent("PLAYER_LOGIN")
M.RunTimers()
local entry = ns.News.Entry("0.85.0")
H.check("0.85.0 announced", entry.announce, true)
H.check("its button named", type(ns.L[entry.action.text]), "string")
H.check("starts classic", ns.Themes.Current(), "CLASSIC")
entry.action.run()
H.check("the button: Classic 2.0", ns.Themes.Current(), "CLASSIC2")
