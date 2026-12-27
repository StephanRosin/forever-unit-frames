local _, ns = ...

-- Only curated, non-executable layout data. Never import other people's
-- actions or personal fields, even if a future entry still contains them.
local Catalog = { imports = {} }
ns.Community = Catalog
local private = {
    clickCast = true, cancelBuffs = true, manaWarnClick = true, manaWarnClickKey = true, manaWarnClickWhat = true,
    rangeFriendlySpell = true, rangeHostileSpell = true, textTemplate = true,
}

function Catalog.Private(def)
    return def.personal or def.names or private[def.key] or def.key:match("^click")
end

-- Decode and share use the same boundary. Only size scopes belong in
-- raid codes. General holds bindings, names and other character data.
local function layout(p, raid)
    local registry = raid and ns.RaidSettings or ns.Settings
    local clean = {}
    for _, scope in ipairs(registry.SCOPES) do
        clean[scope] = {}
        if not raid or scope ~= "general" then
            for key, value in pairs(p[scope] or {}) do
                local def = registry.Get(key)
                if def and not Catalog.Private(def) then clean[scope][key] = value end
            end
        end
    end
    return clean
end

function Catalog.ShareCode(raid)
    if Catalog.Active() then return nil end
    if raid then return ns.RaidProfiles.EncodeAll(layout(ns.RaidConfig.Profile(), true)) end
    return ns.Codec.Encode(layout(ns.Config.Profile(), false))
end

function Catalog.Decode(entry)
    local p, rejected, sizes
    if entry.raid then
        local err
        sizes, err, p, rejected = ns.RaidProfiles.ImportSizes(entry.code)
        if not sizes or #sizes == 0 then return nil end
    else
        local err
        p, err, rejected = ns.Codec.Decode(entry.code)
    end
    if not p or rejected ~= 0 then return nil end
    return layout(p, entry.raid), sizes
end

-- Tracker rows are in import order. A newer review of the same discussion
-- replaces just that tab's card, including older hand-curated versions.
function Catalog.Import(id, kind, author, name, class, de, en, code)
    table.insert(Catalog.imports, 1, {
        discussion = id, raid = kind == "raid", author = author, name = name,
        class = class ~= "" and class or nil, description = { deDE = de, enUS = en },
        code = code, localOnly = true,
    })
end

function Catalog.Filter(raid, class)
    local entries, seen = {}, {}
    for _, group in ipairs({ Catalog.imports, Catalog.entries }) do
        for _, entry in ipairs(group) do
            if (not not entry.raid) == raid and not seen[entry.discussion] then
                seen[entry.discussion] = true
                if not class or not entry.class or entry.class == class then
                    entries[#entries + 1] = entry
                end
            end
        end
    end
    return entries
end

function Catalog.Missing(profile, raid)
    local registry = raid and ns.RaidSettings or ns.Settings
    local missing, seen = {}, {}
    for _, values in pairs(profile) do
        for key, name in pairs(values) do
            local def = registry.Get(key)
            if def.type == "media" and name ~= "" and not seen[name] then
                local replacement = ns.Media.Replacement(def.mediaKind, name)
                if replacement then
                    seen[name] = true
                    missing[#missing + 1] = name .. " > " .. replacement
                end
            end
        end
    end
    table.sort(missing)
    return table.concat(missing, ", ")
end
