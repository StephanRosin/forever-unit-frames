local _, ns = ...

-- A visual warning only. Even the player's own health can be secret.
local HealthWarning = { name = "HealthWarning",
    unitEvents = { "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_CONNECTION" } }
ns.HealthWarning = HealthWarning

local Display, Config = ns.WarningDisplay, ns.Config

function HealthWarning.Build(frame)
    if frame.key == "player" then frame.healthWarning = Display.Build(frame, "Frame") end
end

function HealthWarning.AttachMover(frame)
    local block = frame.healthWarning
    if not block then return end
    ns.Movers.Attach(block.holder, Display.MoverSpec("healthWarn", "SECTION_healthWarn"))
    ns.AfterCombat("healthWarnStyle", function() HealthWarning.Style(frame) end)
end

local function allowed(frame, block)
    if block.preview then return true end
    if not block.outOfCombat and ns.Secrets.Bool(UnitAffectingCombat, "player") == false then return false end
    return ns.UnitStatus.Of(frame) == nil
end

function HealthWarning.Update(frame)
    local block = frame.healthWarning
    if not block or not block.enabled then return end
    local show = allowed(frame, block)
    if show then
        -- The step curve maps current health below the threshold to 1 and
        -- everything else to 0. Hand the result straight to the widget.
        local alpha = 1
        if not block.preview then alpha = UnitHealthPercent("player", false, block.curve) end
        if type(alpha) == "nil" then show = false else block.holder:SetAlpha(alpha) end
    end
    if show ~= block.active then
        block.active = show
        block.holder:SetShown(show)
        Display.Pulse(block, show and block.pulse)
    end
end

function HealthWarning.Style(frame)
    local block = frame.healthWarning
    if not block then return end
    block.enabled = ns.FrameEnabled("player") and Config.Get("player", "healthWarn")
    if not block.enabled then
        if block.active then
            block.holder:Hide()
            Display.Pulse(block, false)
        end
        block.active = false
        return
    end
    Display.Style(block, frame, "healthWarn", ns.L.HEALTH_WARN_TEXT)
    block.curve = Display.LowCurve(Config.Get("player", "healthWarnBelow"))
    block.outOfCombat = Config.Get("player", "healthWarnOutOfCombat")
    block.pulse = Config.Get("player", "healthWarnPulse")
    block.active = nil
    HealthWarning.Update(frame)
end

function HealthWarning.Preview(frame, on)
    if not frame.healthWarning then return end
    frame.healthWarning.preview = on
    HealthWarning.Update(frame)
end

local function updatePlayer()
    if ns.Frames.player then HealthWarning.Update(ns.Frames.player) end
end
for _, event in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_ENTERING_WORLD",
    "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST" }) do
    ns.On(event, updatePlayer)
end

ns.RegisterElement(HealthWarning)
