local _, ns = ...

-- A slow pulse (alpha in and out) on the dispel highlights: the unit
-- frames' ring (Elements/Dispel.lua) and the raid cells' tint and border
-- (Raid/CellAuras.lua). Only the alpha of our own textures moves, so it
-- runs in combat too.
local Pulse = {}
ns.Pulse = Pulse

Pulse.LOW, Pulse.DURATION = 0.25, 0.6

local function group(region)
    local g = region:CreateAnimationGroup()
    g:SetLooping("BOUNCE")
    local fade = g:CreateAnimation("Alpha")
    fade:SetFromAlpha(1)
    fade:SetToAlpha(Pulse.LOW)
    fade:SetDuration(Pulse.DURATION)
    fade:SetSmoothing("IN_OUT")
    region.fufPulse = g
    return g
end

local function setRegion(region, on)
    local g = region.fufPulse
    if on then
        g = g or group(region)
        if not g:IsPlaying() then g:Play() end
    elseif g then
        g:Stop()
    end
end

-- A battleground can lock an aura texture or its animation even out of
-- combat. Keep the static highlight and let the caller retry on unlock.
-- A refusal must never interrupt the rest of a cell's aura setup.
function Pulse.Set(regions, on)
    local complete = true
    for _, region in ipairs(regions) do
        if not pcall(setRegion, region, on) then complete = false end
    end
    return complete
end
