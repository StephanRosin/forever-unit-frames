local _, ns = ...

-- What's new: the news of a version, keyed by the version in the TOC
-- (## Version). An entry lists locale keys, one line each, and may name
-- an action for the window's left button. A version without an entry has
-- no news. Options/News.lua shows an entry; /fuf news shows any.
--
-- Only an entry with announce = true (a big release) shows by itself, or
-- with announce = a game locale code ("koKR") only on a client in that
-- language; a
-- small release's news waits for /fuf news, and its login records
-- nothing, so a later announced version still shows.
--
-- Once per new announced version, after login: a moment after the login loading
-- screen is gone (LOADING_SCREEN_DISABLED, then SHOW_DELAY seconds) and
-- out of combat. Not at PLAYER_LOGIN: UIParent shows again after the
-- loading screen, and its OnShow closes every UISpecialFrames window
-- (Blizzard_UIParent/UIParent.lua "UI.TopLevelParentShown" ->
-- Blizzard_Game/Shared/Game.lua CloseAllWindows), ours included; the
-- delay lets that OnShow run first. If UIParent is still hidden when the
-- delay ran out, the news waits for its next OnShow (once) and the delay
-- again. ForeverUnitFramesDB.newsSeen is the newest
-- version this account has had news for. The news of the TOC version
-- shows when that version has an announced entry and
--   * newsSeen is an older version, or
--   * there is no newsSeen (or none that is a string), but the
--     SavedVariables held a unit-frame profile or raid profiles before
--     this login: an update from a version before the news.
-- A fresh install (neither) shows nothing and records the version at once
-- (News.Begin), so a logout before the deferred check still counts. A
-- login that shows the news records its version as newsSeen once the
-- window is visible (a downgrade
-- shows nothing and keeps the newer one). A version without news shows
-- and records nothing.
local News = {}
ns.News = News

News.ENTRIES = {
    ["0.22.0"] = {
        announce = true,
        lines = { "NEWS_0_22_0_RAID", "NEWS_0_22_0_BLOCKS", "NEWS_0_22_0_PROFILES", "NEWS_0_22_0_TEMPLATES",
            "NEWS_0_22_0_PANELS", "NEWS_0_22_0_OWN", "NEWS_0_22_0_DEBUFFS", "NEWS_0_22_0_ICONS",
            "NEWS_0_22_0_CLICK", "NEWS_0_22_0_BUFFS", "NEWS_0_22_0_WINDOW", "NEWS_0_22_0_BLIZZARD",
            "NEWS_0_22_0_UNITS", "NEWS_0_22_0_MENUS", "NEWS_0_22_0_RAID_OFF",
            "NEWS_0_22_0_LOOK" },
        action = { text = "NEWS_OPEN_RAID", run = function() ns.RaidOptions.Open() end },
    },
    -- The account's list of hidden auras is on General > Auras.
    ["0.23.0"] = {
        announce = true,
        lines = { "NEWS_0_23_0_HIDDEN", "NEWS_0_23_0_ADD", "NEWS_0_23_0_CLICK", "NEWS_0_23_0_OWN",
            "NEWS_0_23_0_ELITE", "NEWS_0_23_0_TOOLS", "NEWS_0_23_0_LOOK" },
        action = { text = "NEWS_OPEN_HIDDEN", run = function() ns.Options.Open("general", "auras") end },
    },
    -- The five-second rule is on by default: its button opens where it is
    -- switched off (the player frame's Bars tab).
    ["0.24.0"] = {
        announce = true,
        lines = { "NEWS_0_24_0_FSR", "NEWS_0_24_0_GROUP", "NEWS_0_24_0_COMBAT" },
        action = { text = "NEWS_OPEN_FSR", run = function() ns.Options.Open("player", "bars") end },
    },
    -- The shield watch is off by default: the button opens where it is
    -- switched on (the player frame's Extras tab, section Shield watch).
    ["0.25.0"] = {
        announce = true,
        lines = { "NEWS_0_25_0_SHIELDS", "NEWS_0_25_0_SHIELDS_MORE" },
        action = { text = "NEWS_OPEN_SHIELDS", run = function() ns.Options.Open("player", "extras") end },
    },
    ["0.25.1"] = {
        lines = { "NEWS_0_25_1_COMBAT_JOIN", "NEWS_0_25_1_SHIELDS_PLACE" },
    },
    ["0.26.0"] = {
        announce = true,
        lines = { "NEWS_0_26_0_NAMES", "NEWS_0_26_0_SWITCH", "NEWS_0_26_0_EXPIRING" },
        action = { text = "NEWS_OPEN_RAID", run = function() ns.RaidOptions.Open() end },
    },
    -- Click-casting's spell and rank dropdowns: the button opens its tab.
    ["0.27.0"] = {
        lines = { "NEWS_0_27_0_SPELLS", "NEWS_0_27_0_UNIT_TAB" },
        action = { text = "NEWS_OPEN_RAID", run = function() ns.RaidOptions.Open(nil, "clickCast") end },
    },
    -- The debuff-coloured cell border and the power strip's height: the
    -- button opens the Debuffs tab.
    ["0.28.0"] = {
        lines = { "NEWS_0_28_0_DISPEL_BORDER", "NEWS_0_28_0_POWER_HEIGHT" },
        action = { text = "NEWS_OPEN_RAID", run = function() ns.RaidOptions.Open(nil, "debuffs") end },
    },
    -- Named unit frame profiles; the Profiles page (decision 78). Not announced.
    ["0.32.0"] = {
        lines = { "NEWS_0_32_0_PROFILES", "NEWS_0_32_0_PAGE" },
    },
    -- "Edit Frame" in the unit menu. Not announced.
    ["0.33.0"] = {
        lines = { "NEWS_0_33_0_EDIT", "NEWS_0_33_0_FIXES" },
    },
    ["0.34.0"] = {
        lines = { "NEWS_0_34_0_COMBAT", "NEWS_0_34_0_CASTBAR", "NEWS_0_34_0_MORE" },
    },
    ["0.35.0"] = {
        lines = { "NEWS_0_35_0_SEARCH", "NEWS_0_35_0_KEYS", "NEWS_0_35_0_SOLO" },
    },
    ["0.36.0"] = {
        lines = { "NEWS_0_36_0_SORT" },
    },
    ["0.36.1"] = {
        lines = { "NEWS_0_36_1_KEY", "NEWS_0_36_1_STRONGER" },
    },
    ["0.37.0"] = {
        lines = { "NEWS_0_37_0_TOTOT", "NEWS_0_37_0_FSR" },
    },
    ["0.37.1"] = {
        lines = { "NEWS_0_37_1_BUFFS" },
    },
    -- Announced on Korean clients only: the translation is their news.
    ["0.38.0"] = {
        announce = "koKR",
        lines = { "NEWS_0_38_0_KOKR", "NEWS_0_38_0_FONT" },
    },
    ["0.39.0"] = {
        lines = { "NEWS_0_39_0_OPACITY" },
    },
    -- The tidier options: the threat bar is the move players may miss.
    ["0.40.0"] = {
        lines = { "NEWS_0_40_0_MENU", "NEWS_0_40_0_MOVED", "NEWS_0_40_0_RAID" },
    },
    ["0.41.0"] = {
        lines = { "NEWS_0_41_0_BLIZZARD_AURAS" },
    },
    ["0.42.0"] = {
        lines = { "NEWS_0_42_0_AURA_TIME" },
    },
    ["0.43.0"] = {
        lines = { "NEWS_0_43_0_MENU_CLICK" },
    },
    ["0.44.0"] = {
        lines = { "NEWS_0_44_0_SHIELD" },
    },
    ["0.45.0"] = {
        lines = { "NEWS_0_45_0_ROW_GAP" },
    },
    ["0.46.0"] = {
        lines = { "NEWS_0_46_0_BORDER" },
    },
    ["0.46.1"] = {
        lines = { "NEWS_0_46_1_COMBAT_END" },
    },
    ["0.46.2"] = {
        lines = { "NEWS_0_46_2_FIXES" },
    },
    ["0.47.0"] = {
        lines = { "NEWS_0_47_0_HIDE_IN_GROUP" },
    },
    ["0.48.0"] = {
        lines = { "NEWS_0_48_0_BOSS" },
    },
    ["0.48.1"] = {
        lines = { "NEWS_0_48_1_COUNT" },
    },
    ["0.49.0"] = {
        lines = { "NEWS_0_49_0_FOCUSTARGET" },
    },
    ["0.50.0"] = {
        lines = { "NEWS_0_50_0_LAYOUT" },
    },
    ["0.51.0"] = {
        lines = { "NEWS_0_51_0_PVPTIMER", "NEWS_0_51_0_PULSE" },
    },
    ["0.52.0"] = {
        lines = { "NEWS_0_52_0_TOTEMS", "NEWS_0_52_0_TOOLS" },
    },
    -- The low mana warning is off by default: the button opens where it is
    -- switched on (the player frame's Bars tab).
    ["0.53.0"] = {
        announce = true,
        lines = { "NEWS_0_53_0_MANA", "NEWS_0_53_0_MANA_CLICK", "NEWS_0_53_0_PROFILES", "NEWS_0_53_0_FIXES" },
        action = { text = "NEWS_OPEN_MANA_WARN", run = function() ns.Options.Open("player", "extras") end },
    },
    ["0.53.1"] = {
        lines = { "NEWS_0_53_1_ENCHANTS", "NEWS_0_53_1_TOTEMS" },
    },
    -- The bar is off by default: the button opens where it is switched on.
    ["0.54.0"] = {
        lines = { "NEWS_0_54_0_SHIELD_BAR", "NEWS_0_54_0_EXTRAS" },
        action = { text = "NEWS_OPEN_SHIELDS", run = function() ns.Options.Open("player", "extras") end },
    },
    ["0.54.1"] = {
        lines = { "NEWS_0_54_1_TOTEMS", "NEWS_0_54_1_CASTBAR" },
    },
    -- Themes (beta), shared by the Forever addons: the button opens the
    -- theme section (General > Frames & addon).
    ["0.55.0"] = {
        announce = true,
        lines = { "NEWS_0_55_0_THEMES", "NEWS_0_55_0_FAMILY", "NEWS_0_55_0_BETA",
            "NEWS_0_55_0_TOTEMS", "NEWS_0_55_0_RAID_TOOLS" },
        action = { text = "NEWS_OPEN_THEME", run = function() ns.Options.Open("general", "frames") end },
    },
    ["0.56.0"] = {
        lines = { "NEWS_0_56_0_AURA_TIME", "NEWS_0_56_0_BAR_WIDTHS", "NEWS_0_56_0_MAIN_TANKS", "NEWS_0_56_0_AURA_FONT" },
    },
    ["0.56.1"] = {
        lines = { "NEWS_0_56_1_CAST_ICON", "NEWS_0_56_1_OPTIONS" },
    },
    ["0.57.0"] = {
        lines = { "NEWS_0_57_0_INVERTED_HEALTH", "NEWS_0_57_0_ICONS", "NEWS_0_57_0_FROST",
            "NEWS_0_57_0_BACKGROUNDS" },
    },
    ["0.58.0"] = {
        lines = { "NEWS_0_58_0_THEME_FONTS", "NEWS_0_58_0_ROLE_ICON" },
    },
    ["0.58.1"] = {
        lines = { "NEWS_0_58_1_MANA_CHAT" },
    },
    ["0.59.0"] = {
        lines = { "NEWS_0_59_0_PORTRAIT_AURA" },
    },
    -- Forever Themes, the hub addon: the button shows its download link.
    ["0.60.0"] = {
        announce = true,
        lines = { "NEWS_0_60_0_HUB", "NEWS_0_60_0_DEFAULTS", "NEWS_0_60_0_FONT", "NEWS_0_60_0_SOUND" },
        action = { text = function() return LibForeverThemes.Text("HUB_LINK", ns.Locale.Current()) end,
            run = function() LibForeverThemes.ShowHubLink(nil, ns.Locale.Current()) end },
    },
    ["0.60.1"] = {
        lines = { "NEWS_0_60_1_FIXES" },
    },
    ["0.61.0"] = {
        lines = { "NEWS_0_61_0_SQUARE" },
    },
    ["0.62.0"] = {
        lines = { "NEWS_0_62_0_SPACING", "NEWS_0_62_0_ROLE" },
    },
    ["0.63.0"] = {
        lines = { "NEWS_0_63_0_ENCHANTS" },
    },
    ["0.64.0"] = {
        lines = { "NEWS_0_64_0_MISSING", "NEWS_0_64_0_ENCHANT_ROW" },
    },
    ["0.65.0"] = {
        lines = { "NEWS_0_65_0_FILL" },
    },
    ["0.79.0"] = {
        lines = { "NEWS_0_79_0_PARTY_PROFILE" },
    },
    ["0.79.1"] = {
        lines = { "NEWS_0_79_1_SMART_BUFF_RAID" },
    },
    ["0.80.0"] = {
        lines = { "NEWS_0_80_0_PARTY_LINES" },
    },
    ["0.81.0"] = {
        lines = { "NEWS_0_81_0_CELL_COLORS", "NEWS_0_81_0_PARTY_GRID" },
    },
    ["0.81.1"] = {
        lines = { "NEWS_0_81_1_GREY_LEVEL" },
    },
    ["0.81.2"] = {
        lines = { "NEWS_0_81_2_MBB" },
    },
    ["0.81.3"] = {
        lines = { "NEWS_0_81_3_CAST_NAME" },
    },
    ["0.82.0"] = {
        lines = { "NEWS_0_82_0_INDICATORS", "NEWS_0_82_0_COPY" },
    },
    ["0.82.1"] = {
        lines = { "NEWS_0_82_1_TOTEMS" },
    },
    -- Raid frames for healers (CurseForge comment, 10.12.2026); the button
    -- opens the setup wizard.
    ["0.83.0"] = {
        announce = true,
        lines = { "NEWS_0_83_0_WIZARD", "NEWS_0_83_0_DEBUFFS", "NEWS_0_83_0_HOTS", "NEWS_0_83_0_MANA",
            "NEWS_0_83_0_CLICK", "NEWS_0_83_0_REZ", "NEWS_0_83_0_PARTY" },
        action = { text = "NEWS_OPEN_WIZARD", run = function() ns.RaidWizard.Open() end },
    },
    ["0.83.1"] = {
        lines = { "NEWS_0_83_1_TIMEOUT" },
    },
    -- The new theme Classic 2.0: the button switches to it (through the hub
    -- when the hub sets this addon's theme).
    ["0.85.0"] = {
        announce = true,
        lines = { "NEWS_0_85_0_CLASSIC2", "NEWS_0_85_0_BACK" },
        action = { text = "NEWS_TRY_CLASSIC2", run = function()
            if ns.Themes.FollowsHub() then return ns.Themes.Hub().OpenOptions() end
            ns.Themes.Switch("CLASSIC2")
        end },
    },
    ["0.112.0"] = {
        lines = { "NEWS_0_112_0_ROLES" },
    },
    ["0.111.0"] = {
        lines = { "NEWS_0_111_0_PETS" },
    },
    ["0.109.0"] = {
        lines = { "NEWS_0_109_0_BUFFS", "NEWS_0_109_0_SETUP" },
    },
    ["0.108.0"] = {
        lines = { "NEWS_0_108_0_SHARED", "NEWS_0_108_0_SETUP" },
    },
    ["0.106.0"] = {
        lines = { "NEWS_0_106_0_FADE", "NEWS_0_106_0_SIZE", "NEWS_0_106_0_MOVE" },
    },
    ["0.105.0"] = {
        lines = { "COMMUNITY_ANNOUNCE", "NEWS_0_105_0_HEARTS", "NEWS_0_105_0_MENU" },
        action = { text = "COMMUNITY_OPEN", run = function() ns.Gallery.Open() end },
    },
    ["0.104.1"] = {
        lines = { "NEWS_0_104_1_BUFF_TOOLTIP" },
    },
    ["0.104.0"] = {
        lines = { "NEWS_0_104_0_LOOK", "NEWS_0_104_0_LINES" },
    },
    ["0.103.0"] = {
        lines = { "NEWS_0_103_0_OPTIONS", "NEWS_0_103_0_TEXT", "NEWS_0_103_0_CAST",
            "NEWS_0_103_0_COMBO", "NEWS_0_103_0_MANA" },
    },
    ["0.102.0"] = {
        lines = { "NEWS_0_102_0_CHINESE", "NEWS_0_102_0_ESCAPE" },
    },
    ["0.101.0"] = {
        lines = { "NEWS_0_101_0_HEALTH" },
        action = { text = "SECTION_healthWarn", run = function() ns.Options.Open("player", "extras") end },
    },
    ["0.100.0"] = {
        lines = { "NEWS_0_100_0_SHORT" },
    },
    ["0.99.0"] = {
        lines = { "NEWS_0_99_0_SCALE", "NEWS_0_99_0_RAID" },
    },
    ["0.98.3"] = {
        lines = { "NEWS_0_98_3_IMPORT" },
    },
    ["0.98.2"] = {
        lines = { "NEWS_0_98_2_ZOOM", "NEWS_0_98_2_CLASS" },
    },
    ["0.98.1"] = {
        lines = { "NEWS_0_98_1_PULSE" },
    },
    ["0.98.0"] = {
        lines = { "NEWS_0_98_0_FONTS" },
    },
    ["0.97.1"] = {
        lines = { "NEWS_0_97_1_FOCUS" },
    },
    ["0.97.0"] = {
        lines = { "NEWS_0_97_0_LEVEL" },
    },
    ["0.96.3"] = {
        lines = { "NEWS_0_96_3_AURAS" },
    },
    ["0.96.2"] = {
        lines = { "NEWS_0_96_2_GROUPS", "NEWS_0_96_2_DEBUFFS", "NEWS_0_96_2_DEBUG" },
    },
    ["0.96.1"] = {
        lines = { "NEWS_0_96_1_RANGE", "NEWS_0_96_1_DEBUG", "NEWS_0_96_1_MANA" },
        action = { text = "TAB_status", run = function() ns.Options.Open("general", "status") end },
    },
    ["0.96.0"] = {
        lines = { "NEWS_0_96_0_BARS", "NEWS_0_96_0_GRADIENT", "NEWS_0_96_0_STEPS" },
        action = { text = "TAB_bars", run = function() ns.Options.Open("general", "bars") end },
    },
    ["0.95.0"] = {
        lines = { "NEWS_0_95_0_COPY", "NEWS_0_95_0_RAID", "NEWS_0_95_0_LOOK" },
        action = { text = "NEWS_OPEN_RAID", run = function() ns.RaidOptions.Open(nil, "general") end },
    },
    ["0.94.1"] = {
        lines = { "NEWS_0_94_1_TOTEMS" },
    },
    ["0.94.0"] = {
        lines = { "NEWS_0_94_0_ELITE", "NEWS_0_94_0_RANGE", "NEWS_0_94_0_LOWMANA" },
    },
    ["0.93.0"] = {
        lines = { "NEWS_0_93_0_DEFICIT" },
    },
    ["0.92.0"] = {
        lines = { "NEWS_0_92_0_GROUP" },
    },
    ["0.91.0"] = {
        lines = { "NEWS_0_91_0_ROLES" },
    },
    ["0.90.0"] = {
        lines = { "NEWS_0_90_0_SELFCAST", "NEWS_0_90_0_TIMECOLOR" },
    },
    ["0.89.0"] = {
        lines = { "NEWS_0_89_0_ALLOW" },
    },
    ["0.87.0"] = {
        lines = { "NEWS_0_87_0_FOCUS", "NEWS_0_87_0_RANK", "NEWS_0_87_0_BUFFS" },
    },
    ["0.86.1"] = {
        lines = { "NEWS_0_86_1_TIMEOUT" },
    },
    ["0.86.0"] = {
        lines = { "NEWS_0_86_0_ICONS" },
    },
    ["0.85.2"] = {
        lines = { "NEWS_0_85_2_KEY" },
    },
    ["0.85.1"] = {
        lines = { "NEWS_0_85_1_MENU", "NEWS_0_85_1_TOTEMS" },
    },
    ["0.84.0"] = {
        lines = { "NEWS_0_84_0_GOLD", "NEWS_0_84_0_DRAG" },
    },
}

-- The version this client loaded (## Version in the TOC).
function News.Current()
    return C_AddOns.GetAddOnMetadata(ns.name, "Version")
end

-- The news of a version, or nil.
function News.Entry(version)
    if type(version) ~= "string" then return nil end
    return News.ENTRIES[version]
end

-- -1, 0 or 1 as version a is older than, the same as or newer than b:
-- numbers compared one by one, a missing number counts as 0.
function News.Compare(a, b)
    local pa, pb = {}, {}
    for n in a:gmatch("%d+") do pa[#pa + 1] = tonumber(n) end
    for n in b:gmatch("%d+") do pb[#pb + 1] = tonumber(n) end
    for i = 1, math.max(#pa, #pb) do
        local x, y = pa[i] or 0, pb[i] or 0
        if x ~= y then return x < y and -1 or 1 end
    end
    return 0
end

local SHOW_DELAY = 1   -- seconds after the loading screen

local db            -- ForeverUnitFramesDB
local hadSettings   -- it held a profile before this login
local waiting       -- logged in, the loading screen not yet gone

local function seenVersion()
    local seen = db.newsSeen
    if type(seen) == "string" then return seen end
    return nil
end

-- At PLAYER_LOGIN, before anything writes to the SavedVariables. A fresh
-- install records the version here already: News.AtLogin waits for the
-- loading screen and the end of combat, which a logout may come before.
function News.Begin(saved)
    db = saved
    waiting = true
    hadSettings = type(saved.profile) == "table" or type(saved.profiles) == "table" or type(saved.raid) == "table"
    local current = News.Current()
    if not hadSettings and not seenVersion() and News.Entry(current) then db.newsSeen = current end
end

-- Whether this login shows the news of the TOC version (see above): an
-- announced entry only.
function News.Due()
    local current = News.Current()
    local entry = News.Entry(current)
    if not entry or not (entry.announce == true or entry.announce == GetLocale()) then return false end
    local seen = seenVersion()
    if seen then return News.Compare(seen, current) < 0 end
    return hadSettings
end

local function later() C_Timer.After(SHOW_DELAY, function() ns.AfterCombat("news", News.AtLogin) end) end

-- UIParent's next OnShow, once (a hooked script stays: a flag turns it
-- off).
local hooked, waitingForUIParent = false, false
local function afterUIParentShows()
    waitingForUIParent = true
    if hooked then return end
    hooked = true
    UIParent:HookScript("OnShow", function()
        if not waitingForUIParent then return end
        waitingForUIParent = false
        later()
    end)
end

-- Out of combat, after the loading screen: shows the news if due and
-- records the version once the window is visible. With UIParent hidden
-- it would not be (and its OnShow would close it): it waits for it.
function News.AtLogin()
    local due = News.Due()
    -- Share the safe login point. Version news takes precedence so
    -- the player never gets two prompts on top of one another.
    if not due and (db.communitySeen or db.communityAnnounced) then return end
    if not UIParent:IsShown() then return afterUIParentShows() end
    if not due then
        if ns.Gallery.Announce() then db.communityAnnounced = true end
        return
    end
    local current = News.Current()
    -- Opened but not visible with UIParent shown (not expected): nothing
    -- is recorded and nothing waits; the news shows at the next login.
    -- Safe by design: never recorded unseen.
    if ns.NewsWindow.Open(current) and ns.NewsWindow.frame:IsVisible() then db.newsSeen = current end
end

-- The first loading screen after login only; later ones (zone changes)
-- show nothing.
ns.On("LOADING_SCREEN_DISABLED", function()
    if not waiting then return end
    waiting = false
    later()
end)
