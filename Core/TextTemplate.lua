local _, ns = ...

-- Only literal text and a small vocabulary. Never evaluate code or let
-- imported strings inject texture, link, colour or printf directives.
local Template = {}
ns.TextTemplate = Template
local tags = { name = true, first = true, level = true, class = true,
    health = "health", maxhealth = "health", power = "power", maxpower = "power" }
local MAX_TAGS = 8

function Template.Compile(text)
    if text == "" or text:find("[|%c]") then return end
    local parts, keys, pos = {}, {}, 1
    local result = { keys = keys }
    while true do
        local start, last, key = text:find("%[([a-z]+)%]", pos)
        local literal = text:sub(pos, start and start - 1 or -1)
        if literal:find("[%[%]]") then return end
        parts[#parts + 1] = literal:gsub("%%", "%%%%")
        if not start then break end
        if not tags[key] or #keys == MAX_TAGS then return end
        if tags[key] ~= true then result[tags[key]] = true end
        keys[#keys + 1] = key
        parts[#parts + 1] = "%s"
        pos = last + 1
    end
    result.format = table.concat(parts)
    -- A second UnitName return is a separate (possibly secret) argument.
    for i, key in ipairs(keys) do
        if key == "name" then parts[2 * i] = "%s %s" end
    end
    result.fullNameFormat = table.concat(parts)
    return result
end

function Template.Valid(text)
    return Template.Compile(text) ~= nil
end
