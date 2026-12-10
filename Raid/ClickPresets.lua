local _, ns = ...

-- Click-casting presets (the Click-casting tab and the raid wizard offer
-- them; nothing applies one by itself): a list of spells per class in the
-- order a healer reaches for them, and two ways to lay them out, on Shift,
-- Ctrl and Alt with the left and right button, or on the middle and side
-- buttons. A preset only fills slots that are empty: a binding the player
-- has (the plain left click's target and the right click's menu included)
-- stays, and so does its slot. A spell the character has not learned yet
-- is left out; an entry may name alternatives, the first one learned wins
-- (Abolish Disease before Cure Disease). Spells are stored by name, as the
-- tab's lists store them: the highest rank known, and a rank learned later
-- is cast without picking again.
-- The spell IDs are the client's (any rank: only the name is used).
local Presets = {}
ns.RaidClickPresets = Presets

local Raid, L = ns.Raid, ns.L

-- Per class, in order; a table lists alternatives. The last one brings
-- the dead back (out of combat).
Presets.SPELLS = {
    -- Flash Heal, Greater Heal, Heal / Lesser Heal, Renew, Power Word:
    -- Shield, Dispel Magic, Abolish / Cure Disease, Resurrection.
    PRIEST = { 2061, 2060, { 2054, 2050 }, 139, 17, 527, { 552, 528 }, 2006 },
    -- Flash of Light, Holy Light, Holy Shock, Cleanse / Purify, Blessing
    -- of Protection, Lay on Hands, Blessing of Freedom, Redemption.
    PALADIN = { 19750, 635, 20473, { 4987, 1152 }, 1022, 633, 1044, 7328 },
    -- Regrowth, Healing Touch, Swiftmend, Rejuvenation, Remove Curse,
    -- Abolish / Cure Poison, Innervate, Rebirth.
    DRUID = { 8936, 5185, 18562, 774, 2782, { 2893, 8946 }, 29166, 20484 },
    -- Lesser Healing Wave, Healing Wave, Chain Heal, Cure Poison, Cure
    -- Disease, Ancestral Spirit.
    SHAMAN = { 8004, 331, 1064, 526, 2870, 2008 },
    -- Remove Lesser Curse, Arcane Intellect.
    MAGE = { 475, 1459 },
}

-- The slots of each layout, in the spells' order; the last spell (the
-- resurrection) goes to RES_SLOT of the layout, away from the heals.
Presets.LAYOUTS = {
    { id = "MODIFIERS", slots = { "click1Shift", "click1Ctrl", "click1Alt", "click2Shift", "click2Ctrl", "click2Alt",
        "click1ShiftCtrl" }, res = "click1ShiftAlt" },
    { id = "BUTTONS", slots = { "click3", "click3Shift", "click3Ctrl", "click4", "click5", "click4Shift",
        "click5Shift" }, res = "click3Alt" },
}
-- Classes whose last spell is a resurrection.
local RESURRECTS = { PRIEST = true, PALADIN = true, DRUID = true, SHAMAN = true }

local function playerClass()
    local _, class = UnitClass("player")
    return ns.Secrets.Plain(class, "string")
end

-- The first entry the character knows, as the tab stores it ("spell:" and
-- the name); nil when none is learned.
local function learned(entry)
    local list = type(entry) == "table" and entry or { entry }
    for _, id in ipairs(list) do
        local value = ns.ClickCast.TypedValue("spell", tostring(id))
        if value and value ~= "" then return "spell:" .. value end
    end
    return nil
end

-- The presets the class has, as { id, text } for a dropdown; empty for a
-- class with none.
function Presets.For(class)
    class = class or playerClass()
    local list = {}
    if not Presets.SPELLS[class] then return list end
    for _, layout in ipairs(Presets.LAYOUTS) do
        list[#list + 1] = { value = layout.id, text = L["RAID_CLICK_PRESET_" .. layout.id] }
    end
    return list
end

local function layoutOf(id)
    for _, layout in ipairs(Presets.LAYOUTS) do
        if layout.id == id then return layout end
    end
end

-- What a preset would write: { { key, binding } } in slot order, and the
-- slots it leaves because they are taken ({ key }), the spells not
-- learned yet (their IDs), and the spells left out as bound already
-- elsewhere (their bindings). Nothing is written.
function Presets.Plan(id, class)
    class = class or playerClass()
    local spells, layout = Presets.SPELLS[class], layoutOf(id)
    local plan, taken, missing, already = {}, {}, {}, {}
    if not (spells and layout) then return plan, taken, missing, already end
    local count = #spells
    local res = RESURRECTS[class] and spells[count] or nil
    if res then count = count - 1 end
    -- A spell bound already (on any slot) is not bound twice.
    local bound = {}
    for key in pairs(Raid.CLICK_SLOT_BY_KEY) do bound[ns.RaidConfig.Get("general", key)] = true end
    local function place(key, entry)
        local binding = learned(entry)
        if not binding then
            missing[#missing + 1] = type(entry) == "table" and entry[1] or entry
        elseif bound[binding] then
            already[#already + 1] = binding
        elseif ns.RaidConfig.Get("general", key) ~= "" then
            taken[#taken + 1] = key
        else
            plan[#plan + 1] = { key, binding }
        end
    end
    for i = 1, math.min(count, #layout.slots) do place(layout.slots[i], spells[i]) end
    if res then place(layout.res, res) end
    return plan, taken, missing, already
end

-- Writes a preset into the empty slots, out of combat (the settings lock
-- in combat anyway), and says in chat what it did and what it left.
-- Returns how many slots it filled.
function Presets.Apply(id, class)
    if InCombatLockdown() then
        ns.Print(L.RAID_CLICK_PRESET_COMBAT)
        return 0
    end
    local plan, taken, missing = Presets.Plan(id, class)
    -- One change, which Undo (the tab's and the Profiles page's) takes back.
    if #plan > 0 and not ns.RaidTemplates.ApplyChanges({ { scope = "general", values = plan } }) then
        ns.Print(L.RAID_TEMPLATE_REFUSED)
        return 0
    end
    ns.Print(L.RAID_CLICK_PRESET_DONE:format(#plan, #taken))
    if #missing > 0 then
        local names = {}
        for _, spellID in ipairs(missing) do names[#names + 1] = ns.ClickCast.SpellName(spellID) or tostring(spellID) end
        ns.Print(L.RAID_CLICK_PRESET_MISSING:format(table.concat(names, ", ")))
    end
    return #plan
end
