local groups = dofile("groups.lua")
if #arg == 1 and arg[1] == "--list" then
    print("tests/run [-j 1..4] [@topic ... | filename-fragment ... | --all]")
    print("Default: @quick. Combine topics and fragments to run their union.")
    local topics = groups.topics()
    table.insert(topics, 1, "@quick")
    table.insert(topics, "--all")
    for _, topic in ipairs(topics) do
        print(("%-12s %3d files"):format(topic, #assert(groups.select({ topic }))))
    end
    return
end
local all, err = groups.select(arg)
if not all then io.stderr:write("tests/run: ", err, "\n"); os.exit(2) end

-- FUF_PART=i/n: every n-th file starting at i, after selection.
local part, parts = (os.getenv("FUF_PART") or "1/1"):match("^(%d+)/(%d+)$")
part, parts = tonumber(part), tonumber(parts)
local names = {}
for i, f in ipairs(all) do
    if (i - 1) % parts == part - 1 then names[#names + 1] = f end
end
local H = dofile("harness.lua")
_G.H = H
local started = os.time()
for _, f in ipairs(names) do
    print(f)
    local ok, err = pcall(dofile, f)
    if not ok then H.fail = H.fail + 1; print("  ERROR " .. tostring(err)) end
end
print(("%d passed, %d failed (%d files, %d s)"):format(H.pass, H.fail, #names, os.time() - started))
os.exit(H.fail == 0 and 0 or 1)
