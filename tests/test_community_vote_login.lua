-- No fixture for GetRealmID on purpose. A delayed answer must not block
-- the real button, its hover tooltip, or the immediate local feedback.
local M = H.M
local oldRealmID, oldName, oldRaw = GetRealmID, GetNormalizedRealmName, GetRealmName
local ns = H.LoadShipped()
dofile("community_fixture.lua")(ns)
local realm = nil
GetRealmID = function() return 0 end
GetNormalizedRealmName = function() return realm end
GetRealmName = function() return nil end
M.units.player = { class = "MAGE", name = "Example" }
M.FireEvent("PLAYER_LOGIN")
M.FireEvent("PLAYER_ENTERING_WORLD")
M.RunTimers()
ns.Gallery.Open()
local page, votes = ns.Options.page, ns.Community.Votes
local button = page.cards[1].vote
local function click(b)
    H.checkTrue("real button enabled", b:IsEnabled())
    if b:IsEnabled() then
        b:GetScript("OnEnter")(b)
        H.checkTrue("heart tooltip", GameTooltip:IsOwned(b))
        b:GetScript("OnClick")(b)
        b:GetScript("OnLeave")(b)
    end
end
click(button)
H.check("feedback before faction is ready", button.text:GetText(), "1")
click(button)
H.check("withdraw before login finishes", button.text:GetText(), "0")
click(button)
H.check("no unscoped transmission", ns.Community.VoteSync.Status(), "waiting")
realm = "Test Realm"
M.units.player.faction = "Alliance"
M.Tick(4)
H.checkTrue("delayed faction and realm name suffice", votes.Ready())
H.check("earlier heart transferred exactly once", button.text:GetText(), "1")
H.checkTrue("stored by scope", ForeverUnitFramesDB.communityVotes and next(ForeverUnitFramesDB.communityVotes))
local saved = ForeverUnitFramesDB
M.FireEvent("PLAYER_LOGOUT")
ns = H.LoadShipped()
dofile("community_fixture.lua")(ns)
GetRealmID = nil
GetNormalizedRealmName = function() return "TestRealm" end
ForeverUnitFramesDB = saved
M.units.player = { faction = "Alliance", class = "MAGE", name = "Example" }
M.FireEvent("PLAYER_LOGIN")
M.RunTimers()
ns.Gallery.Open()
local after = ns.Options.page.cards[1].vote
H.check("survives reload with no numeric realm", after.text:GetText(), "1")
click(after)
H.check("withdraw after reload", after.text:GetText(), "0")
GetRealmID, GetNormalizedRealmName, GetRealmName = oldRealmID, oldName, oldRaw
H.check("no errors", #M.errors, 0, M.errors[1])

ns = H.LoadShipped()
dofile("community_fixture.lua")(ns)
local native = GetNativeRealmID
GetNativeRealmID, GetRealmID = function() return 0 end, function() return 0 end
GetNormalizedRealmName, GetRealmName = function() return "" end, function() return "" end
M.units.player = { faction="Alliance", class="MAGE", name="Example", guid="Player-6941-0000DEAD" }
M.FireEvent("PLAYER_LOGIN")
M.RunTimers()
M.chat = {}
SlashCmdList.FOREVERUNITFRAMES("votedebug")
local debugText = table.concat(M.chat, " ")
H.checkTrue("live login inputs", debugText:find("server=6941 realm=EUPvE faction=Alliance ready=true", 1, true))
H.check("no GUID in debug", debugText:find("DEAD", 1, true), nil)
H.check("no errors after real login inputs", #M.errors, 0, M.errors[1])
GetRealmID, GetNativeRealmID, GetNormalizedRealmName, GetRealmName = oldRealmID, native, oldName, oldRaw

-- The filter can already be open when the first saved book is attached.
ns = H.LoadShipped()
dofile("community_fixture.lua")(ns)
ForeverUnitFramesDB = { communityVotes = { EUPvEA = {
    id = "1111111111111111", rows = { ["u12.1111111111111111"] = 1 },
} } }
GetRealmID, GetNativeRealmID = function() return 0 end, function() return 0 end
GetNormalizedRealmName, GetRealmName = function() return "" end, function() return "" end
M.units.player = { faction="Alliance", class="MAGE", name="Example" }
M.FireEvent("PLAYER_LOGIN")
M.RunTimers()
ns.Gallery.Open()
page = ns.Options.page
page.sort.opts.set("mine")
H.checkTrue("no scope yet", page.empty:IsShown())
M.units.player.guid = "Player-6941-00001234"
M.Tick(4)
H.check("late realm refreshes favorites", page.empty:IsShown(), false)
H.check("saved favorite visible", page.cards[1].vote.text:GetText(), "1")
GetRealmID, GetNativeRealmID, GetNormalizedRealmName, GetRealmName = oldRealmID, native, oldName, oldRaw
H.check("no errors in favorites", #M.errors, 0, M.errors[1])
