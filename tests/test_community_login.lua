local M = H.M
local function login(db, combat)
    local ns = H.LoadShipped()
    dofile("community_fixture.lua")(ns)
    _G.ForeverUnitFramesDB = db
    M.addonVersion = "0.105.0"
    M.combat = combat or false
    M.LoadingScreenStarts()
    M.FireEvent("PLAYER_LOGIN")
    M.FireEvent("PLAYER_ENTERING_WORLD", true, false)
    H.check("no announcement behind loading screen", ns.Gallery.announcement, nil)
    M.LoadingScreenEnds()
    M.RunTimers()
    return ns
end

local function click(b) b:GetScript("OnClick")(b) end
local db = {}
local ns = login(db, true)
H.check("wait for combat", db.communityAnnounced, nil)
M.SetCombat(false)
M.RunTimers()
local notice = ns.Gallery.announcement
H.checkTrue("announcement opens", notice and notice:IsVisible())
H.checkTrue("record announced", db.communityAnnounced)
notice:Hide()
H.check("close does not mark visited", db.communitySeen, nil)
M.FireEvent("PLAYER_LOGOUT")
ns = login(db)
H.check("only once", ns.Gallery.announcement, nil)
ns.Options.Open()
local b = ns.Options.navButtons.community
H.checkTrue("new on second login", b.glow:IsShown())
b:GetScript("OnUpdate")(b, 0.5)
click(b)
H.checkTrue("one click opens cards", ns.Options.page.cards and ns.Options.page:IsVisible())
H.check("pulse stops", b:GetScript("OnUpdate"), nil)
H.check("glow gone", b.glow:IsShown(), false)
H.checkTrue("visit recorded", db.communitySeen)
click(ns.Options.navButtons.general)
H.check("ordinary navigation stays open", ns.Options.IsOpen(), true)
H.check("left community", ns.Options.currentScope, "general")
M.FireEvent("PLAYER_LOGOUT")
ns = login(db)
ns.Options.Open()
H.check("no pulse on reload", ns.Options.navButtons.community.glow, nil)
ns = login({})
click(ns.Gallery.announcement.open)
H.checkTrue("announcement opens gallery", ns.Options.IsOpen() and ns.Options.currentScope == "community")
H.check("announcement closed", ns.Gallery.announcement:IsShown(), false)
H.checkTrue("opening via announcement counts", ForeverUnitFramesDB.communitySeen)

-- Reboot with the actual account table after logout while trying a layout.
for _, raid in ipairs({ false, true }) do
    ns = login(db)
    ns.Config.Set("player", "width", 244)
    ns.RaidConfig.Set("r20", "cellWidth", 146)
    local active = ns.UnitProfiles.Active()
    local oldRaid = ns.RaidProfiles.ExportAll()
    local oldUnit = ns.Codec.Encode(ns.Config.Profile())
    H.checkTrue("try before reload", ns.Community.Try(ns.Community.Filter(raid)[1], 20))
    H.check("trial cannot be shared", ns.Community.ShareCode(raid), nil)
    M.FireEvent("PLAYER_LOGOUT")
    ns = login(db)
    H.check("no trial on reload", ns.Community.Active(), false)
    H.check("original name", ns.UnitProfiles.Active(), active)
    H.check("original unit profile", ns.Codec.Encode(ns.Config.Profile()), oldUnit)
    H.check("original raid sizes", ns.RaidProfiles.ExportAll(), oldRaid)
    H.check("no errors", #M.errors, 0, M.errors[1])
end
