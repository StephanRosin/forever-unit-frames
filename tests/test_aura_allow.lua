-- Others' auras of listed spells while "Only mine" is on (auraAllow,
-- CurseForge request): another warrior's Demoralizing Shout on your
-- target. Containers: a third part, !PLAYER, includeSpellIDs; the query
-- path the same where the client allows filtering by spell.
local M = H.M
local ns = H.LoadAddon()
M.FireEvent("PLAYER_LOGIN")
M.RunTimers()
local C = ns.Config
local SHOUT, REND = 11556, 11574
M.units.target = { name = "Foe", hostile = true, health = 5, healthMax = 10 }
M.FireEvent("PLAYER_TARGET_CHANGED")
local t = ns.Frames.target

-- Containers.
H.checkTrue("target: containers", ns.AuraContainers.Ensure(t))
local dc = t.auraContainers.debuffs.container
local allowed = dc._groups.allowed
H.check("no list: off", allowed.enabled, false)
C.Set("target", "auraAllow", tostring(SHOUT))
H.check("list without Only mine: off", dc._groups.allowed.enabled, false)
C.Set("target", "debuffsOnlyMine", true)
allowed = dc._groups.allowed
H.check("Only mine + list: on", allowed.enabled, true)
H.check("others' filter", allowed.filter, "HARMFUL|!PLAYER")
H.checkTrue("only the listed spell", allowed.candidateFilters.includeSpellIDs[SHOUT] == true
    and allowed.candidateFilters.includeSpellIDs[REND] == nil)
H.check("yours still first", dc._groups.own.filter, "HARMFUL|PLAYER")
H.check("after yours, on a new line", allowed.layout.forceNewLine, true)
H.check("at the normal size", allowed.layout.elementWidth, C.Get("target", "debuffsSize"))
C.Set("target", "debuffsHighlightOwn", false)
H.check("not mine first: same rows", dc._groups.allowed.layout.forceNewLine, false)
H.check("not mine first: still on", dc._groups.allowed.enabled, true)
-- The buffs read the same list.
H.check("buffs: off without Only mine", t.auraContainers.buffs.container._groups.allowed.enabled, false)

-- Query path (no container): mine, plus others' of the listed spell only.
t.auraContainerFailed = true
t.auraContainers = nil
M.units.target.auras = {
    { auraInstanceID = 1, name = "Rend", spellId = REND, mine = true, duration = 15, expirationTime = M.now + 15 },
    { auraInstanceID = 2, name = "Demoralizing Shout", spellId = SHOUT, duration = 30, expirationTime = M.now + 30 },
    { auraInstanceID = 3, name = "Rend", spellId = REND, duration = 15, expirationTime = M.now + 15 },
}
M.FireEvent("UNIT_AURA", "target", { isFullUpdate = true })
local debuffs = t.auras.debuffs
local shown = {}
for i = 1, debuffs.count do shown[#shown + 1] = debuffs.buttons[i].auraID end
H.check("query: yours, then the listed one of another", table.concat(shown, ","), "1,2")
-- On a friend the client cannot pick debuffs by spell: only yours.
M.units.target.hostile = nil
M.units.target.friend = true
M.FireEvent("UNIT_AURA", "target", { isFullUpdate = true })
H.check("friend: only yours", debuffs.count, 1)

-- The options grey the list while neither group shows only yours.
C.Set("target", "debuffsOnlyMine", false)
C.Set("target", "buffsOnlyMine", false)
ns.Options.Open("target", "auras")
local row
for _, r in ipairs(ns.Options.rows) do if r.key == "auraAllow" then row = r end end
H.checkTrue("a row for the list", row ~= nil)
H.check("greyed without Only mine", row.enabledState, false)
C.Set("target", "debuffsOnlyMine", true)
H.check("active with Only mine", row.enabledState, true)
