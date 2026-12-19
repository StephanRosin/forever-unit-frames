-- The client allows at most three mask textures per texture and raises
-- beyond that (a CurseForge report: moving the corner radius slider). The
-- rounding keeps every texture at one mask at most, so Blizzard or other
-- code still has room for theirs. Swept over the telling radii on
-- every frame type, castbar docked and detached, rings and shadow on.
local M = H.M

local function checkMasks(label, ns, radius)
    local most = 0
    for _, w in ipairs(M.widgets) do
        if w._masks then most = math.max(most, #w._masks) end
    end
    H.checkTrue(label .. ": at most one mask per texture", most <= 1, most)
    H.check(label .. ": target masks", ns.Frames.target.healthBg:GetNumMaskTextures(), radius > 0 and 1 or 0)
end

-- Sets the radius; inCombat: moved in combat, applied when it ends.
local function setRadius(ns, radius, inCombat)
    if inCombat then M.SetCombat(true) end
    ns.Config.Set("general", "cornerRadius", radius)
    if inCombat then M.SetCombat(false) end
end

-- The rule hangs on the change 0 <-> above 0, on one rounded radius after
-- another and on the largest: those, up and down again (every step is a
-- rebuild of all frames, so not the whole range).
local function sweep(label, ns, inCombat)
    local max = ns.Settings.Get("cornerRadius").max
    for _, radius in ipairs({ 0, 1, 2, max, 2, 1, 0 }) do
        setRadius(ns, radius, inCombat)
        checkMasks(label .. ": radius " .. radius, ns, radius)
    end
end

local function boot(shipped)
    local ns = shipped and H.LoadShipped() or H.LoadAddon()
    M.units.player = { name = "Me", level = 60, class = "SHAMAN", className = "SHAMAN", isPlayer = true,
        health = 5, healthMax = 10 }
    M.units.pet = { name = "Wolf", health = 3, healthMax = 4 }
    M.units.party1 = { name = "Ann", health = 1, healthMax = 2 }
    M.units.partypet1 = { name = "Imp", health = 1, healthMax = 2 }
    _G.ForeverUnitFramesDB = nil
    M.FireEvent("PLAYER_LOGIN")
    M.RunTimers()
    M.SetGroup({ "party1" })
    local C = ns.Config
    C.Set("party", "partyShowPets", true)
    for _, key in ipairs({ "player", "target", "targettarget", "pet", "focus", "party" }) do
        C.Set(key, "castbarEnabled", true)
    end
    return ns
end

-- Every look: rings (flat and gold with its inner line), shadow, castbar
-- docked below, above and detached, test mode (sample casts, totems, the
-- pretend party) on and off.
local LOOKS = {
    { "flat ring", {} },
    { "gold ring with shadow", { borderStyle = "GOLD", borderSize = 4, borderPadding = 2, shadowEnabled = true } },
    { "no ring", { borderShow = false, shadowEnabled = true } },
}
local PLACEMENTS = { "BELOW", "ABOVE", "DETACHED" }

-- Cover all three placements in the same rebuild. Rotate them so each
-- unit sees every placement for each look, including the combat sweep.
local function placeBars(config, offset)
    for i, unit in ipairs({ "player", "target", "focus" }) do
        config.Set(unit, "castbarPosition", PLACEMENTS[(i - 1 + offset) % #PLACEMENTS + 1])
    end
end

for _, shipped in ipairs({ false, true }) do
    for i, look in ipairs(LOOKS) do
        local ns = boot(shipped)
        local C = ns.Config
        for key, value in pairs(look[2]) do C.Set("general", key, value) end
        local label = (shipped and "shipped, " or "plain, ") .. look[1]
        placeBars(C, i - 1)
        sweep(label, ns)
        ns.TestMode.Set(true)
        placeBars(C, i)
        sweep(label .. ", test mode", ns)
        placeBars(C, i + 1)
        sweep(label .. ", test mode, slider moved in combat", ns, true)
        ns.TestMode.Set(false)
        H.check(label .. ": no deferred errors", #M.errors, 0, M.errors[1])
        H.check(label .. ": no blocked actions", #M.blocked, 0)
    end
end
