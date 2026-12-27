local _, ns = ...

-- Only curated, non-executable layout data. Never import other people's
-- actions or personal fields, even if a future entry still contains them.
local Catalog = {}
ns.Community = Catalog
local private = {
    clickCast = true, cancelBuffs = true, manaWarnClick = true, manaWarnClickKey = true, manaWarnClickWhat = true,
    rangeFriendlySpell = true, rangeHostileSpell = true, textTemplate = true,
}

function Catalog.Private(def)
    return def.personal or def.names or private[def.key] or def.key:match("^click")
end

function Catalog.Decode(entry)
    local p, rejected, sizes
    if entry.raid then
        local err
        sizes, err, p, rejected = ns.RaidProfiles.ImportSizes(entry.code)
        if not sizes or #sizes == 0 then return nil end
        p.general = {}
    else
        local err
        p, err, rejected = ns.Codec.Decode(entry.code)
    end
    if not p or rejected ~= 0 then return nil end
    local registry = entry.raid and ns.RaidSettings or ns.Settings
    for _, values in pairs(p) do
        for key in pairs(values) do
            if Catalog.Private(registry.Get(key)) then values[key] = nil end
        end
    end
    return p, sizes
end

function Catalog.Filter(raid, class)
    local entries = {}
    for _, entry in ipairs(Catalog.entries) do
        if (not not entry.raid) == raid and (not class or not entry.class or entry.class == class) then
            entries[#entries + 1] = entry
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
