-- ns.NewCodec (Core/Codec.lua): a codec per registry, and encoding only
-- some scopes (one raid size for an export).
local ns = H.LoadAddon()

local R = ns.NewRegistry({ "general", "a", "b" }, { general = "g", a = "a", b = "b" })
R.Define({ key = "mode", code = "M", scope = "general", type = "bool", default = false })
R.Define({ key = "width", code = "W", scope = "frame", type = "int", min = 1, max = 500, default = 60 })

local Codec = ns.NewCodec(R)
local profile = { general = { mode = true }, a = { width = 90 }, b = { width = 120 } }
H.check("whole profile", Codec.Encode(profile), "1;gM1;aW90;bW120")
H.check("only scope b", Codec.Encode(profile, { "b" }), "1;bW120")
H.check("version", Codec.VERSION, 1)

local back = assert(Codec.Decode("1;gM1;bW120"))
H.check("decode general", back.general.mode, true)
H.check("decode b", back.b.width, 120)
H.checkTrue("decode: every scope present", type(back.a) == "table")
-- A unit-frame string means nothing here: its scopes and codes are not ours.
local foreign = assert(Codec.Decode("1;pW250;yW90"))
H.check("foreign scope ignored", foreign.a.width, nil)

-- The unit-frame codec is unchanged.
H.check("unit frames", ns.Codec.Encode({ player = { width = 250 } }), "1;pW250")
H.check("unit frames decode", ns.Codec.Decode("1;pW250").player.width, 250)

-- Every setting of both registries survives the text form in every scope
-- it applies to. Codes may end in a digit ("T1"): one whose first letter
-- is a code too would swallow that code's values.
local function sample(def)
    if def.type == "int" then return def.max end
    if def.type == "bool" then return true end
    if def.type == "enum" then return def.values[#def.values] end
    if def.type == "color" then return { 1, 0, 1, 1 } end
end
for name, pair in pairs({ unit = { ns.Settings, ns.Codec }, raid = { ns.RaidSettings, ns.RaidCodec } }) do
    local Settings, C = pair[1], pair[2]
    local lost = {}
    for _, def in ipairs(Settings.All()) do
        local letter = def.code:match("^(%u)%d$")
        if letter and Settings.ByCode(letter) then lost[#lost + 1] = def.code .. " hides " .. letter end
        local value = sample(def)
        for _, scope in ipairs(Settings.SCOPES) do
            if value ~= nil and not def.retired and Settings.AppliesTo(def, scope) then
                local text = C.Encode({ [scope] = { [def.key] = value } })
                local read, _, rejected = C.Decode(text)
                if rejected ~= 0 or C.Encode(read) ~= text then lost[#lost + 1] = scope .. "." .. def.key end
            end
        end
    end
    H.check(name .. ": every setting is read back", table.concat(lost, ", "), "")
end
H.check("a digit code", ns.RaidCodec.Decode("1;aT12").r10.indicatorTopLook, "ICON")
H.check("a one-letter code before a number", ns.RaidCodec.Decode("1;aX12").r10.x, 12)
