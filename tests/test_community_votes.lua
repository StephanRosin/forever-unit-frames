local M = H.M
local ns = H.LoadShipped()
dofile("community_fixture.lua")(ns)
local G = ns.Community
local Votes = G.Votes
local units, raids = G.Filter(false), G.Filter(true)
local unit, second = units[1], units[2]
local raid = { discussion = unit.discussion, raid = true }
local db = {}
local a = Votes.Open(db, "1A")
Votes.Attach(a)
H.checkTrue("heart added", Votes.Toggle(unit))
H.check("one voter", Votes.Read(unit), 1)
H.check("separate raid card", Votes.Read(raid), 0)
local key = Votes.Key(unit) .. "." .. a.id
local up = "D" .. key .. ":1"
local down = "D" .. key .. ":2"
local function route() return { queue = {}, queued = {}, heard = {} } end
local r = route()
Votes.Receive(a, r, down, 1)
H.check("a peer cannot change own heart", Votes.Read(unit), 1)
local b = Votes.Open({}, "1A")
Votes.Attach(b)
Votes.Receive(b, r, up, 1)
Votes.Receive(b, r, up, 1)
H.check("duplicates count once", Votes.Read(unit), 1)
Votes.Toggle(unit)
H.check("independent votes add up", Votes.Read(unit), 2)
Votes.Receive(b, r, down, 2)
Votes.Receive(b, r, up, 3)
H.check("late message cannot undo withdrawal", Votes.Read(unit), 1)
local before = Votes.Summary(b, Votes.Key(unit))
for _, msg in ipairs({ "Dwrong", "D", "Q", "D" .. string.rep("x", 250),
    "Du999999999.0123456789abcdef:1", "D" .. key .. ":9999999999", "D" .. key .. ":03" }) do
    Votes.Receive(b, r, msg, 4)
end
H.check("malformed and unknown rows ignored", Votes.Summary(b, Votes.Key(unit)), before)
H.check("filtered down to own votes", #Votes.Sort(units, "mine"), 1)
Votes.Attach(Votes.Open(db, "1A"))
H.check("saved heart", select(2, Votes.Read(unit)), true)
Votes.Toggle(unit)
H.check("saved withdrawal", db["1A"].rows[key], 2)
Votes.Attach(Votes.Open(db, "1H"))
H.check("different faction", #Votes.Sort(units, "mine"), 0)
Votes.Toggle(second)
H.check("sort by popularity", Votes.Sort(units, "popular")[1], second)
H.check("newest first", Votes.Sort({ {discussion=1}, {discussion=2} }, "new")[1].discussion, 2)
H.check("no reorder of source", units[1], unit)

-- One peer can replay votes from many offline clients, including their
-- withdrawals. No names, tables, or aggregate counts on the wire.
local c = Votes.Open({}, "1A")
local reply = route()
for i = 1, 132 do
    Votes.Receive(b, r, ("D%s.%016x:%d"):format(Votes.Key(unit), i, i % 2 + 1), 10)
end
Votes.Receive(b, reply, Votes.Summary(c, Votes.Key(unit)), 20)
local packets = 0
for now = 30, 600, 6 do
    local data = Votes.Reply(b, reply, now)
    if not data then break end
    packets = packets + 1
    H.checkTrue("bounded packet", #data <= 220)
    Votes.Receive(c, route(), data, now)
end
H.checkTrue("repair was paginated", packets > 1)
H.check("versions converge", Votes.Summary(c, Votes.Key(unit)), Votes.Summary(b, Votes.Key(unit)))
H.check("count excludes withdrawals", c.count[Votes.Key(unit)], 67)
Votes.Receive(b, reply, Votes.Summary(c, Votes.Key(unit)), 610)
H.check("matching summaries need no data", Votes.Reply(b, reply, 620), nil)

-- Two peers saw different withdrawals, but the same number of hearts.
local left, right = Votes.Open({}, "1A"), Votes.Open({}, "1A")
local first = Votes.Key(unit) .. ".0123456789abcdef:"
local other = Votes.Key(unit) .. ".0123456789abcdee:"
Votes.Receive(left, route(), "D" .. first .. "1," .. other .. "2", 5)
Votes.Receive(right, route(), "D" .. first .. "2," .. other .. "1", 5)
H.checkTrue("simultaneous changes distinguished", Votes.Summary(left, Votes.Key(unit)) ~= Votes.Summary(right, Votes.Key(unit)))
local leftRoute, rightRoute = route(), route()
Votes.Receive(left, leftRoute, Votes.Summary(right, Votes.Key(unit)), 10)
Votes.Receive(right, rightRoute, Votes.Summary(left, Votes.Key(unit)), 10)
local l, rmsg = Votes.Reply(left, leftRoute, 20), Votes.Reply(right, rightRoute, 20)
Votes.Receive(left, leftRoute, rmsg, 21)
Votes.Receive(right, rightRoute, l, 21)
H.check("both withdrawals learned", left.count[Votes.Key(unit)], 0)
H.check("peers agree", Votes.Summary(left, Votes.Key(unit)), Votes.Summary(right, Votes.Key(unit)))

-- Real options, with a realm and faction, including incoming votes while
-- the original contribution URL is selected for copying.
local realm = GetRealmID
_G.GetRealmID = function() return 1 end
M.units.player = { faction="Alliance", class="MAGE", name="Example" }
M.FireEvent("PLAYER_LOGIN")
M.RunTimers()
ns.Gallery.Open()
local page = ns.Options.page
local function click(button) button:GetScript("OnClick")(button) end
H.checkTrue("can vote", page.cards[1].vote:IsEnabled())
click(page.cards[2].vote)
H.check("immediate count", page.cards[2].vote.text:GetText(), "1")
page.sort.opts.set("popular")
H.check("re-sort", page.cards[1].entry, second)
click(page.cards[1].source)
ns.Fire("COMMUNITY_VOTES")
H.checkTrue("copy field stays open", page.link:IsShown())
page.sort.opts.set("mine")
H.check("my one favorite", page.cards[2]:IsShown(), false)
click(page.cards[1].vote)
H.checkTrue("no favorites left", page.empty:IsShown())
click(page.sync)
H.checkTrue("sync setting saved", ForeverUnitFramesDB.communitySyncOff)
H.check("disabled label", page.sync.text:GetText(), ns.L.COMMUNITY_SYNC_OFF)
_G.GetRealmID = realm
H.check("no errors", #M.errors, 0, M.errors[1])
