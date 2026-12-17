local _, ns = ...

-- The main raid panel: the first panel (Raid/Panel.lua), with the blocks
-- of the grouping (Raid/Layout.lua) the own panels leave it, and its
-- position in the raid profile's x / y. ns.RaidHeader is that panel,
-- with what only the main panel answers: whether the raid frames are
-- on, whether they take a 5-player group, the shape of its blocks.
local Panel, Layout, Cell = ns.RaidPanel, ns.RaidLayout, ns.RaidCell

local function get(key) return ns.RaidConfig.Get(ns.Raid.Scope(Cell.Size()), key) end
local function general(key) return ns.RaidConfig.Get("general", key) end

local Header

-- The numbers Raid/Layout.lua works with: the main panel's own settings.
local function shape() return Panel.Shape(get, Panel.BLOCK_SCOPE) end

Header = Panel.New({
    id = "main", name = "ForeverUnitFramesRaid", xKey = "x", yKey = "y",
    -- The grouping's blocks but those the own panels moved out
    -- (Raid/OwnPanels.lua, made after this panel).
    blocks = function(size) return ns.RaidOwnPanels.MainBlocks(size) end,
    shape = shape,
    -- By role: the blocks group by role (Raid/Layout.lua), raid order within.
    attributes = function(a) a.sortMethod = get("sortBy") == "NAME" and "NAME" or "INDEX" end,
    enabled = Panel.Enabled,
    hideEmpty = function() return get("hideEmpty") end,
    -- Blizzard's word for a raid and the size.
    label = function() return ("%s %d"):format(Layout.Title({ kind = "NONE" }), Cell.Size()) end,
    showTest = function(P) ns.RaidTestMode.Show(P) end,
    hideTest = function(P) if ns.RaidTestMode then ns.RaidTestMode.Hide(P) end end,
})
ns.RaidHeader = Header

Header.PANEL_SCOPE = Panel.PANEL_SCOPE
Header.BLOCK_SCOPE = Panel.BLOCK_SCOPE
Header.Enabled = Panel.Enabled

-- The raid view in party: a 5-player group shows here, the party frames
-- hide (Units/Party.lua asks).
function Header.ReplacesParty()
    return Header.Enabled() and general("showInParty") == true
end

-- Built once, out of combat, after the raid profile is attached: every
-- panel, the main one first.
function Header.Create()
    if Header.anchor then return Header.anchor end
    Panel.CreateAll()
    -- The party block may have been styled before the raid profile was
    -- there to ask; only the raid view in party changes its answer.
    if Header.ReplacesParty() then ns.AfterCombat("partyStyle", ns.Party.StyleAll) end
    return Header.anchor
end

-- Raid view in party switched, or the raid frames: the party block.
ns.Listen("RAID_CONFIG_CHANGED", function(scope, key)
    if not Header.anchor then return end
    if scope == nil or (scope == "general" and (key == nil or key == "enabled" or key == "showInParty")) then
        ns.AfterCombat("partyStyle", ns.Party.StyleAll)
    end
end)

-- Count distinct raid tokens. A player can appear on several panels,
-- and an own panel can take whole groups out of the main one.
function Header.VisibleMembers()
    local seen, count = {}, 0
    for _, button in ipairs(Cell.buttons) do
        local unit = ns.Secrets.Plain(button.unit, "string")
        if unit and unit:match("^raid%d+$") and not seen[unit] and button:IsVisible() then
            seen[unit] = button
            count = count + 1
        end
    end
    return count, seen
end

-- At battleground entry the last roster event can precede the full
-- count or even the members' names. SecureGroupHeaders skip nameless
-- entries. Check again after loading, including the unchanged-size case.
local ENTRY_CHECKS = { 0, 1, 4 }
local entry = 0
local function inBattleground()
    local _, kind = GetInstanceInfo()
    return kind == "pvp"
end

local function checkRoster(run)
    if run ~= entry or not Header.anchor or not Header.Enabled() or not inBattleground()
        or not IsInRaid() or ns.RaidTestMode.IsOn() or not UIParent:IsVisible() then return end
    local previous = ns.RaidSize.Current()
    local size = ns.RaidSize.Update()
    -- A size change already schedules the new layout. A fixed profile
    -- may deliberately show only part of a larger battleground.
    if size == previous and Header.VisibleMembers() < math.min(size, GetNumGroupMembers()) then
        Panel.RefreshAll()
    end
end

local function entering()
    entry = entry + 1
    if not inBattleground() then return end
    local run = entry
    for _, delay in ipairs(ENTRY_CHECKS) do
        C_Timer.After(delay, function()
            if run == entry then ns.AfterCombat("raidBattleground", function() checkRoster(run) end) end
        end)
    end
end
ns.On("PLAYER_ENTERING_WORLD", entering)
ns.On("LOADING_SCREEN_DISABLED", entering)
ns.On("ZONE_CHANGED_NEW_AREA", entering)
