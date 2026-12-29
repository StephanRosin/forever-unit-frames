-- Listed buffs lead the player's and the target's row at a size of their
-- own, from anyone, each exactly once (a mail wish: Find Herbs, food).
local M = H.M
local ns = H.LoadAddon()
M.units.player = { name = "Me", friend = true, health = 5, healthMax = 10 }
M.FireEvent("PLAYER_LOGIN")
M.RunTimers()
local C = ns.Config
local HERBS, FOOD = 2383, 9003
local function aura(id, spell, mine, duration)
    return { auraInstanceID = id, spellId = spell, mine = mine, icon = id, applications = 0, isHelpful = true,
        duration = duration, expirationTime = duration > 0 and M.now + duration or 0 }
end
local function list()
    return { aura(1, 9001, true, 600), aura(2, 9002, false, 600), aura(3, FOOD, false, 7200), aura(4, HERBS, true, 0) }
end
local function shows(c, part) return table.concat(M.AuraContainerShows(c, part), ",") end
local function ids(block)
    local out = {}
    for i = 1, block.count do out[i] = block.buttons[i].auraID end
    return table.concat(out, ",")
end
local switch, size = "buffsHighlightAllowed", "buffsHighlightSize"
H.check("opt in", C.Get("player", switch), false)
H.check("player", ns.Settings.AppliesTo(ns.Settings.Get(switch), "player"), true)
H.check("not on the focus", ns.Settings.AppliesTo(ns.Settings.Get(switch), "focus"), false)

-- Test mode: two highlighted, two of yours, then the rest.
C.Set("player", "auraAllow", tostring(HERBS))
C.Set("player", switch, true)
C.Set("player", "buffsEnabled", true)
C.Set("player", size, 36)
C.Set("player", "buffsHighlightOwn", true)
C.Set("player", "buffsMax", 16)
ns.TestMode.Set(true)
M.RunTimers()
local sample = ns.Frames.player.auras.buffs
H.check("samples", sample.big .. "/" .. sample.own .. "/" .. sample.count, "2/2/16")
H.check("sample size", sample.buttons[1].styledSize, 36)
ns.TestMode.Set(false)
M.RunTimers()
C.Set("player", switch, false)
C.Set("player", size, 30)

for _, scope in ipairs({ "player", "target" }) do
    local function set(key, value) C.Set(scope, key, value) end
    local function check(what, got, want) H.check(scope .. ": " .. what, got, want) end
    if scope == "target" then M.units.target = { name = "Friend", friend = true, health = 5, healthMax = 10 } end
    M.units[scope].auras = list()
    set("buffsEnabled", true)
    set("buffsHighlightOwn", false)
    set("buffsSize", 20)
    M.FireEvent("PLAYER_TARGET_CHANGED")
    M.FireEvent("UNIT_AURA", scope, { isFullUpdate = true })
    local f = ns.Frames[scope]
    H.checkTrue(scope .. ": containers", ns.AuraContainers.Ensure(f))
    local entry = f.auraContainers.buffs
    local main = entry.container
    set("auraAllow", HERBS .. ", " .. FOOD)
    check("a list alone changes nothing", shows(main, "other"), "9001,9002,9003,2383")
    check("a list alone: none big", shows(main, "big"), "")
    set(switch, true)
    check("listed lead, from anyone", shows(main, "big"), "9003,2383")
    check("the rest once", shows(main, "other"), "9001,9002")
    check("default size", M.AuraElementSize(main._groups.big), 30)
    set(size, 36)
    check("own size", M.AuraElementSize(main._groups.big), 36)
    check("same row", main._groups.big.layout.forceNewLine, false)
    check("the rest go on beside them", main._groups.other.layout.forceNewLine, false)
    check("profile round trip", ns.Codec.Decode(ns.Codec.Encode(C.Profile()))[scope][size], 36)
    -- Hidden by a switch, but listed by hand.
    set("buffsHideTracking", true)
    set("buffsHidePermanent", true)
    set("buffsHideLonger", 30)
    check("switches spare listed buffs", shows(main, "big"), "9003,2383")
    check("switches keep the others", shows(main, "other"), "9001,9002")
    set("auraBlock", tostring(FOOD))
    check("hidden auras win", shows(main, "big"), "2383")
    set("auraBlock", "")
    set("buffsOnlyMine", true)
    check("only mine: listed from anyone", shows(main, "big"), "9003,2383")
    check("only mine: no repeat", shows(main, "allowed"), "")
    set("buffsOnlyMine", false)
    set("buffsHighlightOwn", true)
    check("mine first: after the listed", shows(main, "own"), "9001")
    set("buffsOwnPlacement", "FREE")
    check("mine free: listed stay in the row", shows(main, "big"), "9003,2383")
    check("mine free: not listed ones", shows(entry.ownContainer, "own"), "9001")
    if scope == "player" then
        f.enchantLead = 1
        C.Set("player", "weaponEnchantsSameRow", true)
        local lead = ns.AuraContainers.LeadPart(f)
        H.checkTrue("enchants: a listed buff alone keeps their room",
            lead.candidateFilters.maxDuration == nil and lead.candidateFilters.excludeSpellIDs == nil)
        f.enchantLead = nil
    else
        M.units.target.friend, M.units.target.hostile = nil, true
        check("enemy: no choice by spell", shows(main, "big"), "")
        set("buffsHideTracking", false)
        set("buffsHidePermanent", false)
        set("buffsHideLonger", 0)
        check("enemy: nothing lost", shows(main, "other"), "9002,9003")
        M.units.target.friend, M.units.target.hostile = true, nil
    end

    -- The addon's own reader.
    f.auraContainerFailed, f.auraContainers = true, nil
    local group = f.auras.buffs
    local function read() M.FireEvent("UNIT_AURA", scope, { isFullUpdate = true }) end
    read()
    check("read, mine free: row", ids(group), "3,4,2")
    check("read, mine free: block", ids(group.free), "1")
    set("buffsOwnPlacement", "WITH")
    read()
    check("read: listed, mine, rest", ids(group), "3,4,1,2")
    check("read: counts", group.big .. "/" .. group.own, "2/1")
    set("buffsMax", 3)
    read()
    check("read: maximum", ids(group), "3,4,1")
    set("buffsMax", 16)
    set("auraAllow", "")
    read()
    check("read: empty list", group.big, 0)

    ns.Options.Open(scope, "auras")
    local function row(key)
        for _, r in ipairs(ns.Options.rows) do if r.key == key then return r end end
    end
    check("list active", row("auraAllow").enabledState, true)
    set(switch, false)
    check("size greyed", row(size).enabledState, false)
    check("list greyed", row("auraAllow").enabledState, false)
    ns.Options.Close()
end

-- Three sizes in one flow; yours in their own rows push the rest down.
local Layout = ns.Layout
local shape = { primary = "RIGHT", row = "DOWN", spacing = 2, size = 20, ownSize = 26, bigSize = 30,
    length = 200, perRowSetting = 0, perRow = 9, ownPerRow = 7 }
local function at(i, own, big)
    local x, y, s = Layout.AuraPlace(shape, i, own, big)
    return x .. "," .. y .. "," .. s
end
H.check("big", at(2, 1, 2), "32,0,30")
H.check("mine", at(3, 1, 2), "64,0,26")
H.check("rest", at(4, 1, 2), "92,0,20")
shape.ownRows = true
H.check("rest on a new row", at(4, 1, 2), "0,-32,20")
local w, h = Layout.AuraBlock(shape, 1, 4, 2)
H.check("block", w .. "x" .. h, "90x52")
H.check("without big as before", at(2, 1), "0,-28,20")
