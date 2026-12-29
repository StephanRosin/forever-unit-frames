local _, ns = ...

-- Raid profiles, one set per character, kept in the account-wide
-- SavedVariables: ForeverUnitFramesDB.raid["Name-Realm"] = { general = {},
-- r5 = {}, r10 = {}, r20 = {}, r40 = {} }, overrides only, like the unit-frame
-- profile. Having every character in one table is what lets one copy
-- another's sizes. The table in use is the saved one itself: every change
-- is in SavedVariables at once, nothing has to be flushed.
local Profiles = {}
ns.RaidProfiles = Profiles

local Raid, RaidSettings = ns.Raid, ns.RaidSettings
local RaidConfig = ns.NewConfig(RaidSettings, "RAID_CONFIG_CHANGED", {}, true)
ns.RaidConfig = RaidConfig
local RaidCodec = ns.NewCodec(RaidSettings)
ns.RaidCodec = RaidCodec
local RAID_LETTERS = {}
for _, letter in pairs(RaidSettings.PREFIX) do RAID_LETTERS[letter] = true end

local store     -- ForeverUnitFramesDB.raid
local charKey   -- this character's key in it

-- A value of its own (a colour is a table: never share one).
local function copied(v)
    if type(v) == "table" then return { v[1], v[2], v[3], v[4] } end
    return v
end

-- "Name-Realm". UnitFullName can leave the realm out early in the login;
-- the normalised realm name stands in.
function Profiles.CharKey()
    local name, realm = UnitFullName("player")
    if not realm or realm == "" then realm = GetNormalizedRealmName() end
    return name .. "-" .. realm
end

-- The tools bar's free spot was (300, 300) up to 0.22. Config keeps no
-- value equal to the default, so a free bar with an axis left there (one
-- slider moved, a straight drag) stored nothing for it and would now jump
-- to the new default. Once per account, at the first login with this
-- version: every character's free bar gets the old value stored for each
-- axis it has none for (written directly, as Config would drop it).
-- db.raidToolsSpotKept marks it done; profiles written later are left alone.
Profiles.OLD_TOOLS_SPOT = 300
local function keepOldToolsSpot(db)
    if db.raidToolsSpotKept then return end
    for _, profile in pairs(db.raid) do
        local general = type(profile) == "table" and profile.general
        if type(general) == "table" and general.toolsMode == "FREE" then
            for _, key in ipairs({ "toolsX", "toolsY" }) do
                if general[key] == nil then general[key] = Profiles.OLD_TOOLS_SPOT end
            end
        end
    end
    db.raidToolsSpotKept = true
end

-- Up to 0.22 only the docked tools bar folded; a free bar always showed.
-- Now the free bar obeys toolsOpen too (default folded), so once per
-- account every character's free bar of an earlier version is unfolded.
-- db.raidFreeBarOpened marks it done; a bar folded later stays folded.
local function openFreeBars(db)
    if db.raidFreeBarOpened then return end
    for _, profile in pairs(db.raid) do
        local general = type(profile) == "table" and profile.general
        if type(general) == "table" and general.toolsMode == "FREE" then general.toolsOpen = true end
    end
    db.raidFreeBarOpened = true
end

-- Decision 76: the raid profile's "click-casting on the party frames"
-- became the unit frames' clickCast. Once per account, at the first login
-- with this version, before any profile is cleaned: every character's
-- stored value goes, and if any of them stored false (the default was on)
-- the party's own value becomes off. db.clickCastPartyRetired marks it
-- done, so a character logging in later cannot undo a choice made since.
-- The setting stays defined (retired) so old strings still read.
local function retireClickCastParty(db)
    if db.clickCastPartyRetired then return end
    local off = false
    for _, profile in pairs(db.raid) do
        local general = type(profile) == "table" and profile.general
        if type(general) == "table" and general.clickCastParty ~= nil then
            if general.clickCastParty == false then off = true end
            general.clickCastParty = nil
        end
    end
    if off and ns.Config.Profile() then ns.Config.Set(ns.Party.KEY, "clickCast", false) end
    db.clickCastPartyRetired = true
end

-- Every per-size setting of scope `to` as scope `from` of a profile shows
-- it, kept only where it differs from to's default (as Config stores).
local function storedAs(profile, from, to)
    local values = {}
    for _, def in ipairs(RaidSettings.All()) do
        if RaidSettings.AppliesTo(def, to) then
            local v = profile[from][def.key]
            if v == nil then v = RaidSettings.Default(def, from) end
            if not ns.SameValue(v, RaidSettings.Default(def, to)) then values[def.key] = copied(v) end
        end
    end
    return values
end

-- Up to 0.78 a party in the raid view showed the 10 profile, or the size
-- sizeMode fixed. Once per account, at the first login with this version,
-- every character's party profile becomes the one its party showed, so
-- nothing looks different. db.raidPartyProfileAdded marks it done.
local function addPartyProfile(db)
    if db.raidPartyProfileAdded then return end
    local party = Raid.Scope(Raid.PARTY_SIZE)
    for _, profile in pairs(db.raid) do
        if type(profile) == "table" and profile[party] == nil then
            local clean = RaidSettings.Sanitise(profile)
            local fixed = tonumber(clean.general.sizeMode or "")
            profile[party] = storedAs(clean, Raid.Scope(fixed or 10), party)
        end
    end
    db.raidPartyProfileAdded = true
end

-- The live set stays in db.raid for compatibility and for copies from
-- another character. Only inactive sets sit in db.raidThemeSets. Remember
-- the last effective theme too: a shared unit profile can change while
-- this character is logged out.
local themeSets
function Profiles.ThemeSets() return themeSets end

-- The selector (follow the unit frames, own look, or a fixed theme)
-- stays live. It never travels with a saved set.
function Profiles.StoreTheme(id)
    local saved = RaidSettings.Sanitise(RaidConfig.Profile())
    saved.general.cellTheme = nil
    themeSets[id] = saved
end

function Profiles.ApplyTheme(source, atLogin)
    local profile = RaidSettings.Sanitise(source)
    profile.general.cellTheme = RaidConfig.Profile().general.cellTheme
    if atLogin then
        store[charKey] = profile
        RaidConfig.Use(profile)
    else
        RaidConfig.Import(profile)
    end
end

local function syncTheme(atLogin)
    if ns.Community and ns.Community.Active() then return end
    if not themeSets or not ns.Config.Profile() then return end
    local id = LibForeverThemes.SetKey(ns.RaidCell.Theme())
    local previous = themeSets.active
    if previous == id then return end
    -- Set this first: Import fires RAID_CONFIG_CHANGED for all scopes.
    themeSets.active = id
    if not ns.Themes.SPECS[previous] then return end
    Profiles.StoreTheme(previous)
    local nextSet = themeSets[id]
    themeSets[id] = nil
    -- A new theme starts with the current settings.
    if type(nextSet) == "table" then Profiles.ApplyTheme(nextSet, atLogin) end
end

ns.Listen("CONFIG_CHANGED", function(scope, key)
    if scope == nil or (scope == "general" and (not key or key == "theme")) then syncTheme(false) end
end)
ns.Listen("RAID_CONFIG_CHANGED", function(scope, key)
    if scope == nil or (scope == "general" and (not key or key == "cellTheme")) then syncTheme(false) end
end)

-- At PLAYER_LOGIN: this character's profile, cleaned, becomes the one in use.
function Profiles.Attach(db)
    if type(db.raid) ~= "table" then db.raid = {} end
    keepOldToolsSpot(db)
    openFreeBars(db)
    retireClickCastParty(db)
    addPartyProfile(db)
    store = db.raid
    charKey = Profiles.CharKey()
    local own = store[charKey]
    local profile = RaidSettings.Sanitise(type(own) == "table" and own or {})
    store[charKey] = profile
    RaidConfig.Use(profile)
    if type(db.raidThemeSets) ~= "table" then db.raidThemeSets = {} end
    if type(db.raidThemeSets[charKey]) ~= "table" then db.raidThemeSets[charKey] = {} end
    themeSets = db.raidThemeSets[charKey]
    syncTheme(true)
end

-- This character's raid settings and theme sets from outside
-- (Core/Suite.lua). The click-casting bindings and the smart buff key the
-- player presses now stay, whatever theme comes next: in the settings in
-- use, and in each theme's set as that theme has them now. live, current:
-- copies of both as they were before the unit frames took their settings,
-- which may already have moved the raid to another theme's set.
function Profiles.Put(profile, sets, live, current)
    local function keepKeys(target, source)
        target.general = type(target.general) == "table" and target.general or {}
        local general = type(source.general) == "table" and source.general or {}
        for _, key in ipairs(Profiles.ClickKeys()) do target.general[key] = general[key] end
        target.general.buffKey = general.buffKey
    end
    profile, sets = CopyTable(profile), CopyTable(sets)
    keepKeys(profile, live)
    for id, set in pairs(sets) do
        if type(set) == "table" then keepKeys(set, type(current[id]) == "table" and current[id] or live) end
    end
    -- The table itself is the saved one: refilled, not replaced.
    wipe(themeSets)
    for id, set in pairs(sets) do themeSets[id] = set end
    RaidConfig.Import(RaidSettings.Sanitise(profile))
end

-- The other characters that have a raid profile, sorted.
function Profiles.Characters()
    local keys = {}
    for key, p in pairs(store or {}) do
        if key ~= charKey and type(p) == "table" then keys[#keys + 1] = key end
    end
    table.sort(keys)
    return keys
end

-- Copy between sizes as one change that Undo takes back (Raid/Templates
-- .lua): mode "ALL" copies every per-size setting as the source size
-- shows it, "BEHAVIOUR" leaves the layout and sizes (class "layout") of
-- the target as they are, "INDICATORS" copies only the corner indicators.
-- False for the same size, in combat, or when refused.
Profiles.COPY_MODES = { "ALL", "BEHAVIOUR", "INDICATORS" }
local function copies(def, mode)
    if mode == "INDICATORS" then return def.key:find("^indicator") ~= nil end
    return mode == "ALL" or def.class == "behaviour"
end
function Profiles.CopySizeMode(fromSize, toSize, mode)
    if fromSize == toSize then return false end
    local from, to = Raid.Scope(fromSize), Raid.Scope(toSize)
    local values = {}
    for _, def in ipairs(RaidSettings.All()) do
        if RaidSettings.AppliesTo(def, to) and copies(def, mode) then
            values[#values + 1] = { def.key, copied(RaidConfig.Get(from, def.key)) }
        end
    end
    return ns.RaidTemplates.ApplyChanges({ { scope = to, values = values } })
end

-- The click-casting bindings and keys (per character, Raid.CLICK_SLOTS
-- and Raid.CLICK_KEYS): every one, for a copy or Clear all.
function Profiles.ClickKeys()
    local keys = {}
    for _, slot in ipairs(Raid.CLICK_SLOTS) do keys[#keys + 1] = slot.key end
    for _, slot in ipairs(Raid.CLICK_KEYS) do
        keys[#keys + 1] = slot.key
        keys[#keys + 1] = slot.bind
    end
    return keys
end

-- A copied binding as this character has it: a spell of the click-casting
-- list as the list has it (ClickCast.NormaliseSpell: a learned rank kept
-- as a rank, even the top one),
-- another spell through its spell book (as the book writes it), or nil
-- and the spell's name when it does not know it. Everything else as it is.
-- list: the click-casting list (Spellbook.FriendlySpells).
local function ownBinding(binding, list)
    local kind, value = Raid.ParseBinding(binding)
    if kind ~= "spell" or value == "" then return binding end
    local listed, inList = ns.ClickCast.NormaliseSpell(value, list, true)
    if inList then return "spell:" .. listed end
    local name = ns.ClickCast.TypedValue("spell", value)
    if name == nil then return nil, value end
    return "spell:" .. name
end

-- Another character's click-casting bindings and keys onto ours (the
-- switches stay); what it left at the defaults is the default here too.
-- A spell this character does not know is left out (the default stays)
-- and named in the chat; so is a key that is this character's smart buff
-- key (buffKey: one key, one meaning). False if there is no such
-- character.
function Profiles.CopyClickCast(key)
    local source = store and store[key]
    if key == charKey or type(source) ~= "table" then return false end
    local general = RaidSettings.Sanitise(source).general
    local keySlots = {}
    for _, slot in ipairs(Raid.CLICK_KEYS) do keySlots[slot.key] = true end
    local buffKey = RaidConfig.Get("general", "buffKey")
    local values, dropped, buffKeyDropped = {}, {}, false
    local list = ns.RaidSpellbook.FriendlySpells()
    for _, k in ipairs(Profiles.ClickKeys()) do
        local default = RaidSettings.Default(RaidSettings.Get(k), "general")
        local v = general[k]
        if v == nil then v = default end
        if RaidSettings.Get(k).kinds then
            local own, unknown = ownBinding(v, list)
            if own == nil then dropped[#dropped + 1] = unknown end
            v = own or default
        elseif keySlots[k] and v ~= "" and v == buffKey then
            v, buffKeyDropped = default, true
        end
        values[#values + 1] = { k, v }
    end
    if #dropped > 0 then ns.Print(ns.L.RAID_CLICK_COPY_DROPPED:format(table.concat(dropped, ", "))) end
    if buffKeyDropped then ns.Print(ns.L.RAID_CLICK_COPY_BUFF_KEY:format(buffKey)) end
    -- One change that Undo takes back (Raid/Templates.lua); refused in combat.
    return ns.RaidTemplates.ApplyChanges({ { scope = "general", values = values } })
end

function Profiles.ResetSize(size)
    RaidConfig.ResetScope(Raid.Scope(size))
end

-- One size as a string; the size itself is written as the scope letter.
function Profiles.Export(size)
    return RaidCodec.Encode(RaidConfig.Profile(), { Raid.Scope(size) })
end

-- Every size in one string, under its own format version (decision 56):
-- version 3 is "every size", entries as version 1 writes them (a size left
-- at the defaults has none). A build that reads only version 1 refuses it
-- (CODEC_VERSION) instead of setting only the sizes with entries.
-- Version 2 (up to 0.78) is every size but the party's, which it leaves.
Profiles.ALL_VERSION = 3
local ALL_SIZES = { ["2"] = { 10, 20, 40 }, ["3"] = Raid.SIZES }
function Profiles.EncodeAll(profile)
    local scopes = {}
    for i, size in ipairs(Raid.SIZES) do scopes[i] = Raid.Scope(size) end
    local str = RaidCodec.Encode(profile, scopes)
    return (str:gsub("^%d+", tostring(Profiles.ALL_VERSION), 1))
end

function Profiles.ExportAll()
    return Profiles.EncodeAll(RaidConfig.Profile())
end

-- A string as the codec reads it, and the sizes it holds when it is one of
-- every size (else nil). Such a version: the version alone or followed by
-- ";", the rest read as version 1; glued to anything else it is malformed
-- (CODEC_FORMAT).
local function decode(str)
    local version = type(str) == "string" and str:match("^%d+")
    local all = version and ALL_SIZES[version]
    if all then
        local rest = str:sub(#version + 1)
        if rest ~= "" and rest:sub(1, 1) ~= ";" then return nil, "CODEC_FORMAT" end
        local decoded, err, rejected = RaidCodec.Decode(RaidCodec.VERSION .. rest)
        return decoded, err, rejected, all
    end
    local decoded, err, rejected = RaidCodec.Decode(str)
    return decoded, err, rejected, nil
end

-- The sizes a string holds (in order): those of its version for a string
-- of every size, else each that has an entry. nil and an error key for a
-- string the codec refuses; also the decoded profile and how many entries
-- it left out.
function Profiles.ImportSizes(str)
    local decoded, err, rejected, all = decode(str)
    if not decoded then return nil, err end
    -- A unit frames' export (Core/Codec.lua) has letters the raid has not:
    -- its "a" entries (the pet's target) are no raid size.
    for letter in pairs(RaidCodec.Letters(str)) do
        if not RAID_LETTERS[letter] then return nil, "RAID_NO_SIZE" end
    end
    local sizes = {}
    for _, size in ipairs(all or Raid.SIZES) do
        if all or next(decoded[Raid.Scope(size)]) then sizes[#sizes + 1] = size end
    end
    return sizes, nil, decoded, rejected
end

-- Every per-size setting of size `to` as a size `from` of a decoded
-- profile shows it: its own values, that size's defaults for the rest.
local function sizeValues(decoded, from, to)
    local values = {}
    for _, def in ipairs(RaidSettings.All()) do
        if RaidSettings.AppliesTo(def, to) and RaidSettings.AppliesTo(def, from) then
            local v = decoded[from][def.key]
            if v == nil then v = RaidSettings.Default(def, from) end
            values[#values + 1] = { def.key, copied(v) }
        end
    end
    return values
end

-- Puts an exported size on `size`, replacing everything that size had.
-- A string without any size is refused (RAID_NO_SIZE), unless it is
-- exactly what a size left at the defaults exports: the format version
-- alone, which resets the size; one of several sizes too
-- (RAID_SEVERAL_SIZES: Profiles.ImportAll takes it). Returns true and how
-- many entries the codec could not read (they are left out); or nil and
-- an error key (also RAID_COMBAT, RAID_REFUSED). One change that Undo
-- takes back (Raid/Templates.lua), as ImportAll.
function Profiles.Import(str, size)
    local sizes, err, decoded, rejected = Profiles.ImportSizes(str)
    if not sizes then return nil, err end
    if #sizes > 1 then return nil, "RAID_SEVERAL_SIZES" end
    local target = Raid.Scope(size)
    local values
    if #sizes == 1 then
        values = sizeValues(decoded, Raid.Scope(sizes[1]), target)
    elseif str == tostring(RaidCodec.VERSION) then
        values = sizeValues({ [target] = {} }, target, target)
    else
        return nil, "RAID_NO_SIZE"
    end
    if InCombatLockdown() then return nil, "RAID_COMBAT" end
    if not ns.RaidTemplates.ApplyChanges({ { scope = target, values = values } }) then return nil, "RAID_REFUSED" end
    return true, rejected
end

-- Another character's size onto one of ours, as one change that Undo
-- takes back (Raid/Templates.lua; decision 57). True; or false and why:
-- GONE (no such character), COMBAT, REFUSED.
function Profiles.CopyFromCharacter(key, fromSize, toSize)
    local source = store and store[key]
    if key == charKey or type(source) ~= "table" then return false, "GONE" end
    if InCombatLockdown() then return false, "COMBAT" end
    local from, to = Raid.Scope(fromSize), Raid.Scope(toSize)
    local values = sizeValues(RaidSettings.Sanitise(source), from, to)
    if not ns.RaidTemplates.ApplyChanges({ { scope = to, values = values } }) then return false, "REFUSED" end
    return true
end

-- Sets every size a string of several holds, each replaced as a whole,
-- as one change that Undo takes back (Raid/Templates.lua). Returns true,
-- how many entries were left out and the sizes; or nil and an error key
-- (RAID_ONE_SIZE: a string of one size, which Import takes;
-- RAID_COMBAT).
function Profiles.ImportAll(str)
    local sizes, err, decoded, rejected = Profiles.ImportSizes(str)
    if not sizes then return nil, err end
    if #sizes < 2 then return nil, "RAID_ONE_SIZE" end
    if InCombatLockdown() then return nil, "RAID_COMBAT" end
    local changes = {}
    for i, size in ipairs(sizes) do
        local scope = Raid.Scope(size)
        changes[i] = { scope = scope, values = sizeValues(decoded, scope, scope) }
    end
    if not ns.RaidTemplates.ApplyChanges(changes) then return nil, "RAID_REFUSED" end
    return true, rejected, sizes
end
