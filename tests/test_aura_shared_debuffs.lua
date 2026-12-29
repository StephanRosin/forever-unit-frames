-- A listed debuff from another player follows your target debuffs.
-- The normal list must still show other spells, exactly once.
local M = H.M
local ns = H.LoadAddon()
M.FireEvent("PLAYER_LOGIN")
M.RunTimers()
local C = ns.Config
local function set(key, value) C.Set("target", key, value) end
local function aura(id, mine)
    return { auraInstanceID = id, spellId = 9000 + id, mine = mine, icon = id, applications = 0,
        duration = 30, expirationTime = M.now + 20 }
end
local foe = { name = "Foe", hostile = true, health = 5, healthMax = 10,
    auras = { aura(1, true), aura(2), aura(3), aura(4) } }
M.units.target = foe
M.FireEvent("PLAYER_TARGET_CHANGED")
local t = ns.Frames.target
local entry = t.auraContainers.debuffs
local main = entry.container
local function shows(c, part) return table.concat(M.AuraContainerShows(c, part), ",") end
local switch = "debuffsHighlightAllowed"
H.check("opt in", C.Get("target", switch), false)
H.check("target only", ns.Settings.AppliesTo(ns.Settings.Get(switch), "focus"), false)
set("auraAllow", "9004")
H.check("existing lists unchanged", shows(main, "other"), "9002,9003,9004")
set(switch, true)
set("debuffsOwnSize", 40)
H.check("own alone", shows(main, "own"), "9001")
H.check("listed from others", shows(main, "shared"), "9004")
H.check("beside mine", main._groups.shared.layout.forceNewLine, false)
H.check("same size as mine", M.AuraElementSize(main._groups.shared), 40)
H.check("other spells still visible", shows(main, "other"), "9002,9003")
H.check("no extra exception", shows(main, "allowed"), "")
H.check("buffs unchanged", t.auraContainers.buffs.container._groups.allowed.enabled, false)
H.check("profile round trip", ns.Codec.Decode(ns.Codec.Encode(C.Profile())).target[switch], true)
foe.friend, foe.hostile = true, nil
H.check("friendly target: no identity filter", shows(main, "shared"), "")
H.check("friendly target: nothing lost", shows(main, "other"), "9002,9003,9004")
foe.friend, foe.hostile = nil, true
set("debuffsOwnSameRow", true)
H.check("same rows", main._groups.other.layout.forceNewLine, false)
set("auraBlock", "9004")
H.check("hidden wins", shows(main, "shared"), "")
set("auraBlock", "9002")
H.check("merge both exclusions", shows(main, "other"), "9003")
set("auraBlock", "")
set("debuffsOnlyMine", true)
H.check("only mine: still shared", shows(main, "shared"), "9004")
H.check("only mine: no repeat", shows(main, "allowed"), "")
H.check("only mine: no others", shows(main, "other"), "")
set(switch, false)
H.check("switch off: normal exception", shows(main, "allowed"), "9004")
H.check("switch off: no highlight", shows(main, "shared"), "")
set(switch, true)
set("debuffsOnlyMine", false)
set("debuffsOwnPlacement", "FREE")
local free = entry.ownContainer
H.check("free: moved", shows(main, "shared"), "")
H.check("free: listed", shows(free, "shared"), "9004")
H.check("free: size", M.AuraElementSize(free._groups.shared), 40)
H.check("free: other spells stay", shows(main, "other"), "9002,9003")
M.SetCombat(true)
foe.auras[4].mine = true
H.check("taking over: own", shows(free, "own"), "9001,9004")
H.check("taking over: no duplicate", shows(free, "shared"), "")
foe.auras[4].mine = false
foe.visible = false
ns.AuraContainers.CheckFar(t)
H.check("far: no duplicates", shows(free, "shared"), "")
H.check("far: no missing spells", shows(main, "other"), "9001,9002,9003,9004")
foe.visible = true
ns.AuraContainers.CheckFar(t)
H.check("back: shared", shows(free, "shared"), "9004")
M.SetCombat(false)
M.RunTimers()
set("debuffsOwnPlacement", "WITH")
H.check("attached again", shows(main, "shared"), "9004")
set("auraAllow", "")
H.check("clearing restores other spells", shows(main, "other"), "9002,9003,9004")
H.check("no empty include filter", main._groups.shared.enabled, false)
ns.Options.Open("target", "auras")
local rows = {}
for _, row in ipairs(ns.Options.rows) do if row.key then rows[row.key] = row end end
H.check("list usable without Only mine", rows.auraAllow.enabledState, true)
set("debuffsHighlightOwn", false)
H.check("requires Mine first", rows[switch].enabledState, false)
H.check("inactive list greyed", rows.auraAllow.enabledState, false)
set("debuffsHighlightOwn", true)
ns.Options.Close()

-- Without containers: filter the full list before capping, even if the
-- listed debuff comes after the last regular icon.
t.auraContainerFailed, t.auraContainers = true, nil
local group = t.auras.debuffs
local function ids(block)
    local result = {}
    for i = 1, block.count do result[i] = block.buttons[i].auraID end
    return table.concat(result, ",")
end
local function read() M.FireEvent("UNIT_AURA", "target", { isFullUpdate = true }) end
set("auraAllow", "9004")
set("debuffsMax", 3)
read()
H.check("read: priority before limit", ids(group), "1,4,2")
H.check("read: two large", group.own, 2)
set("debuffsOwnPlacement", "FREE")
set("debuffsMax", 16)
read()
H.check("read: free", ids(group.free), "1,4")
H.check("read: regular", ids(group), "2,3")
foe.auras[4].spellId = M.Secret(9004)
read()
H.check("read: secret stays regular", ids(group), "2,3,4")
foe.auras[4].spellId = 9004
set("debuffsOnlyMine", true)
read()
H.check("read: only mine plus listed", ids(group.free), "1,4")
H.check("read: only mine no repeat", ids(group), "")
M.FireEvent("UNIT_AURA", "target", { updatedAuraInstanceIDs = { 4 } })
H.check("read: tooltip keeps the caster filter", group.free.buttons[2].filter, "HARMFUL|!PLAYER")
table.remove(foe.auras, 4)
M.FireEvent("UNIT_AURA", "target", { removedAuraInstanceIDs = { 4 } })
H.check("read: expired", ids(group.free), "1")
