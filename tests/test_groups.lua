-- New files always enter --all, and should have at least one topic too.
local groups = dofile("groups.lua")
local all = groups.select({ "--all" })
local topics = groups.topics()
local covered = assert(groups.select(topics))
local missing = {}
for _, file in ipairs(all) do missing[file] = true end
for _, file in ipairs(covered) do missing[file] = nil end
H.check("file without a topic in tests/groups.lua", next(missing), nil)
H.checkTrue("default is a subset", #groups.select({}) < #all)
H.check("default is quick", table.concat(groups.select({}), " "), table.concat(groups.select({ "@quick" }), " "))
H.check("unknown group fails even with a valid one", groups.select({ "@raid", "@typo" }), nil)
H.check("unmatched pattern fails", groups.select({ "no_such_test_file" }), nil)
H.check("pattern still works", groups.select({ "test_focus.lua" })[1], "test_focus.lua")
H.check("overlap runs once", #groups.select({ "@auras", "test_aura_read.lua" }), #groups.select({ "@auras" }))
