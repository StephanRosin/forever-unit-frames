local _, ns = ...

-- Live auras through Blizzard's CustomAuraContainerTemplate
-- (Blizzard_AuraContainer). The client reads the auras and fills the icons
-- from secure code, in combat too; the addon only configures a container
-- (unit, filters, layout) and gives its buttons their look. Our own read
-- path (Elements/Auras.lua) stays for test mode samples and for clients
-- where a container cannot be made.
local AuraContainers = {}
ns.AuraContainers = AuraContainers

AuraContainers.TEMPLATE = "CustomAuraContainerTemplate"
-- The inbound calls this addon makes; a container without them is not
-- used.
AuraContainers.METHODS = { "SetUnit", "GetUnit", "UpdateAllAuras", "AddAuraGroup", "SetAuraGroupEnabled",
    "SetAuraGroupFilterString", "SetAuraGroupMaxFrameCount", "SetAuraGroupLayout", "SetFlowLayoutAxis",
    "SetFlowLayoutAnchorPoint", "SetFlowLayoutGrowthDirection", "SetFlowLayoutMaximumLineSize" }

-- nil until asked; then true or false for the session.
local supported

local function complete(container)
    for _, method in ipairs(AuraContainers.METHODS) do
        if type(container[method]) ~= "function" then return false end
    end
    return true
end

local function probe()
    local ok, container = pcall(CreateFrame, "AuraContainer", nil, UIParent, AuraContainers.TEMPLATE)
    if not ok or type(container) ~= "table" then return false end
    container:Hide()
    local asked, answer = pcall(complete, container)
    return asked and answer
end

-- Whether this client can make aura containers for addons. Asked once,
-- with one hidden test container that is never used again.
function AuraContainers.Supported()
    if supported == nil then supported = probe() end
    return supported
end

-- Settings to container layout ---------------------------------------------------
-- A settings group (frame.auras.buffs / .debuffs, after Auras.Style read
-- its settings) becomes one container with two groups: "own" (yours, at
-- their own size) and "other" (the rest, or everything when yours are not
-- put first). Yours placed freely (group.ownFree) need a second container:
-- a container's groups share its one flow, and the container has one
-- anchor (Blizzard_CustomAuraContainer.lua, Blizzard_AuraContainerFlowLayout
-- .lua). Listed target debuffs can follow "own" into either container.
-- Plain values in, plain tables out; no widget is touched.
AuraContainers.PARTS = { "own", "other", "allowed" }
local TARGET_DEBUFFS = { "own", "shared", "other", "allowed" }
-- Listed buffs lead the player's and the target's (buffsHighlightAllowed).
local HIGHLIGHT_BUFFS = { "big", "own", "other", "allowed" }
-- Ten years in seconds: longer than any timed aura.
AuraContainers.ANY_DURATION = 10 * 365 * 86400

-- The tracking spells as the container wants them: a map, spell ID ->
-- true (Blizzard_AuraContainerUtil.lua looks up excludeSpellIDs[spellId]).
-- A plain list would hold the IDs as values and exclude nothing.
AuraContainers.TRACKING_SET = {}
for _, id in ipairs(ns.Settings.TRACKING_SPELLS) do AuraContainers.TRACKING_SET[id] = true end

-- The container's own filters for "hide permanent", "hide tracking" and
-- the hidden auras (group.blockSet: the account's and the frame's lists,
-- Core/AuraBlocklist.lua); nil when none is on. The excluded spells are
-- one set: tracking and the lists merged. The client applies them where
-- it allows filtering by spell (CanApplyIdentityCandidateFilters).
-- "Hide longer" is maxDuration itself: the client leaves out auras whose
-- full duration exceeds it, and auras without one.
function AuraContainers.CandidateFilters(group)
    local exclude = ns.AuraBlocklist.Merge(group.hideTracking and AuraContainers.TRACKING_SET or nil, group.blockSet)
    -- Highlighted buffs have their own group: not again here.
    if group.bigOn then exclude = ns.AuraBlocklist.Merge(exclude, group.allowSet) end
    if not (group.hidePermanent or exclude or group.hideLonger or group.priority) then return nil end
    local filters = {}
    -- Boss debuffs lead in their own group (Priority): not again here.
    if group.priority then filters.isBossAura = false end
    if group.hidePermanent then filters.maxDuration = AuraContainers.ANY_DURATION end
    if group.hideLonger then filters.maxDuration = group.hideLonger end
    if exclude then filters.excludeSpellIDs = exclude end
    return filters
end

local HORIZONTAL = { RIGHT = true, LEFT = true }
local FLOW_NAMES = { RIGHT = "Right", LEFT = "Left", UP = "Up", DOWN = "Down" }

-- The container's flow: axis, the corner icons start in, both growth
-- directions and the row length at which icons wrap. A fixed number per
-- row is that many icons of the normal size; Auto is the frame's length.
function AuraContainers.Flow(group)
    local Layout = ns.Layout
    local primary = group.primary
    local row = Layout.AuraRowDirection(primary, group.row)
    local horizontal = HORIZONTAL[primary]
    local h, v = primary, row
    if not horizontal then h, v = row, primary end
    local perRow, lineSize = group.perRowSetting, group.length
    if perRow > 0 then lineSize = perRow * group.size + (perRow - 1) * group.spacing end
    return {
        axis = horizontal and AnchorUtil.FlowLayoutAxis.Horizontal or AnchorUtil.FlowLayoutAxis.Vertical,
        anchor = Layout.AuraCorner(primary, row),
        horizontal = AnchorUtil.FlowDirection[FLOW_NAMES[h]],
        vertical = AnchorUtil.FlowDirection[FLOW_NAMES[v]],
        -- The client adds snapped sizes up one by one: half a pixel of slack,
        -- so rounding cannot push the last icon of a row onto the next.
        lineSize = math.max(lineSize, group.size) + ns.Pixel.One() / 2,
    }
end

-- Let the client measure each button (CustomAuraContainerFlowLayoutMixin).
-- Auras can be restricted even out of combat. If a button refuses a
-- smaller size, forcing the new width here would overlap its neighbour.
local function describe(group, enabled, filter, newLine)
    local spacing = group.spacing
    local rows = spacing + (group.rowGap or 0)
    return {
        enabled = enabled and true or false,
        filter = filter,
        max = group.max,
        layout = { elementSpacing = spacing, lineSpacing = rows,
            groupSpacing = spacing, groupLineSpacing = rows, forceNewLine = newLine },
        -- Any maxDuration hides auras without one; this one keeps every
        -- timed aura (it is compared with the aura's full duration).
        candidateFilters = AuraContainers.CandidateFilters(group),
    }
end

-- Boss debuffs and crowd control first (debuffsPriority, the party's
-- debuffs): two groups lead the container, "boss" (isBossAura, gold
-- border, at most bossMax) and "cc" (CROWD_CONTROL, at most ccMax); every
-- other group of it leaves both out (!CROWD_CONTROL, isBossAura false), so
-- none shows twice. They come on top of the group's maximum. With the
-- setting off every filter is as it was. The raid cells' debuff row
-- (Raid/CellAuras.lua) takes the same caps and border.
AuraContainers.PRIORITY = { bossMax = 2, ccMax = 1, bossBorder = { 1, 0.82, 0 }, parts = { "boss", "cc" } }

function AuraContainers.PriorityApplies(scope)
    return ns.Settings.AppliesTo(ns.Settings.Get("debuffsPriority"), scope)
end

-- A filter of the rest: crowd control left out while it leads.
local function rest(group, filter)
    if filter and group.priority then return filter .. "|!CROWD_CONTROL" end
    return filter
end

function AuraContainers.PriorityPart(group, part)
    local P, boss = AuraContainers.PRIORITY, part == "boss"
    local saved = group.priority
    group.priority = false
    local base = AuraContainers.CandidateFilters(group)
    group.priority = saved
    local candidates = {}
    for k, v in pairs(base or {}) do candidates[k] = v end
    candidates.isBossAura = boss
    local filter = boss and group.filter or group.filter .. "|CROWD_CONTROL"
    local p = describe(group, group.enabled and group.priority == true, filter, false)
    p.max = math.min(boss and P.bossMax or P.ccMax, group.max)
    p.candidateFilters = candidates
    return p
end

-- Only the client can separate casters and spells during combat. The same
-- list either follows yours at their size or appears as normal exceptions.
local function listedPart(group, active, newLine)
    local p = describe(group, group.enabled and group.allowSet ~= nil and not group.far and active,
        rest(group, group.allowFilter or group.filter), newLine)
    local filters = p.candidateFilters or {}
    filters.includeSpellIDs = group.allowSet
    p.candidateFilters = filters
    return p
end

-- Listed buffs, from anyone and first in the row. Listed by hand, so only
-- the hidden auras leave one out, not the tracking and duration switches.
-- On a unit whose buffs the client does not pick by spell (an enemy) it
-- shows none here and the rest keep them.
local function bigPart(group)
    local p = describe(group, group.enabled and group.bigOn, group.allowFilter or group.filter, false)
    p.candidateFilters = { includeSpellIDs = group.allowSet, excludeSpellIDs = group.blockSet }
    return p
end

-- One container group: shown or not, filter, maximum and layout. Split
-- (yours first, or borders by caster): "own" takes the PLAYER filter,
-- "other" the rest (nothing when only yours are shown); with "mine first"
-- yours are at the own size and the rest start a new line, unless they
-- share the rows (ownSameRow). Otherwise "own" is off and "other" shows
-- everything the group's filter lets through. apart: yours are in their
-- own container (default: group.ownFree); then "own" is off here and the
-- rest start at the first row.
function AuraContainers.Part(group, part, apart)
    if apart == nil then apart = group.ownFree end
    -- Out of sight the client knows no casters: "PLAYER" and "!PLAYER" both take every aura.
    local split = (group.highlightOwn or group.casterBorder) and not group.far
    if part == "big" then
        return bigPart(group)
    elseif part == "allowed" then
        return listedPart(group, not group.shared and not group.bigOn,
            split and group.highlightOwn and not group.ownSameRow and not apart)
    elseif part == "shared" then
        return listedPart(group, group.shared and not apart, false)
    elseif part == "own" then
        return describe(group, group.enabled and split and not apart, rest(group, group.ownFilter), false)
    elseif split then
        local p = describe(group, group.enabled and group.otherFilter ~= nil, rest(group, group.otherFilter or group.filter),
            group.highlightOwn and not group.ownSameRow and not apart)
        if group.shared then
            local filters = p.candidateFilters or {}
            filters.excludeSpellIDs = ns.AuraBlocklist.Merge(filters.excludeSpellIDs, group.allowSet)
            p.candidateFilters = filters
        end
        return p
    end
    return describe(group, group.enabled, rest(group, group.filter), false)
end

-- The separate container is off unless yours are placed freely.
function AuraContainers.FreePart(group, part)
    if part == "shared" then return listedPart(group, group.shared and group.ownFree, false) end
    return describe(group, group.enabled and group.ownFree and not group.far, rest(group, group.ownFilter), false)
end

-- The player's buffs' "lead" group: on while the weapon enchants sit in
-- the first row; one buff (any the group shows) as wide as the enchants
-- along the row, without height. The next group's groupSpacing adds the
-- last gap.
function AuraContainers.LeadPart(frame)
    local group, n = frame.auras.buffs, frame.enchantLead or 0
    local length = math.max(n * (group.size + group.spacing) - group.spacing, 0)
    local horizontal = HORIZONTAL[group.primary]
    -- With highlighted buffs any buff may be the first one shown.
    local filter, candidates = group.filter, nil
    if group.bigOn then
        filter, candidates = group.allowFilter, { excludeSpellIDs = group.blockSet }
    else
        candidates = AuraContainers.CandidateFilters(group)
    end
    return {
        enabled = group.enabled and n > 0 and ns.Config.Get(frame.key, "weaponEnchantsSameRow") == true,
        filter = filter,
        max = 1,
        layout = { elementWidth = horizontal and length or 0, elementHeight = horizontal and 0 or length,
            elementSpacing = 0, lineSpacing = 0, groupSpacing = 0, groupLineSpacing = 0, forceNewLine = false },
        candidateFilters = candidates,
    }
end

-- The lead's button only holds room: no look, no size, no mouse.
function AuraContainers.InitSpacer(button)
    button:SetSize(0, 0)
    pcall(button.SetMouseClickEnabled, button, false)
    pcall(button.SetMouseMotionEnabled, button, false)
end

-- A buff's border colour by caster (own or other group), or nil.
function AuraContainers.CasterBorder(group, own)
    if not group.casterBorder then return nil end
    return own and group.ownBorder or group.otherBorder
end

-- Buttons -----------------------------------------------------------------------
-- The container makes its buttons (a batch at a time, possibly in combat)
-- and hands each to initializeFrame before it locks them against us while
-- auras are secret. There they get our regions and look, and the regions
-- the client fills are registered: icon, swipe (its countdown numbers are
-- the time left), stack count and, for debuffs, the border coloured by
-- dispel type through our colour curve. Tooltips are the container's own.

-- Debuff border: our white texture keeps its asset; the client colours it
-- from the curve, for debuffs without a dispel type too (the NONE colour).
function AuraContainers.DispelOptions()
    return {
        style = Enum.CustomAuraButtonDispelTypeTextureStyle.PreserveAsset,
        showWithoutDispelType = true,
        customDispelColorCurve = ns.AuraButton.DispelCurve(),
    }
end

-- A decorated button's regions handed to the client: icon, swipe, count
-- and, for a debuff, the border coloured by dispel type. Tooltips on
-- hover, clicks through to the unit button below. In initializeFrame
-- only (Raid/CellAuras.lua wires its debuff icons the same way).
function AuraContainers.Wire(button, isDebuff, buffUnit)
    button:SetIcon(button.icon)
    button:SetDurationCooldown(button.cooldown)
    button:SetApplicationCount(button.count)
    if isDebuff then button:AddDispelTypeTexture(button.border, AuraContainers.DispelOptions()) end
    button:SetTooltipAnchorPoint(ns.AuraButton.TooltipAnchor(buffUnit))
    pcall(button.SetMouseClickEnabled, button, false)
end

-- Clicks on a button: the player's buffs cancel on right-click when
-- cancelBuffs is on (the client's own secure click, so in combat too);
-- otherwise every click passes through to the unit button below.
function AuraContainers.Clicks(button, frame, isDebuff)
    local cancel = not isDebuff and frame.key == "player" and ns.Config.Get("player", "cancelBuffs") == true
    if button.SetCancelAuraButtons then button:SetCancelAuraButtons(cancel and "RightButtonUp" or nil) end
    pcall(button.SetMouseClickEnabled, button, cancel)
end

-- entry = { frame, key, isDebuff, buttons }; own: the button belongs to
-- the "own" group (drawn at the own size).
-- boss: a boss debuff (Priority): drawn as a buff is, so the gold
-- border holds instead of the dispel type's colour (as Raid/CellAuras.lua).
local function borderOf(group, record)
    if record.boss then return AuraContainers.PRIORITY.bossBorder end
    -- shortcut: highlighted buffs keep the plain border (one group for all
    -- casters); split it by caster if the caster colours are missed there.
    if record.big then return nil end
    return AuraContainers.CasterBorder(group, record.own)
end

local function sizeOf(group, record)
    if record.big then return group.bigSize end
    return record.own and group.ownSize or group.size
end

-- big: a highlighted buff, at the size set for those.
function AuraContainers.InitButton(entry, own, button, boss, big)
    local AuraButton = ns.AuraButton
    local group = entry.frame.auras[entry.key]
    local record = { button = button, own = own, boss = boss, big = big }
    local size = sizeOf(group, record)
    local debuffLook = entry.isDebuff and not boss
    AuraButton.Decorate(button, debuffLook)
    button.casterBorder = borderOf(group, record)
    -- Fonts before the count is registered: the client writes it at once.
    AuraButton.Style(button, entry.frame.key, size, group.showTime)
    entry.buttons[#entry.buttons + 1] = record
    AuraContainers.Wire(button, debuffLook, entry.key == "buffs" and entry.frame.key)
    AuraContainers.Clicks(button, entry.frame, entry.isDebuff)
end

-- Containers per frame ------------------------------------------------------------
-- frame.auraContainers = { buffs = entry, debuffs = entry }, entry =
-- { container, frame, key, isDebuff, buttons, stale, ownContainer (yours
-- placed freely: made the first time they are), ownFailed, apart (yours
-- in ownContainer now) }. Made the first time
-- a frame shows live auras, so the pretend party (test mode only) never
-- gets any. Made and configured out of combat only: the container itself
-- would take settings in combat, but its buttons refuse us while auras
-- are secret, and their size must change together with the layout.

-- The groups a frame has containers for: those whose settings apply to
-- it (the dispels group only on the party). A frame may bring its own
-- list in frame.auraGroupKeys (raid cells: none, Raid/Cell.lua).
local function groupKeys(frame)
    if frame.auraGroupKeys then return frame.auraGroupKeys end
    local keys = {}
    for _, key in ipairs(ns.Settings.AURA_GROUPS) do
        if ns.Settings.AppliesTo(ns.Settings.Get(key .. "Enabled"), frame.key) then keys[#keys + 1] = key end
    end
    frame.auraGroupKeys = keys
    return keys
end

-- Every frame with containers.
local all = setmetatable({}, { __mode = "k" })
-- Frames waiting for the end of combat (to be made or configured).
local waiting = setmetatable({}, { __mode = "k" })
-- Frames whose buttons could not be restyled (auras were secret); tried
-- again after combat.
local stale = setmetatable({}, { __mode = "k" })

-- The unit frames' test mode, where it shows samples (not on raid cells).
local function testing(frame)
    return ns.TestMode ~= nil and ns.TestMode.Covers(frame)
end

local function addPart(container, entry, part, p)
    local ownSize = part == "own" or part == "shared"
    container:AddAuraGroup(part, p.filter, { maxFrameCount = p.max, layout = p.layout,
        candidateFilters = p.candidateFilters,
        initializeFrame = function(button) AuraContainers.InitButton(entry, ownSize, button, nil, part == "big") end })
    container:SetAuraGroupEnabled(part, p.enabled)
end

-- Adds the container of one group to made (before anything can fail).
local function create(frame, key, made)
    local group = frame.auras[key]
    local container = CreateFrame("AuraContainer", nil, frame, AuraContainers.TEMPLATE)
    local entry = { container = container, frame = frame, key = key, isDebuff = group.isDebuff, buttons = {} }
    made[key] = entry
    -- Blizzard's Edit Mode would fill it with made-up auras.
    container:SetEditModePreviewEnabled(false)
    -- First: it leads the flow.
    if frame.key == "player" and key == "buffs" then
        local p = AuraContainers.LeadPart(frame)
        container:AddAuraGroup("lead", p.filter, { maxFrameCount = p.max, layout = p.layout,
            candidateFilters = p.candidateFilters, initializeFrame = AuraContainers.InitSpacer })
        container:SetAuraGroupEnabled("lead", p.enabled)
        entry.lead = true
    end
    -- Boss debuffs and crowd control lead the party's debuffs (on or off
    -- by setting, apply).
    if key == "debuffs" and AuraContainers.PriorityApplies(frame.key) then
        for _, part in ipairs(AuraContainers.PRIORITY.parts) do
            local p, boss = AuraContainers.PriorityPart(group, part), part == "boss"
            container:AddAuraGroup(part, p.filter, { maxFrameCount = p.max, layout = p.layout,
                candidateFilters = p.candidateFilters,
                initializeFrame = function(button) AuraContainers.InitButton(entry, false, button, boss) end })
            container:SetAuraGroupEnabled(part, p.enabled)
        end
        entry.priority = true
    end
    entry.targetDebuffs = frame.key == "target" and key == "debuffs"
    entry.parts = entry.targetDebuffs and TARGET_DEBUFFS or AuraContainers.PARTS
    if key == "buffs" and ns.Settings.AppliesTo(ns.Settings.Get("buffsHighlightAllowed"), frame.key) then
        entry.parts = HIGHLIGHT_BUFFS
    end
    for _, part in ipairs(entry.parts) do
        addPart(container, entry, part, AuraContainers.Part(group, part))
    end
    container:SetUnit(frame.unit or "none")
end

-- The container for yours placed freely, made the first time they are
-- (out of combat: apply). On a refusal it is dropped, reported once, and
-- yours stay with the rest on this frame from then on.
local function ownContainer(frame, entry, group)
    if entry.ownContainer or entry.ownFailed or not group.ownFree then return entry.ownContainer end
    local container
    local ok, err = pcall(function()
        container = CreateFrame("AuraContainer", nil, frame, AuraContainers.TEMPLATE)
        container:SetEditModePreviewEnabled(false)
        addPart(container, entry, "own", AuraContainers.FreePart(group))
        if entry.targetDebuffs then
            addPart(container, entry, "shared", AuraContainers.FreePart(group, "shared"))
        end
        container:SetUnit(frame.unit or "none")
    end)
    if not ok then
        if container then container:Hide() end
        entry.ownFailed = true
        geterrorhandler()(err)
        return nil
    end
    entry.ownContainer = container
    return container
end

-- Whether the client refused the container for yours placed freely on
-- frame (group key): yours stay with the rest there (Auras readFree).
function AuraContainers.OwnRefused(frame, key)
    local entry = frame.auraContainers and frame.auraContainers[key]
    return entry and entry.ownFailed or false
end

-- The same for any frame of a scope (the options grey its place rows).
function AuraContainers.OwnRefusedOn(scope, key)
    for frame in pairs(all) do
        if frame.key == scope and AuraContainers.OwnRefused(frame, key) then return true end
    end
    return false
end

-- Sizes and fonts of every button made so far; buttons made later get
-- them in InitButton. Refused while auras are secret: tried again later.
local function restyle(entry, group)
    local refused = false
    for _, record in ipairs(entry.buttons) do
        local size = sizeOf(group, record)
        record.button.casterBorder = borderOf(group, record)
        if not pcall(ns.AuraButton.Style, record.button, entry.frame.key, size, group.showTime)
            or not pcall(AuraContainers.Clicks, record.button, entry.frame, entry.isDebuff) then
            refused = true
        end
    end
    entry.stale = refused
    return refused
end

-- Room the player's weapon enchants take before the buffs
-- (Elements/WeaponEnchants.lua): a row of their own at the anchor. The
-- client lays out the buffs' rows itself and knows no indented first row:
-- moving the container along the row (as before 0.53.1) moved and
-- shortened every row (reported: rows broken with an enchant on). So the
-- container moves on by one row and its rows keep their length.
-- weaponEnchantsSameRow: in the first row instead. The container stays
-- at the anchor and its first group, "lead", holds one buff at the
-- enchants' length and no height: an empty stretch at the start of the
-- first row only (AnchorUtil.ApplyFlowLayout; groups filter on their own,
-- so the buff still shows in its group).
local STEP_DIRECTION = { RIGHT = { 1, 0 }, LEFT = { -1, 0 }, UP = { 0, 1 }, DOWN = { 0, -1 } }

function AuraContainers.Lead(frame, key)
    if key ~= "buffs" then return 0, 0, 0 end
    local n = frame.enchantLead or 0
    if n == 0 then return 0, 0, 0 end
    if ns.Config.Get(frame.key, "weaponEnchantsSameRow") then return 0, 0, 0 end
    local group = frame.auras[key]
    local step = group.size + group.spacing + (group.rowGap or 0)
    local d = STEP_DIRECTION[ns.Layout.AuraRowDirection(group.primary, group.row)] or STEP_DIRECTION.DOWN
    return step, d[1] * step, d[2] * step
end

local function place(frame, key)
    local Config = ns.Config
    local scope = frame.key
    local region = ns.Auras.AnchorRegion(frame, key, true)
    local x, y = ns.Auras.AnchorOffset(frame, key, region)
    local _, dx, dy = AuraContainers.Lead(frame, key)
    frame.auraContainers[key].container:SetPoint(Config.Get(scope, key .. "Point"),
        region, ns.Auras.FramePoint(frame, key), x + dx, y + dy)
end

-- Yours placed freely hang from the unit's block by their own points.
local function placeOwn(frame, key)
    local Config = ns.Config
    local scope = frame.key
    local region = frame.unitBox or frame
    local x, y = ns.Auras.AnchorOffset(frame, key, region, "Own")
    frame.auraContainers[key].ownContainer:SetPoint(Config.Get(scope, key .. "OwnPoint"),
        region, Config.Get(scope, key .. "OwnFramePoint"), x, y)
end

local function lineSize(frame, key, flow)
    return math.max(flow.lineSize, frame.auras[key].size)
end

local function setFlow(container, flow, size)
    container:SetFlowLayoutAxis(flow.axis)
    container:SetFlowLayoutAnchorPoint(flow.anchor)
    container:SetFlowLayoutGrowthDirection(flow.horizontal, flow.vertical)
    container:SetFlowLayoutMaximumLineSize(size)
end

local function setPart(container, part, p)
    container:SetAuraGroupFilterString(part, p.filter)
    container:SetAuraGroupMaxFrameCount(part, p.max)
    container:SetAuraGroupLayout(part, p.layout)
    container:SetAuraGroupCandidateFilters(part, p.candidateFilters)
    container:SetAuraGroupEnabled(part, p.enabled)
end

local function applyParts(entry, group)
    for _, part in ipairs(entry.parts) do
        setPart(entry.container, part, AuraContainers.Part(group, part, entry.apart))
    end
    if entry.ownContainer then
        setPart(entry.ownContainer, "own", AuraContainers.FreePart(group))
        if entry.targetDebuffs then
            setPart(entry.ownContainer, "shared", AuraContainers.FreePart(group, "shared"))
        end
    end
end

-- The weapon enchants changed in number: the buffs make room, combat
-- included (the container is a plain frame).
function AuraContainers.Relead(frame)
    local entry = frame.auraContainers and frame.auraContainers.buffs
    if not entry then return end
    if entry.lead then setPart(entry.container, "lead", AuraContainers.LeadPart(frame)) end
    local flow = AuraContainers.Flow(frame.auras.buffs)
    entry.container:SetFlowLayoutMaximumLineSize(lineSize(frame, "buffs", flow))
    entry.container:ClearAllPoints()
    place(frame, "buffs")
end

-- A container onto unit: a new unit is read by SetUnit; the same token
-- read again unless the container's own UNIT_AURA brought it.
local function refreshOne(container, unit, event)
    if container:GetUnit() ~= unit then
        container:SetUnit(unit)
    elseif event ~= "UNIT_AURA" then
        container:UpdateAllAuras()
    end
end

-- Settings (read by Auras.Style into frame.auras) onto the containers.
local function apply(frame)
    local live = not testing(frame)
    stale[frame] = nil
    local refusedNow = false
    for _, key in ipairs(groupKeys(frame)) do
        local group, entry = frame.auras[key], frame.auraContainers[key]
        group.far = frame.auraFar
        local own, was = ownContainer(frame, entry, group), entry.apart
        refusedNow = refusedNow or (entry.ownFailed and group.ownFree)
        entry.apart = own ~= nil and group.ownFree or false
        local container, flow = entry.container, AuraContainers.Flow(group)
        setFlow(container, flow, lineSize(frame, key, flow))
        applyParts(entry, group)
        if entry.lead then setPart(container, "lead", AuraContainers.LeadPart(frame)) end
        if entry.priority then
            for _, part in ipairs(AuraContainers.PRIORITY.parts) do
                setPart(container, part, AuraContainers.PriorityPart(group, part))
            end
        end
        if own then
            local ownFlow = AuraContainers.Flow(group.free)
            setFlow(own, ownFlow, ownFlow.lineSize)
            own:SetFrameLevel(frame:GetFrameLevel() + ns.Auras.LEVELS)
            own:SetShown(live and group.enabled and entry.apart)
            -- Not refreshed while hidden: the frame's unit again now.
            if entry.apart and not was then refreshOne(own, frame.unit or "none", "APPLY") end
        end
        if restyle(entry, group) then stale[frame] = true end
        container:SetFrameLevel(frame:GetFrameLevel() + ns.Auras.LEVELS)
        container:SetShown(live and group.enabled)
    end
    -- Anchors last, all cleared first: a group may hang from the other.
    for _, key in ipairs(groupKeys(frame)) do
        local entry = frame.auraContainers[key]
        entry.container:ClearAllPoints()
        if entry.ownContainer then entry.ownContainer:ClearAllPoints() end
    end
    for _, key in ipairs(groupKeys(frame)) do
        place(frame, key)
        if frame.auraContainers[key].ownContainer then placeOwn(frame, key) end
    end
    if ns.WeaponEnchants then ns.WeaponEnchants.Layout(frame) end
    -- Refused just now: read again, yours with the rest (applies again).
    if refusedNow then ns.Auras.Style(frame) end
end

-- Makes both containers of a frame. On a refusal nothing made is kept
-- and the frame reads its auras itself from then on.
local function build(frame)
    local made = {}
    local ok, err = pcall(function()
        for _, key in ipairs(groupKeys(frame)) do create(frame, key, made) end
    end)
    if not ok then
        for _, entry in pairs(made) do entry.container:Hide() end
        frame.auraContainerFailed = true
        geterrorhandler()(err)
        return false
    end
    frame.auraContainers = made
    -- Raid cells have no groups: nothing for the 1 s far check to do.
    if #groupKeys(frame) > 0 then all[frame] = true end
    apply(frame)
    return true
end

local flush

local function flushOne(frame)
    if not waiting[frame] then return end
    waiting[frame] = nil
    if frame.auraContainers then
        apply(frame)
    elseif not frame.auraContainerFailed then
        build(frame)
    end
end

-- Spread over frames: a whole party restyled in one go ran too long.
function flush()
    local frames = {}
    for frame in pairs(waiting) do frames[#frames + 1] = frame end
    ns.Spread(frames, flushOne, function() ns.AfterCombat("auraContainers", flush) end)
end

local function later(frame)
    waiting[frame] = true
    ns.AfterCombat("auraContainers", flush)
end

-- Whether frame's live auras come from containers: made now, or waiting
-- for the end of combat. False: the addon reads them itself (no client
-- support, or the client refused this frame's containers).
function AuraContainers.Ensure(frame)
    if frame.auraContainers then return true end
    if frame.pretend or frame.auraContainerFailed or not AuraContainers.Supported() then return false end
    if InCombatLockdown() then
        later(frame)
        return true
    end
    return build(frame)
end

-- Settings changed (Auras.Style): applied now, or after combat (also
-- while combat's queued work runs: then spread with the rest).
function AuraContainers.Style(frame)
    if not frame.auraContainers then return end
    if InCombatLockdown() or ns.DrainingCombatWork() then
        later(frame)
        return
    end
    apply(frame)
end

-- Buttons the client refused to restyle (auras were secret): again now.
ns.OnAurasFree(function()
    local frames = {}
    for frame in pairs(stale) do frames[#frames + 1] = frame end
    ns.Spread(frames, function(frame)
        if stale[frame] and not waiting[frame] then apply(frame) end
    end)
end)

-- Live updates ----------------------------------------------------------------------
-- The containers take UNIT_AURA for their unit themselves. What they cannot
-- know: the frame's unit changed (party slots, test mode), or the same
-- token now means someone else (a new target or focus) or has no aura
-- events at all (target of target, on the frame's timer). A hidden own
-- container (yours with the rest) is left alone until apply uses it.
function AuraContainers.Refresh(frame, event)
    if not frame.auraContainers then return end
    local unit = frame.unit or "none"
    for _, key in ipairs(groupKeys(frame)) do
        local entry = frame.auraContainers[key]
        refreshOne(entry.container, unit, event)
        if entry.apart then refreshOne(entry.ownContainer, unit, event) end
    end
end

-- Out of sight (another zone, beyond about 100 yards) a group member's auras come without
-- their caster: yours and the rest are not told apart then, else every aura shows twice
-- (CurseForge). Checked each second; the containers take it in combat too (plain frames).
function AuraContainers.CheckFar(frame)
    if not frame.auraContainers or testing(frame) then return end
    local unit = frame.unit or "none"
    local exists, seen = ns.Secrets.Bool(UnitExists, unit), ns.Secrets.Bool(UnitIsVisible, unit)
    if exists == nil or (exists and seen == nil) then return end   -- secret: as it was
    local far = exists and not seen
    if far == (frame.auraFar or false) then return end
    frame.auraFar = far
    for _, key in ipairs(groupKeys(frame)) do
        local group, entry = frame.auras[key], frame.auraContainers[key]
        group.far = far
        applyParts(entry, group)
    end
end

local farTimer, farElapsed = CreateFrame("Frame"), 0
farTimer:SetScript("OnUpdate", function(_, seconds)
    farElapsed = farElapsed + seconds
    if farElapsed < 1 then return end
    farElapsed = 0
    for frame in pairs(all) do AuraContainers.CheckFar(frame) end
end)

-- Party slots reshuffled: party2 (and partypet2) may now be someone else
-- under the same token, which the container does not notice by itself.
ns.On("GROUP_ROSTER_UPDATE", function()
    for frame in pairs(all) do
        if frame.key == ns.Party.KEY or frame.key == ns.Party.PET_KEY then
            AuraContainers.Refresh(frame, "GROUP_ROSTER_UPDATE")
        end
    end
end)

-- Test mode shows our samples instead (a container shows only real auras).
function AuraContainers.Hide(frame)
    if not frame.auraContainers then return end
    for _, key in ipairs(groupKeys(frame)) do
        local entry = frame.auraContainers[key]
        entry.container:Hide()
        if entry.ownContainer then entry.ownContainer:Hide() end
    end
end

ns.Listen("TEST_MODE", function(on)
    if on then return end
    for frame in pairs(all) do
        for _, key in ipairs(groupKeys(frame)) do
            local entry, enabled = frame.auraContainers[key], frame.auras[key].enabled
            entry.container:SetShown(enabled)
            if entry.ownContainer then entry.ownContainer:SetShown(enabled and entry.apart) end
        end
    end
end)
