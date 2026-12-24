local _, ns = ...

-- Builds single-unit frames (player, target, ...) and routes events to
-- their elements. Frames are secure buttons; everything that touches their
-- size, anchors or visibility runs out of combat.
local Single = {}
ns.Single = Single
ns.Frames = {}

local Config, Layout, Pixel = ns.Config, ns.Layout, ns.Pixel

-- The portrait strip's height (portraitMode TOP), on the pixel grid; 0
-- without one. It is added to the frame's configured height.
function Single.PortraitStrip(scope)
    if Config.Get(scope, "portraitMode") ~= "TOP" then return 0 end
    return Pixel.Snap(Config.Get(scope, "portraitHeight"))
end

-- The footer row's height on the pixel grid, 0 without one; also added to
-- the configured height.
function Single.Footer(scope)
    return Pixel.Snap(Config.Get(scope, "footerHeight"))
end

-- The four gaps between the frame's parts (Core/Settings.lua: spacing*).
local GAP_KEYS = { title = "spacingTitle", power = "spacingPower", portrait = "spacingPortrait",
    docked = "spacingDocked" }

-- Whether the frame's parts stand apart: any gap above 0.
function Single.Apart(scope)
    for _, key in pairs(GAP_KEYS) do
        if Config.Get(scope, key) > 0 then return true end
    end
    return false
end

-- The room between two parts, which ("title", "power", "portrait",
-- "docked"): the gap the player sees between two borders, plus both
-- borders' reach (Boxes.Extent); 0 while the parts form one block.
function Single.Gap(scope, which)
    if not Single.Apart(scope) then return 0 end
    return Pixel.Snap(Config.Get(scope, GAP_KEYS[which])) + 2 * ns.Boxes.Extent(scope)
end

-- All the gaps inside the frame, as the settings lay them out: below the
-- title row and above the footer (title), below a portrait strip
-- (portrait), above the power bar (power). Added to the configured
-- height like strip and footer, so the parts keep the heights they have
-- without gaps. A unit's power bar hidden for want of power (Elements/
-- Power.lua) leaves its gap to health.
function Single.Gaps(scope)
    if not Single.Apart(scope) then return 0 end
    local title = Config.Get(scope, "titlePercent") > 0 and Single.Gap(scope, "title") or 0
    local strip = Single.PortraitStrip(scope) > 0 and Single.Gap(scope, "portrait") or 0
    local power = (Config.Get(scope, "powerEnabled") and Config.Get(scope, "powerPercent") > 0)
        and Single.Gap(scope, "power") or 0
    local footer = Single.Footer(scope) > 0 and Single.Gap(scope, "title") or 0
    return title + strip + power + footer
end

-- Width and height of a unit frame of scope, on the pixel grid.
function Single.Size(scope)
    return Pixel.Snap(Config.Get(scope, "width")),
        Pixel.Snap(Config.Get(scope, "height")) + Single.PortraitStrip(scope) + Single.Footer(scope) + Single.Gaps(scope)
end

-- The size a frame's contents are laid out for: its configured size, or
-- in combat the size it actually has. A button the group header makes in
-- combat keeps its XML size until the relayout after combat (Units/
-- Party.lua), and its bars and texts must fit that size until then.
function Single.LayoutSize(frame)
    local w, h = Single.Size(frame.key)
    if not InCombatLockdown() then return w, h end
    local actualW, actualH = frame:GetWidth(), frame:GetHeight()
    if actualW > 0 and actualH > 0 then return actualW, actualH end
    return w, h
end

-- A frame of a column (def.count, the boss frames): the room from one
-- frame's bottom edge to the next one's top, a docked castbar between
-- included (as Units/Party.lua stacks its members).
function Single.ColumnGap(scope)
    return Pixel.Snap(Config.Get(scope, "bossSpacing")) + ns.Castbar.DockedDepth(scope)
end

-- The whole column's size: count frames and the gaps between them.
function Single.ColumnSize(scope, count)
    local w, h = Single.Size(scope)
    return w, count * h + (count - 1) * Single.ColumnGap(scope)
end

local function place(frame)
    local scope = frame.key
    local w, h = Single.Size(scope)
    frame:SetScale(Config.FrameScale())
    frame:SetSize(w, h)
    frame:ClearAllPoints()
    if frame.index and frame.index > 1 then
        frame:SetPoint("TOP", frame.previous, "BOTTOM", 0, -Single.ColumnGap(scope))
    elseif frame.index then
        -- The column's top edge: the mover's (Movers.FrameSpec), or with
        -- the column's centre at x / y.
        if frame.mover then
            frame:SetPoint("TOP", frame.mover, "TOP", 0, 0)
        else
            local _, columnH = Single.ColumnSize(scope, frame.count)
            frame:SetPoint("TOP", UIParent, "CENTER", Pixel.UnitCentre(Config.Get(scope, "x"), w),
                Pixel.UnitCentre(Config.Get(scope, "y"), columnH) + columnH / 2)
        end
    elseif frame.mover then
        frame:SetPoint("CENTER", frame.mover, "CENTER", 0, 0)
    else
        frame:SetPoint("CENTER", UIParent, "CENTER",
            Pixel.UnitCentre(Config.Get(scope, "x"), w), Pixel.UnitCentre(Config.Get(scope, "y"), h))
    end
end

-- A bar's share of its row (healthBarWidth, powerBarWidth), placed by
-- barAlign: its width and the room left of it and right of it, on the
-- pixel grid.
local FULL_ROW = 100
local function barSpan(scope, key, rowWidth)
    local share = Config.Get(scope, key)
    -- The whole row as before: a row in combat may be off the grid.
    if share >= FULL_ROW then return rowWidth, 0, 0 end
    local width = Pixel.Snap(rowWidth * share / FULL_ROW)
    local free = rowWidth - width
    local align = Config.Get(scope, "barAlign")
    local before = align == "RIGHT" and free or align == "CENTER" and Pixel.Snap(free / 2) or 0
    return width, before, free - before
end
Single.BarSpan = barSpan

-- The split is worked out in whole units, then put on the pixel grid:
-- title row and power bar are snapped, health takes the rest of the
-- (snapped) frame height, so the rows always fill the frame exactly.
local function layoutBars(frame)
    local scope = frame.key
    local frameWidth, height = Single.LayoutSize(frame)
    local _, configured = Single.Size(scope)
    -- The rows are shares of the configured height, or of the actual one
    -- while that differs (see Single.LayoutSize); a portrait strip and the
    -- footer row are not theirs.
    local strip, footer = Single.PortraitStrip(scope), Single.Footer(scope)
    local rowsHeight = height == configured and Config.Get(scope, "height") or height - strip - footer - Single.Gaps(scope)
    -- Hidden for a unit without power (Elements/Power.lua): health takes the row.
    local powerOn = Config.Get(scope, "powerEnabled") and not frame.powerEmpty
    local th, _, ph = Layout.Rows(rowsHeight, Config.Get(scope, "titlePercent"),
        Config.Get(scope, "healthPercent"), Config.Get(scope, "powerPercent"), powerOn)
    local powerShown = powerOn and ph > 0
    local pixel = Pixel.Snap(1, nil, 1)
    local titleH = th > 0 and Pixel.Snap(th, nil, 1) or 0
    local powerH = powerShown and Pixel.Snap(ph, nil, 1) or 0
    -- Apart: a gap below the title row and the strip, above the power bar
    -- and the footer (Single.Gaps); a gap not used goes to health.
    local titleGap = titleH > 0 and Single.Gap(scope, "title") or 0
    local stripGap = strip > 0 and Single.Gap(scope, "portrait") or 0
    local powerGap = powerShown and Single.Gap(scope, "power") or 0
    local footerGap = footer > 0 and Single.Gap(scope, "title") or 0
    height = height - strip - footer - stripGap - footerGap
    frame.layoutHeight, frame.portraitStrip, frame.footerHeight = height, strip, footer
    frame.stripTop = titleH + titleGap
    local healthH = math.max(height - titleH - powerH - titleGap - powerGap, pixel)
    frame.healthHeight, frame.powerHeight = healthH, powerH
    local left, right = Layout.PortraitInsets(Config.Get(scope, "portraitMode"), height)
    local sideGap = Single.Gap(scope, "portrait")
    if left > 0 then left = left + sideGap end
    if right > 0 then right = right + sideGap end
    local title = frame.title
    title:ClearAllPoints()
    title:SetPoint("TOPLEFT", frame, "TOPLEFT", left, 0)
    title:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -right, 0)
    title:SetHeight(math.max(titleH, pixel))
    title:SetShown(titleH > 0)
    frame.titleHeight = titleH
    frame.titleLeft, frame.titleRight = left, right
    frame.footer:ClearAllPoints()
    frame.footer:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
    frame.footer:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
    frame.footer:SetHeight(math.max(footer, pixel))
    frame.footer:SetShown(footer > 0)
    frame.footerWidth = frameWidth
    local width = frameWidth - left - right
    frame.titleWidth = width
    local bottom = footer + footerGap
    if frame.castbar and ns.Castbar.Placement(scope) == "INSIDE" then
        local taken
        healthH, powerH, taken = ns.Castbar.LayoutInside(frame, healthH, powerH, bottom, pixel, Pixel.Snap(rowsHeight) - titleH)
        frame.healthHeight, frame.powerHeight = healthH, powerH
        bottom = bottom + taken
    end
    -- The overheal lane (Elements/HealPrediction.lua) takes the end of
    -- the health bar; the title row keeps the full width, the power bar
    -- its own unless it is set to match the health bar.
    local healthW, healthBefore, healthAfter = barSpan(scope, "healthBarWidth", width)
    -- The lane lies at the fill's finish: right, left (reversed), above
    -- (vertical) or below (vertical, reversed), out of the bar's length.
    local fill = Layout.FillOf(scope)
    local lane = 0
    if Config.Get(scope, "healPrediction") and Config.Get(scope, "healOverflow") then
        lane = Pixel.Snap(Layout.OverhealLane(fill.vertical and healthH or healthW))
        if fill.vertical then lane = math.min(lane, math.max(healthH - pixel, 0)) end
    end
    local across = fill.vertical and 0 or lane
    local along = fill.vertical and lane or 0
    frame.healthWidth, frame.overhealLane = healthW - across, lane
    frame.healthHeight = healthH - along
    frame.healthLength = fill.vertical and frame.healthHeight or frame.healthWidth
    local laneLeft = fill.finish == "LEFT" and lane or 0
    local laneRight = fill.finish == "RIGHT" and lane or 0
    local laneTop = fill.finish == "TOP" and lane or 0
    frame.health:ClearAllPoints()
    local healthTop = titleH + titleGap + strip + stripGap + laneTop
    frame.health:SetPoint("TOPLEFT", frame, "TOPLEFT", left + healthBefore + laneLeft, -healthTop)
    frame.health:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -(right + healthAfter + laneRight), -healthTop)
    frame.health:SetHeight(frame.healthHeight)
    if frame.power then
        local powerW, powerBefore, powerAfter = barSpan(scope, "powerBarWidth", width)
        frame.power:ClearAllPoints()
        -- Ends with the health bar: only where the lane takes its width.
        local powerLane = Config.Get(scope, "powerMatchesHealth") and across or 0
        local reverse = fill.finish == "LEFT"
        local powerLeft, powerRight = reverse and powerLane or 0, reverse and 0 or powerLane
        local mana = ns.DruidMana.SplitWidth(frame, powerW - powerLane)
        frame.manaWidth = mana
        frame.power:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", left + powerBefore + powerLeft, bottom)
        frame.power:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -(right + powerAfter + powerRight + mana), bottom)
        frame.powerWidth = powerW - powerLane - mana
        frame.powerLength = Layout.PowerFillOf(scope).vertical and (powerShown and powerH or pixel) or frame.powerWidth
        frame.power:SetHeight(powerShown and powerH or pixel)
        frame.power:SetShown(powerShown)
    end
end

-- The rows again without restyling, e.g. when the power bar comes or goes;
-- plain frames only, so fine in combat. The parts' own rings follow.
function Single.LayoutBars(frame)
    local health, power, width = frame.healthLength, frame.powerLength, frame.powerWidth
    layoutBars(frame)
    -- Vertical bars: the power row coming or going changes the health
    -- bar's length, which heals, shield and spell cost take as theirs.
    if frame.healthLength ~= health then
        ns.HealPrediction.Style(frame)
        ns.Absorb.Style(frame)
    end
    if width ~= frame.powerWidth then
        ns.Texts.PowerWidthChanged(frame)
        if frame.fsr then ns.FiveSecondRule.PlaceSpark(frame) end
    end
    if frame.powerLength ~= power and ns.PowerCost then ns.PowerCost.Style(frame) end
    ns.Boxes.Style(frame)
end

-- What shows and hides an enabled frame: the unit watch (shown while its
-- unit exists), or for the player hidden in a group the game's visibility
-- driver (the player always exists). Out of combat only.
local GROUP_DRIVER = "[group] hide; show"

-- Forever can stop matching both party and raid on pull (GitHub #11).
-- Keep the last known membership while grouped in combat. Clearing focus
-- or switching to an enemy overrides visibility without losing that hint.
-- Two friendly units cannot be distinguished while both checks fail.
local FOCUS_DRIVER = "[@focus,combat,group,noexists] cleared; [@focus,noexists] none; "
    .. "[@focus,combat,group,harm] enemy; [@focus,party] member; [@focus,raid] member; "
    .. "[combat,group] unknown; other"

local FOCUS_CHANGED = [[
    if not newstate then return end
    local focus = self:GetFrameRef("focus")
    if newstate == "member" or newstate == "other" or newstate == "none" then
        self:SetAttribute("member", newstate == "member")
    end
    if newstate == "none" or newstate == "cleared" or newstate == "member"
        or (newstate == "unknown" and self:GetAttribute("member")) then
        focus:Hide()
    else
        focus:Show()
    end
]]

local function watchFocus(frame)
    if not frame.focusDriver then
        local driver = CreateFrame("Frame", nil, UIParent, "SecureHandlerStateTemplate")
        driver:SetFrameRef("focus", frame)
        driver:SetAttribute("_onstate-fuffocus", FOCUS_CHANGED)
        frame.focusDriver = driver
    end
    RegisterStateDriver(frame.focusDriver, "fuffocus", FOCUS_DRIVER)
end

local function unwatchFocus(frame)
    local driver = frame.focusDriver
    if not driver then return end
    UnregisterStateDriver(driver, "fuffocus")
    -- State handlers fire only on changes. Reapply even the same value
    -- when a preview or the ordinary unit watch hands the frame back.
    driver:SetAttribute("state-fuffocus", nil)
end

function Single.Watch(frame)
    if frame.key == "player" and Config.Get("player", "playerHideInGroup") then
        UnregisterUnitWatch(frame)
        RegisterStateDriver(frame, "visibility", GROUP_DRIVER)
    elseif frame.key == "focus" and Config.Get("focus", "focusHideInGroup") then
        UnregisterUnitWatch(frame)
        watchFocus(frame)
    else
        unwatchFocus(frame)
        UnregisterStateDriver(frame, "visibility")
        RegisterUnitWatch(frame)
    end
end

function Single.Unwatch(frame)
    unwatchFocus(frame)
    UnregisterUnitWatch(frame)
    UnregisterStateDriver(frame, "visibility")
end

local function applyEnabled(frame)
    if ns.FrameEnabled(frame.key) then
        Single.Watch(frame)
    else
        Single.Unwatch(frame)
        frame:Hide()
    end
end

-- Test mode: every element with sample data shows (or drops) it.
function Single.Preview(frame, on)
    local skip = frame.skipElements
    for _, el in ipairs(ns.Elements) do
        if el.Preview and not (skip and skip[el.name]) then el.Preview(frame, on) end
    end
end

function Single.UpdateAll(frame, event)
    if not frame.unit or not UnitExists(frame.unit) then return end
    local skip = frame.skipElements
    for _, el in ipairs(ns.Elements) do
        if not (skip and skip[el.name]) then el.Update(frame, event) end
    end
end

-- Everything inside a unit button that is not itself protected: bars and
-- element regions (the border is Elements/Shape.lua). Party buttons use
-- this in combat too.
function Single.StyleContent(frame)
    layoutBars(frame)
    -- frame.skipElements: never built on this frame (a raid cell's castbar).
    local skip = frame.skipElements
    for _, el in ipairs(ns.Elements) do
        if not (skip and skip[el.name]) then el.Style(frame) end
    end
end

function Single.StyleAll(frame)
    if frame.mover then ns.Movers.Sync(frame) end
    place(frame)
    Single.StyleContent(frame)
    applyEnabled(frame)
    Single.UpdateAll(frame)
end

-- index (optional): the frame's place in a column of def.count, whose
-- unit is def.unit .. index; ns.Frames holds it under def.key .. index.
function Single.Create(def, index)
    local name = def.key .. (index or "")
    local unit = index and def.unit .. index or def.unit
    local frame = CreateFrame("Button", "ForeverUnitFrames_" .. name, UIParent, "SecureUnitButtonTemplate")
    ns.Units.EnableTooltip(frame)
    ns.Units.EnableClickCast(frame)
    frame.key, frame.unit = def.key, unit
    if index then
        frame.index, frame.count, frame.previous = index, def.count, ns.Frames[def.key .. (index - 1)]
    end
    frame:SetAttribute("unit", unit)
    frame:SetAttribute("*type1", "target")
    frame:SetAttribute("*type2", "togglemenu")
    -- The ping key over the frame pings its unit, as PingableUnitFrameTemplate
    -- does for the XML buttons (Blizzard_SharedXML/PingAttributes.xml).
    ns.Units.EnablePing(frame)
    frame:SetAttribute("ping-receiver", true)
    frame:RegisterForClicks("AnyUp")
    for _, el in ipairs(ns.Elements) do el.Build(frame) end
    ns.UnitEvents.Bind(frame)
    ns.Frames[name] = frame
    Single.StyleAll(frame)
    return frame
end

-- Points a frame at another unit: the secure attribute for clicks, the
-- Lua field for updates, and its event registrations. Out of combat only
-- (the attribute is protected).
function Single.SetUnit(frame, unit)
    frame.unit = unit
    frame:SetAttribute("unit", unit)
    ns.UnitEvents.Bind(frame)
end

-- The event an Update gets when a timer, not the game, asked for it.
Single.POLL = "FUF_POLL"

-- Whole-frame refreshes: the unit changed (target, pet, ...).
local function listen(frame, def)
    local listener = CreateFrame("Frame")
    for _, event in ipairs(def.events) do
        local unit = def.eventUnit and def.eventUnit[event]
        if unit then listener:RegisterUnitEvent(event, unit) else listener:RegisterEvent(event) end
    end
    listener:SetScript("OnEvent", function(_, event) Single.UpdateAll(frame, event) end)
end

-- Plain driver frame: OnUpdate on the secure button itself is not needed.
function Single.Poll(frame, interval)
    local driver, elapsedTotal = CreateFrame("Frame"), 0
    driver:SetScript("OnUpdate", function(_, elapsed)
        elapsedTotal = elapsedTotal + elapsed
        if elapsedTotal < interval then return end
        elapsedTotal = 0
        if frame:IsShown() then Single.UpdateAll(frame, Single.POLL) end
    end)
    frame.pollDriver = driver
end

-- onBuilt (optional) runs right after the frames exist, inside the same
-- out-of-combat run that built them. Group entries (party) are built by
-- their own module.
function Single.CreateAll(onBuilt)
    ns.AfterCombat("createSingle", function()
        for _, def in ipairs(ns.Units.List) do
            local usable = def.available == nil or def.available()
            for index = 1, def.count or 1 do
                local i = def.count and index or nil
                if def.unit and usable and not ns.Frames[def.key .. (i or "")] then
                    local frame = Single.Create(def, i)
                    listen(frame, def)
                    if def.poll then Single.Poll(frame, def.poll) end
                end
            end
        end
        if onBuilt then onBuilt() end
    end)
end

local function restyle(scope)
    ns.AfterCombat("restyle:" .. (scope or "all"), function()
        -- A column's frames hang from the one above: top to bottom.
        for _, def in ipairs(ns.Units.List) do
            for index = 1, def.count or 1 do
                local frame = ns.Frames[def.key .. (def.count and index or "")]
                if frame and (scope == nil or scope == "general" or scope == def.key) then Single.StyleAll(frame) end
            end
        end
    end)
end
ns.Listen("CONFIG_CHANGED", restyle)
ns.Listen("PIXEL_GRID_CHANGED", function() restyle(nil) end)
