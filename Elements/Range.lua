local _, ns = ...

-- Range fading: raid and party members (and their pets), target, focus and
-- the pet are drawn at a lower opacity while out of range.
--
-- Where the range comes from, first answer wins:
-- 1. Yourself: always in range.
-- 2. The General settings, per reaction (UnitCanAttack: hostile,
--    UnitIsFriend: friendly; neither goes straight to 3 and 4). Mode AUTO
--    is the spell, or yards when there is none; SPELL; YARDS; OFF: that
--    reaction never fades (in range, nothing is asked).
--    * Spell: C_Spell.IsSpellInRange with the unit. Each class has its
--      picks (CLASS_SPELLS below); rangeFriendlySpell / rangeHostileSpell
--      replace them by name or ID. Documented without SecretReturns
--      (SpellDocumentation.lua): true, false, or nil when the check is
--      invalid. On nil, try the learned spell's book slot. Without a
--      spell answer, compare a checked distance with that spell's range
--      before falling back to the coarser group check.
--    * Yards: UnitDistanceSquared when the client checked it (group
--      members). For the standard 40 yards on friendly group members
--      fall back to the client's group check, since item restrictions
--      can make a nearby member look far away. Other thresholds use
--      an item probe (friendly ones out of combat only), then outside
--      the group CheckInteractDistance at the nearest threshold.
--    Only a plain true or false counts; nil, a secret or an error goes on
--    to the next source. A spell blocked by the client (ADDON_ACTION_
--    BLOCKED / _FORBIDDEN naming IsSpellInRange) is not asked again this
--    session.
-- 3. Group members: UnitInRange, as Blizzard's raid frames do. Both
--    results can be secret. Let the client select the opacity in apply.
--    Only without a checked answer does being out of sight count as far.
-- 4. Everyone else (an enemy target, your pet): CheckInteractDistance(unit,
--    4), the follow distance (about 28 yards). Not documented as secret or
--    restricted; only a plain true or false counts. Units you cannot
--    attack are not measured with it in combat (restricted on retail). A
--    refused or blocked call is not repeated this session.
-- Nothing known: full opacity.
--
-- The opacity is the unit frame's own alpha (and its 3D portrait's), a
-- share of frameAlpha, the frame's full opacity. SetAlpha and
-- SetAlphaFromBoolean are not protected functions (unlike SetShown), so
-- the secure frames may fade in combat; aura containers and the other
-- children fade with them, as Blizzard's raid frames do.
--
-- The client sends UNIT_IN_RANGE_UPDATE, but only for group members; one
-- light timer (POLL seconds) checks every shown frame that fades instead,
-- and a whole-frame update (a new target, a party slot) checks at once.
-- The timer only runs while some frame has fading switched on.
local Range = { name = "Range" }
ns.Range = Range

local Config, Secrets, Settings, L = ns.Config, ns.Secrets, ns.Settings, ns.L

Range.POLL = 0.2
-- CheckInteractDistance's follow distance.
Range.INTERACT_INDEX = 4
-- Test mode: pretend party member 4 is out of range.
Range.PARTY_SAMPLES = { [4] = true }

-- Frames that may fade: the setting's frames, the party pets, whose
-- derived scope follows the party's, and raid cells (frame.fadesOutOfRange,
-- Raid/Cell.lua: their derived scope takes switch and opacity from the
-- raid profile).
local function applies(frame)
    return Settings.AppliesTo(Settings.Get("rangeFade"), frame.key) or frame.key == ns.Party.PET_KEY
        or frame.fadesOutOfRange == true
end

local function enabled(frame)
    return applies(frame) and Config.Get(frame.key, "rangeFade")
end

local function outAlpha(frame)
    return Config.Get(frame.key, "rangeAlpha") / 100
end

local function groupToken(unit)
    return unit:match("^party%d$") ~= nil or unit:match("^partypet%d$") ~= nil or unit:match("^raid") ~= nil
end

-- Out of sight (e.g. in another zone) is a last resort, never a veto
-- over a spell, measured distance or checked group range.
local function outOfSight(unit)
    return Secrets.Call(UnitIsVisible, unit) == false
end

local function groupRange(unit)
    local ok, inRange, checked = pcall(UnitInRange, unit)
    if ok and (Secrets.IsSecret(checked) or checked == true) then return inRange, checked, "group" end
    if outOfSight(unit) then return false, nil, "visibility" end
    return nil, nil, "unknown"
end

-- Set once CheckInteractDistance was refused or blocked.
local interactBroken = false

local function attackable(unit)
    return Secrets.Bool(UnitCanAttack, "player", unit) == true
end

-- A plain boolean, or nil when unknown. index: CheckInteractDistance's
-- (INTERACT_YARDS). Units you cannot attack are not measured in combat:
-- the retail client restricts it there (LibRangeCheck does the same), and
-- one refusal would stop it for the session.
local function interactRange(unit, index)
    if interactBroken then return nil end
    if InCombatLockdown() and not attackable(unit) then return nil end
    local ok, near = pcall(CheckInteractDistance, unit, index or Range.INTERACT_INDEX)
    if not ok then
        interactBroken = true
        return nil
    end
    if Secrets.IsSecret(near) or type(near) ~= "boolean" then return nil end
    return near
end

-- Spells ------------------------------------------------------------------------
-- Classic spells whose range suits fading, by class and reaction. A family
-- lists one spell's ranks by ID, rank 1 first; ranks share their range.
-- The highest rank the player knows is asked (IsSpellInRange takes any
-- spell identifier; a known ID is unambiguous); a family none of whose IDs
-- is known is looked up once more by the spell's name, so a rank missing
-- here still counts. Several families: the first that answers wins
-- (Fireball before Frostbolt). petOnly: only measures your own pet.
--
-- Left out on purpose (the fallbacks measure instead): melee reach
-- (Sinister Strike, Heroic Strike, Judgement, Hammer of Justice: 5 to 10
-- yards would fade every enemy not in melee), Charge (8 to 25 yards, so
-- false up close) and Throw (needs a thrown weapon, and reaches barely
-- further than the follow distance).
local AUTO_SHOT = 75
Range.CLASS_SPELLS = {
    PRIEST = {
        friendly = {
            { 2050, 2052, 2053 },                                        -- Lesser Heal, 40 yd
            { 2054, 2055, 6063, 6064 },                                  -- Heal, 40 yd
        },
        hostile = { { 585, 591, 598, 984, 1004, 6060, 10933, 10934 } },  -- Smite, 30 yd
    },
    DRUID = {
        friendly = { { 5185, 5186, 5187, 5188, 5189, 6778, 8903, 9758, 9888, 9889, 25297 } }, -- Healing Touch, 40 yd
        hostile = { { 5176, 5177, 5178, 5179, 5180, 6780, 8905, 9912 } },                     -- Wrath, 30 yd
    },
    SHAMAN = {
        friendly = { { 331, 332, 547, 913, 939, 959, 8005, 10395, 10396, 25357 } },           -- Healing Wave, 40 yd
        hostile = { { 403, 529, 548, 915, 943, 6041, 10391, 10392, 15207, 15208 } },          -- Lightning Bolt, 30 yd
    },
    PALADIN = {
        friendly = { { 635, 639, 647, 1026, 1042, 3472, 10328, 10329, 25292 } },              -- Holy Light, 40 yd
        hostile = {},
    },
    MAGE = {
        friendly = { { 1459, 1460, 1461, 10156, 10157 } },                                    -- Arcane Intellect, 30 yd
        hostile = {
            { 133, 143, 145, 3140, 8400, 8401, 8402, 10148, 10149, 10150, 10151, 25306 },     -- Fireball, 35 yd
            { 116, 205, 837, 7322, 8406, 8407, 8408, 10179, 10180, 10181, 25304 },            -- Frostbolt, 30 yd
        },
    },
    WARLOCK = {
        friendly = { { 5697 } },                                                              -- Unending Breath, 30 yd
        hostile = { { 686, 695, 705, 1088, 1106, 7641, 11659, 11660, 11661, 25307 } },        -- Shadow Bolt, 30 yd
    },
    HUNTER = {
        friendly = { { 136, 3111, 3661, 3662, 13542, 13543, 13544, petOnly = true } },        -- Mend Pet, pet only
        hostile = { { AUTO_SHOT } },                                                          -- Auto Shot, 8-35 yd
    },
    ROGUE = { friendly = {}, hostile = {} },
    WARRIOR = { friendly = {}, hostile = {} },
}

local MODE = { friendly = "rangeFriendlyMode", hostile = "rangeHostileMode" }
local OVERRIDE = { friendly = "rangeFriendlySpell", hostile = "rangeHostileSpell" }

local function playerClass()
    local ok, _, class = pcall(UnitClass, "player")
    if not ok or Secrets.IsSecret(class) or type(class) ~= "string" then return nil end
    return class
end

local function classFamilies(reaction)
    local entry = Range.CLASS_SPELLS[playerClass() or ""]
    return entry and entry[reaction] or {}
end

-- C_SpellBook.IsSpellKnown (the player's spell bank); the old globals only
-- exist with Blizzard's deprecation fallbacks loaded.
local function isKnown(id)
    local book = C_SpellBook
    local fn = (book and book.IsSpellKnown) or IsPlayerSpell or IsSpellKnown
    if not fn then return false end
    local ok, known = pcall(fn, id)
    return ok and not Secrets.IsSecret(known) and known == true
end

local function spellInfo(identifier)
    if not (C_Spell and C_Spell.GetSpellInfo) then return nil end
    local ok, info = pcall(C_Spell.GetSpellInfo, identifier)
    if ok and type(info) == "table" and not Secrets.IsSecret(info.spellID) and type(info.spellID) == "number" then
        return info
    end
    return nil
end

-- The spell ID the player knows for a name or an ID, or nil.
local function knownSpell(identifier)
    if type(identifier) == "number" and isKnown(identifier) then return identifier end
    local info = spellInfo(identifier)
    if not info then return nil end
    if isKnown(info.spellID) then return info.spellID end
    -- An ID of a rank not learned: the rank the player has, by name.
    if type(identifier) == "number" and type(info.name) == "string" and not Secrets.IsSecret(info.name) then
        local byName = spellInfo(info.name)
        if byName and isKnown(byName.spellID) then return byName.spellID end
    end
    return nil
end

local function familySpell(family)
    for i = #family, 1, -1 do
        if isKnown(family[i]) then return family[i] end
    end
    return knownSpell(family[1])
end

local function describe(id, reaction, petOnly)
    local info = spellInfo(id)
    local minRange = info and Secrets.Number(info.minRange) or 0
    local name = info and not Secrets.IsSecret(info.name) and info.name or tostring(id)
    local maxRange = info and Secrets.Number(info.maxRange)
    local valid = C_Spell and C_Spell[reaction == "friendly" and "IsSpellHelpful" or "IsSpellHarmful"]
    -- A rejected spell for the wrong reaction cannot supply a distance limit.
    if valid and Secrets.Call(valid, id) == false then maxRange = nil end
    local spell = { id = id, name = name, minRange = minRange, maxRange = maxRange, petOnly = petOnly == true }
    local book = C_SpellBook
    if book and book.FindSpellBookSlotForSpell and book.IsSpellBookItemInRange then
        local ok, slot, bank = pcall(book.FindSpellBookSlotForSpell, id)
        if ok and Secrets.Number(slot) and slot > 0 and Secrets.Number(bank) then
            spell.slot, spell.bank = slot, bank
        end
    end
    return spell
end

-- The user's spell for a reaction; "" is the class's own.
local function override(reaction)
    if not Config.Profile() then return "" end
    return Config.Get("general", OVERRIDE[reaction])
end

local function resolve(reaction)
    local text = override(reaction)
    if text ~= "" then
        local id = knownSpell(tonumber(text:match("^%d+$") or "") or text)
        return { spells = id and { describe(id, reaction) } or {}, custom = true }
    end
    local spells = {}
    for _, family in ipairs(classFamilies(reaction)) do
        local id = familySpell(family)
        if id then spells[#spells + 1] = describe(id, reaction, family.petOnly) end
    end
    return { spells = spells }
end

local cache = {}

-- Forget what was resolved: spells learned, a setting changed.
function Range.Invalidate()
    cache = {}
end

local function resolved(reaction)
    local r = cache[reaction]
    if not r then
        r = resolve(reaction)
        cache[reaction] = r
    end
    return r
end

-- The resolved spells for a reaction, in order of preference.
function Range.Spells(reaction)
    return resolved(reaction).spells
end

-- The options hint under a spell field.
function Range.SpellHint(reaction)
    local mode = Config.Profile() and Config.Get("general", MODE[reaction])
    if mode == "YARDS" or mode == "OFF" then return L.RANGE_SPELL_INACTIVE end
    local r = resolved(reaction)
    local names = {}
    for _, spell in ipairs(r.spells) do names[#names + 1] = spell.name end
    if r.custom then
        if #names == 0 then return L.RANGE_SPELL_UNKNOWN end
        return L.RANGE_SPELL_IN_USE:format(names[1])
    end
    if #names == 0 then return L.RANGE_SPELL_NO_AUTO end
    return L.RANGE_SPELL_AUTO:format(table.concat(names, ", "))
end

-- Each range API can be blocked independently for the session.
local spellBroken, bookBroken = false, false

local function isPet(unit)
    return unit == "pet" or Secrets.Bool(UnitIsUnit, unit, "pet") == true
end

local function reactionOf(unit)
    if attackable(unit) then return "hostile" end
    if Secrets.Bool(UnitIsFriend, "player", unit) then return "friendly" end
    return nil
end

-- The exact distance: plain numbers only, as checked by the client.
local function distanceRange(unit, yards, minimum)
    if not UnitDistanceSquared then return nil end
    local ok, squared, checked = pcall(UnitDistanceSquared, unit)
    if not ok or Secrets.IsSecret(checked) or checked ~= true then return nil end
    squared = Secrets.Number(squared)
    if not squared then return nil end
    return squared <= yards * yards and (not minimum or squared >= minimum * minimum)
end

-- Only a missing answer merits another lookup. Never retry a refused call
-- through the spell book, or inspect a protected result.
local function querySpell(spell, unit)
    local ok, answer = pcall(C_Spell.IsSpellInRange, spell.id, unit)
    if not ok or Secrets.IsSecret(answer) then return nil end
    if type(answer) == "boolean" then return answer, "spell" end
    if spell.slot and not spellBroken and not bookBroken and C_SpellBook then
        ok, answer = pcall(C_SpellBook.IsSpellBookItemInRange, spell.slot, spell.bank, unit)
        if not ok or Secrets.IsSecret(answer) then return nil end
        if type(answer) == "boolean" then return answer, "spellbook" end
    end
    return nil, "missing"
end

local function spellRange(unit, reaction)
    if spellBroken or not (C_Spell and C_Spell.IsSpellInRange) then return nil end
    local choice = resolved(reaction)
    local fallback, minimum
    for _, spell in ipairs(choice.spells) do
        if not spell.petOnly or isPet(unit) then
            local answer, source = querySpell(spell, unit)
            -- Only automatic Auto Shot treats the hunter's dead zone as near.
            -- An explicit spell must keep a negative answer, even within 28 yd.
            local ignoreMinimum = spell.id == AUTO_SHOT and spell.minRange > 0 and not choice.custom
                and Config.Get("general", MODE[reaction]) == "AUTO"
            if answer ~= nil then
                if not answer and ignoreMinimum then
                    return interactRange(unit), "minimum", spell.id
                end
                return answer, source, spell.id
            end
            if not fallback and source == "missing" and spell.maxRange and spell.maxRange > 0 then
                fallback = spell
                minimum = ignoreMinimum and 0 or spell.minRange
            end
        end
    end
    if fallback then
        return distanceRange(unit, fallback.maxRange, minimum), "spell-distance", fallback.id
    end
end

-- Yards ---------------------------------------------------------------------------
-- Items whose use range is known, as probes for a range in yards
-- (C_Item.IsItemInRange works with an item ID once the item's data is
-- cached, without the item in the bags). Classic items, by the units they
-- are used on; ranges ascending. The probe used is the largest range at
-- or below the setting whose data is cached.
Range.ITEMS = {
    friendly = {
        { range = 5, 1970, 8149 },      -- Restoring Balm, Voodoo Charm
        { range = 10, 21267, 17626 },   -- Toasting Goblet, Frostwolf Muzzle
        { range = 15, 1251 },           -- Linen Bandage
        { range = 20, 21519 },          -- Mistletoe
        { range = 30, 1180, 954 },      -- Scroll of Stamina, Scroll of Strength
        { range = 35, 18904 },          -- Zorbin's Ultra-Shrinker
        { range = 40, 18662, 11562 },   -- Heavy Leather Ball, Crystal Restore
    },
    hostile = {
        { range = 5, 8149 },            -- Voodoo Charm
        { range = 10, 17626 },          -- Frostwolf Muzzle
        { range = 20, 10645, 1191 },    -- Gnomish Death Ray, Bag of Marbles
        { range = 25, 13289 },          -- Egan's Blaster
        { range = 30, 835, 7734, 4941 }, -- Large Rope Net, Six Demon Bag, Really Sticky Glue
        { range = 35, 18904 },          -- Zorbin's Ultra-Shrinker
        { range = 40, 4945 },           -- Faintly Glowing Skull
    },
}
-- CheckInteractDistance's indexes by their yards, the last resort.
Range.INTERACT_YARDS = { { yards = 10, index = 3 }, { yards = 11, index = 2 }, { yards = 28, index = 4 } }

local YARDS = { friendly = "rangeFriendlyYards", hostile = "rangeHostileYards" }

local function setting(key, fallback)
    if not Config.Profile() then return fallback end
    return Config.Get("general", key)
end

-- "spell", "yards" or "off": how a reaction is measured.
local function method(reaction)
    local mode = setting(MODE[reaction], "AUTO")
    if mode == "AUTO" then return #Range.Spells(reaction) > 0 and "spell" or "yards" end
    if mode == "OFF" then return "off" end
    return mode == "SPELL" and "spell" or "yards"
end

-- Whether a reaction may fade at all.
function Range.ReactionOn(reaction)
    return setting(MODE[reaction], "AUTO") ~= "OFF"
end

local function isCached(id)
    local fn = C_Item and C_Item.IsItemDataCachedByID
    if not fn then return true end
    local ok, cached = pcall(fn, id)
    return ok and cached == true
end

-- The probe for a range: its range and cached item IDs, or nil.
local function probeFor(reaction, yards)
    local list = Range.ITEMS[reaction]
    for i = #list, 1, -1 do
        local probe = list[i]
        if probe.range <= yards then
            local items = {}
            for _, id in ipairs(probe) do
                if isCached(id) then items[#items + 1] = id end
            end
            if #items > 0 then return probe.range, items end
        end
    end
    return nil
end

local function interactFor(yards)
    local best
    for _, t in ipairs(Range.INTERACT_YARDS) do
        if not best or math.abs(t.yards - yards) < math.abs(best.yards - yards) then best = t end
    end
    return best
end

local function itemInRange()
    return (C_Item and C_Item.IsItemInRange) or IsItemInRange
end

-- Friendly probes only out of combat (restricted there on retail).
local function itemRange(unit, reaction, yards)
    local fn = itemInRange()
    if not fn or (reaction == "friendly" and InCombatLockdown()) then return nil end
    local _, items = probeFor(reaction, yards)
    for _, id in ipairs(items or {}) do
        local ok, inRange = pcall(fn, id, unit)
        if ok and not Secrets.IsSecret(inRange) and type(inRange) == "boolean" then return inRange end
    end
    return nil
end

-- Group members without a distance or item answer go on to UnitInRange.
local GROUP_YARDS = 40
local function yardsRange(unit, reaction, group)
    local yards = setting(YARDS[reaction], 30)
    local r = distanceRange(unit, yards)
    if r ~= nil then return r, "distance" end
    if group and reaction == "friendly" and yards == GROUP_YARDS then return nil end
    r = itemRange(unit, reaction, yards)
    if r ~= nil or group then return r, "item" end
    return interactRange(unit, interactFor(yards).index), "interact"
end

-- The options hint under a mode: what measures, for units outside the
-- group (group members use their exact distance when the client has it).
function Range.MethodHint(reaction)
    local how = method(reaction)
    if how == "off" then return L.RANGE_USING_OFF end
    if how == "spell" then
        local spell = Range.Spells(reaction)[1]
        if not spell then return L.RANGE_USING_STANDARD end
        return L.RANGE_USING_SPELL:format(spell.name)
    end
    local yards = setting(YARDS[reaction], 30)
    if reaction == "friendly" then return L.RANGE_USING_DISTANCE:format(yards) end
    local range = probeFor(reaction, yards)
    if range then return L.RANGE_USING_ITEM:format(range) end
    return L.RANGE_USING_INTERACT:format(interactFor(yards).yards)
end

-- Item data is loaded once, out of combat.
local function loadItems()
    local request = C_Item and C_Item.RequestLoadItemDataByID
    if not request then return end
    for _, list in pairs(Range.ITEMS) do
        for _, probe in ipairs(list) do
            for _, id in ipairs(probe) do pcall(request, id) end
        end
    end
end
ns.On("PLAYER_LOGIN", function() ns.AfterCombat("rangeItems", loadItems) end)

-- A plain or secret boolean, or nil when unknown. UnitInRange also
-- returns the checked flag, which can itself be secret.
-- The extra source and spell ID are for /fuf rangedebug only.
function Range.InRange(unit)
    if unit == "player" or Secrets.Bool(UnitIsUnit, unit, "player") then return true, nil, "self" end
    local group = groupToken(unit) or Secrets.Bool(UnitInParty, unit) == true
        or Secrets.Number(Secrets.Call(UnitInRaid, unit)) ~= nil
    local reaction = reactionOf(unit)
    if reaction then
        local how = method(reaction)
        if how == "off" then return true, nil, "off" end
        local r, source, id
        if how == "spell" then r, source, id = spellRange(unit, reaction)
        else r, source = yardsRange(unit, reaction, group) end
        if r ~= nil then return r, nil, source, id end
    end
    if group then return groupRange(unit) end
    return interactRange(unit), nil, "interact"
end

local function blocked(_, addon, fn)
    if addon ~= ns.name or type(fn) ~= "string" then return end
    if fn:find("CheckInteractDistance", 1, true) then interactBroken = true end
    if fn:find("IsSpellInRange", 1, true) then spellBroken = true end
    if fn:find("IsSpellBookItemInRange", 1, true) then bookBroken = true end
end
ns.On("ADDON_ACTION_BLOCKED", blocked)
ns.On("ADDON_ACTION_FORBIDDEN", blocked)

-- Spells learned or the spell settings changed: resolve again when next
-- asked. The poll picks the change up.
ns.On("SPELLS_CHANGED", Range.Invalidate)
ns.On("PLAYER_LOGIN", Range.Invalidate)
ns.Listen("CONFIG_CHANGED", function(_, key)
    if key == nil or key == OVERRIDE.friendly or key == OVERRIDE.hostile then Range.Invalidate() end
end)

-- The frame's full opacity (frameAlpha); every fading scales it down.
function Range.FullAlpha(frame)
    return Config.Get(frame.key, "frameAlpha") / 100
end

-- A 3D portrait (a model) does not take its parent's opacity: it gets the
-- same value itself.
function Range.SetAlpha(frame, value)
    frame:SetAlpha(value)
    if frame.portrait3D then frame.portrait3D:SetAlpha(value) end
end

local function setFromBoolean(region, inRange, full, out)
    return pcall(region.SetAlphaFromBoolean, region, inRange, full, out)
end

-- Opacity from a plain or secret boolean; nil is full opacity.
local function apply(frame, inRange, checked)
    local full = Range.FullAlpha(frame)
    if type(inRange) == "nil" then
        Range.SetAlpha(frame, full)
        return
    end
    local out = full * outAlpha(frame)
    if Secrets.IsSecret(checked) then
        -- CompactUnitFrame fades only when checked AND out of range.
        -- Neither flag nor the intermediate alpha can be tested in Lua.
        local unknown = outOfSight(frame.unit) and out or full
        local choose = C_CurveUtil and C_CurveUtil.EvaluateColorValueFromBoolean
        if not choose then return Range.SetAlpha(frame, unknown) end
        local measured = choose(inRange, full, out)
        return Range.SetAlpha(frame, choose(checked, measured, unknown))
    end
    if setFromBoolean(frame, inRange, full, out) then
        if frame.portrait3D then setFromBoolean(frame.portrait3D, inRange, full, out) end
        return
    end
    -- A client without it: only a plain answer can be used.
    if Secrets.IsSecret(inRange) then Range.SetAlpha(frame, full) else Range.SetAlpha(frame, inRange and full or out) end
end

local function check(frame)
    -- A pet frame that fades with the player frame (Elements/CombatFade.lua)
    -- has the player's opacity.
    if ns.CombatFade and ns.CombatFade.HoldsPet(frame) then return end
    if frame.rangeSample ~= nil then
        apply(frame, not frame.rangeSample)
        return
    end
    if not enabled(frame) or not (frame.unit and UnitExists(frame.unit)) then
        apply(frame, nil)
        return
    end
    apply(frame, Range.InRange(frame.unit))
end

function Range.Build() end

-- Whether any frame that is on has fading on (the party's setting covers
-- its pets; raid cells count while one shows a unit).
local SCOPES = { "party", "target", "targettarget", "targettargettarget", "focus", "focustarget", "pet", "pettarget", "boss" }
local function anyEnabled()
    if not (Range.ReactionOn("friendly") or Range.ReactionOn("hostile")) then return false end
    for _, scope in ipairs(SCOPES) do
        if ns.FrameEnabled(scope) and Config.Get(scope, "rangeFade") then return true end
    end
    for _, cell in ipairs(ns.RaidCell and ns.RaidCell.buttons or {}) do
        if cell.unit and enabled(cell) then return true end
    end
    return false
end

-- The timer runs only while it has something to do.
local function syncDriver()
    Range.driver:SetShown(anyEnabled())
end

-- Raid cells got or lost units: the timer may be needed now, or no more.
ns.Listen("RAID_CELLS_CHANGED", syncDriver)

-- A mode switched off or on starts or stops the timer; the next check
-- (the poll, or the restyle) redraws the frames.
ns.Listen("CONFIG_CHANGED", function(_, key)
    if key == nil or key == MODE.friendly or key == MODE.hostile then
        syncDriver()
        ns.Units.ForEachFrame(function(frame) if applies(frame) then check(frame) end end)
    end
end)

function Range.Style(frame)
    syncDriver()
    if applies(frame) then check(frame) end
end

function Range.Update(frame)
    if applies(frame) then check(frame) end
end

-- In test mode rangeSample is true for a member shown out of range (a
-- raid test cell's own, frame.sample.outOfRange, or the pretend party's),
-- false for the others; nil outside test mode.
function Range.Preview(frame, on)
    if not applies(frame) then return end
    if on and frame.sample then
        frame.rangeSample = frame.sample.outOfRange == true
        check(frame)
        return
    end
    if on then
        frame.rangeSample = (frame.sampleIndex and Range.PARTY_SAMPLES[frame.sampleIndex]) and true or false
        check(frame)
        return
    end
    frame.rangeSample = nil
    check(frame)
end

-- In a raid of BIG_RAID or more each raid cell is checked every
-- BIG_RAID_SLICES polls, in turns; unit frames every poll (GitHub #7).
Range.BIG_RAID = 20
Range.BIG_RAID_SLICES = 2

-- The poll: every shown frame that fades and shows a live unit.
local turn = 0
local function poll()
    turn = turn + 1
    local slices = ns.RaidSize and ns.RaidSize.AtLeast(Range.BIG_RAID) and Range.BIG_RAID_SLICES or 1
    local cells = 0
    ns.Units.ForEachFrame(function(frame)
        if frame.rangeSample == nil and frame:IsShown() and enabled(frame) and frame.unit
            and UnitExists(frame.unit) then
            if slices > 1 and ns.RaidCell.Is(frame) then
                cells = cells + 1
                if cells % slices ~= turn % slices then return end
            end
            check(frame)
        end
    end)
end

local driver, elapsed = CreateFrame("Frame"), 0
Range.driver = driver
driver:Hide()
driver:SetScript("OnUpdate", function(_, seconds)
    elapsed = elapsed + seconds
    if elapsed < Range.POLL then return end
    elapsed = 0
    poll()
end)

ns.RegisterElement(Range)
