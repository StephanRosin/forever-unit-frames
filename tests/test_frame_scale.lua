-- The sliders scale whole frame trees. Handles and saved positions stay
-- in UIParent units, even for a detached bar and the raid's top-left.
local M, ns = H.M, H.LoadAddon()
M.units.player = { name = "Me", class = "MAGE", isPlayer = true, health = 100, healthMax = 100 }
M.FireEvent("PLAYER_LOGIN")
M.RunTimers()
local C, R, raid = ns.Config, ns.RaidConfig, ns.RaidHeader
local player, party = ns.Frames.player, ns.Party
local function scale(frame) return frame:GetEffectiveScale() / UIParent:GetEffectiveScale() end
local function x(frame) return (select(4, frame:GetPoint())) end

H.check("unit default", C.Get("general", "globalScale"), 100)
H.check("raid default", R.Get("general", "globalScale"), 100)
local width, pos = player:GetWidth(), C.Get("player", "x")
C.Set("general", "globalScale", 150)
H.check("player", scale(player), 1.5)
H.check("3D portrait", scale(player.portrait3D), 1.5)
H.check("text", scale(player.texts.healthLeft), 1.5)
H.check("auras", scale(player.auras.buffs.holder), 1.5)
H.check("target", scale(ns.Frames.target), 1.5)
H.check("party", scale(party.header), 1.5)
H.check("party pets", scale(ns.PartyPets.header), 1.5)
H.check("native width unchanged", player:GetWidth(), width)
H.check("screen width", player.mover:GetWidth(), width * 1.5)
H.check("anchor unchanged", x(player.mover), ns.Pixel.Centre(pos, width * 1.5))
H.check("saved position unchanged", C.Get("player", "x"), pos)
H.check("profile export", ns.Codec.Decode(ns.Codec.Encode(C.Profile())).general.globalScale, 150)
H.check("raid independent", scale(raid.panel), 1)
C.SetKeys("player", { { "castbarPosition", "DETACHED" }, { "shieldsBarAnchor", "FREE" },
    { "manaWarn", true }, { "manaWarnClick", "ITEM" }, { "manaWarnClickWhat", "13444" } })
local bar, warning = player.castbar, player.manaWarning
H.check("detached castbar", bar.mover:GetWidth(), bar.mover.spec.size() * 1.5)
H.check("warning click area", warning.click:GetWidth(), warning.holder.mover:GetWidth())
H.check("free shield bar", scale(player.shields.bar), 1.5)
C.Set("player", "shieldsBarAnchor", "ICONS")
H.check("redocked shield bar scales only once", scale(player.shields.bar), 1.5)
party.SetTest(true)
H.check("party preview", scale(party.fakes[1]), 1.5)
party.SetTest(false)

M.SetRaidRoster({ { name = "Ann", class = "PRIEST", subgroup = 1 } })
M.RunTimers()
local run = raid.styleRun
R.Set("general", "globalScale", 200)
M.RunTimers()
H.check("slider leaves cells in place", raid.styleRun, run)
H.check("live raid member", scale(raid.headers[1]:GetAttribute("child1")), 2)
H.check("raid decor", scale(raid.panel), 2)
H.check("raid handle", raid.anchor.mover:GetWidth(), raid.width * 2)
H.check("raid position", x(raid.anchor.mover), R.Get("r10", "x"))
H.check("docked tools", x(ns.RaidTools.handle), raid.width * 2 + ns.RaidTools.DOCK_GAP)
H.check("raid clamp", raid.Reachable("x", 9999, true), math.floor(UIParent:GetWidth() / 2 - raid.width * 2))
ns.RaidTestMode.Set(true)
H.check("raid preview", scale(ns.RaidCell.fakes[1]), 2)
R.Set("general", "globalScale", 125)
H.check("live preview resize", scale(ns.RaidCell.fakes[1]), 1.25)
ns.RaidTestMode.Set(false)

M.SetCombat(true)
C.Set("general", "globalScale", 50)
R.Set("general", "globalScale", 75)
H.check("units wait", scale(player), 1.5)
H.check("raid waits", scale(raid.panel), 1.25)
M.SetCombat(false)
M.RunTimers()
H.check("units after combat", scale(player), 0.5)
H.check("raid after combat", scale(raid.panel), 0.75)
H.check("no blocked calls", #M.blocked, 0)
H.check("no errors", #M.errors, 0)
