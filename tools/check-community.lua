-- Run with Lua 5.1 from tests/. Untrusted data enters only through stdin.
ADDONDIR = ".."
local H = dofile("harness.lua")
local ns = H.LoadShipped()
H.M.FireEvent("PLAYER_LOGIN")
H.M.RunTimers()

for line in io.lines() do
    local kind, code = line:match("^(%a+)\t([123];.+)$")
    assert(kind == "unit" or kind == "raid")
    local entry = { raid = kind == "raid", code = code }
    local profile, sizes = ns.Community.Decode(entry)
    assert(profile)
    if entry.raid then
        local scopes = {}
        for i, size in ipairs(sizes) do scopes[i] = ns.Raid.Scope(size) end
        local encoded = ns.RaidCodec.Encode(profile, scopes)
        entry.code = encoded:gsub("^1", code:sub(1, 1))
    else
        entry.code = ns.Codec.Encode(profile)
    end
    assert(entry.code:find(";"))
    local view = assert(ns.Community.View(entry, 20, 1600, 900))
    assert(#view.frames > 0 and #H.M.errors == 0)
    io.write(entry.code, "\n")
end
