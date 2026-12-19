local ns = H.LoadAddon()
local S, Settings, L = ns.Schema, ns.Settings, ns.L

-- All frame scopes share the same tab definitions. Check those once.
for _, tabs in ipairs({ S.GENERAL, S.FRAME }) do
    for _, tab in ipairs(tabs) do
        for _, sec in ipairs(tab.sections or {}) do
            for _, key in ipairs(sec.keys) do H.checkTrue("known key " .. key, Settings.Get(key)) end
            H.checkTrue("section label " .. sec.id, L["SECTION_" .. sec.id] ~= "SECTION_" .. sec.id)
        end
        H.checkTrue("tab label " .. tab.id, L["TAB_" .. tab.id] ~= "TAB_" .. tab.id)
    end
end

-- Which rows actually appear still depends on the scope.
local function keysOf(tabs, scope)
    local seen = {}
    for _, tab in ipairs(tabs) do
        for _, sec in ipairs(tab.sections or {}) do
            for _, key in ipairs(S.SectionKeys(sec, scope)) do seen[key] = (seen[key] or 0) + 1 end
        end
    end
    return seen
end

local general = keysOf(S.GENERAL, "general")
local FRAMES = { "player", "target", "targettarget", "pet", "focus", "party" }
local frame = {}
for _, scope in ipairs(FRAMES) do frame[scope] = keysOf(S.FRAME, scope) end
for _, def in ipairs(Settings.All()) do
    if Settings.AppliesTo(def, "general") and not def.inNav then
        H.check("general shows " .. def.key .. " once", general[def.key], 1)
    end
    for _, scope in ipairs(FRAMES) do
        if Settings.AppliesTo(def, scope) then
            H.check(scope .. " page shows " .. def.key .. " once", frame[scope][def.key], 1)
        end
    end
    if def.type == "enum" then
        for _, v in ipairs(def.values) do
            local text = S.EnumText(def, v)
            H.checkTrue("enum label " .. def.key .. "." .. v, not text:match("^ENUM_"))
        end
    end
end

H.check("general has a status tab for the range spells", S.Tabs("general")[7].id, "status")
H.check("general has seven tabs", #S.Tabs("general"), 7)
H.check("profiles page", S.Tabs("profiles")[1].id, "profiles")
H.check("frame tab count", #S.Tabs("player"), 7)
H.check("extras last, the player only", S.Tabs("player")[7].id, "extras")
H.check("status tab before the castbar tab", S.Tabs("player")[5].id, "status")
H.check("castbar tab on frames with a castbar", S.Tabs("player")[6].id, "castbar")
H.check("castbar tab for the pet too", #S.Tabs("pet"), 6)
H.check("key-specific enum text wins", S.EnumText(Settings.Get("buffsAnchor"), "OTHER"), "Debuffs")
H.check("the same NONE for every text", S.EnumText(Settings.Get("textHealthLeft"), "NONE"), "None")
