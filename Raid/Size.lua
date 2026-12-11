local _, ns = ...

-- Which size profile is active: the party's, 5, while a party shows the
-- raid view (showInParty). Else 10, 20 or 40: a fixed sizeMode wins. AUTO: inside
-- a raid instance its size (GetInstanceInfo's maxPlayers, never secret),
-- so a raid that is not full yet already gets its layout; elsewhere the
-- member count and the highest occupied group (five to a group), so
-- nobody sits in a group the profile does not show. RAID_SIZE_CHANGED
-- (size) fires when it changes.
local Size = {}
ns.RaidSize = Size

local function bucket(n)
    if n <= 10 then return 10 elseif n <= 20 then return 20 end
    return 40
end

-- Pure, for anything but the party's view. mode: the sizeMode setting; instanceType and maxPlayers as
-- GetInstanceInfo returns them; members: GetNumGroupMembers();
-- highestGroup: the highest occupied raid group, nil when unknown.
function Size.Detect(mode, instanceType, maxPlayers, members, highestGroup)
    if mode ~= "AUTO" then return tonumber(mode) end
    if instanceType == "raid" and type(maxPlayers) == "number" and maxPlayers > 0 then
        return bucket(maxPlayers)
    end
    return bucket(math.max(members or 0, 5 * (highestGroup or 0)))
end

-- The highest raid group anyone is in, nil outside a raid or when no
-- group can be read (secret values are skipped).
function Size.HighestGroup(members)
    if not IsInRaid() then return nil end
    local highest
    for i = 1, members do
        local ok, _, _, subgroup = pcall(GetRaidRosterInfo, i)
        subgroup = ok and ns.Secrets.Plain(subgroup, "number") or nil
        if subgroup and (highest == nil or subgroup > highest) then
            highest = subgroup
        end
    end
    return highest
end

local current

-- The active size; nil before the raid profile is attached.
function Size.Current()
    return current
end

-- In a raid whose frames show size at least: Elements/Range.lua checks its
-- cells in turns from 20 on, Elements/Castbar.lua thins the time text at 40
-- (Stephan: a 10 is no problem).
function Size.AtLeast(size)
    return current ~= nil and current >= size and IsInRaid() == true
end

function Size.Update()
    if not ns.RaidConfig.Profile() then return nil end
    local _, instanceType, _, _, maxPlayers = GetInstanceInfo()
    local members = GetNumGroupMembers()
    local size = ns.Raid.PARTY_SIZE
    if IsInRaid() or not IsInGroup() or ns.RaidConfig.Get("general", "showInParty") ~= true then
        size = Size.Detect(ns.RaidConfig.Get("general", "sizeMode"), instanceType, maxPlayers, members,
            Size.HighestGroup(members))
    end
    if size ~= current then
        current = size
        ns.ConfigTouched()
        ns.Fire("RAID_SIZE_CHANGED", size)
    end
    return size
end

local EVENTS = { "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "PLAYER_DIFFICULTY_CHANGED",
    "INSTANCE_GROUP_SIZE_CHANGED", "GROUP_ROSTER_UPDATE" }
for _, event in ipairs(EVENTS) do
    ns.On(event, function() Size.Update() end)
end

-- sizeMode or showInParty changed, or everything at once (a reset or an
-- import).
ns.Listen("RAID_CONFIG_CHANGED", function(scope, key)
    if scope == nil or (scope == "general" and (key == nil or key == "sizeMode" or key == "showInParty")) then
        Size.Update()
    end
end)
