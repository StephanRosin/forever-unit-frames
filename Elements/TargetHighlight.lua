local _, ns = ...

-- Target highlight: a bright band around the party member (or party pet)
-- you have targeted. The band is the threat glow's (Border.DrawGlow), a
-- step inside it and above it, in the frame and block ring holders.
-- The focus highlight (GitHub #3) is the same band for your focus, in its
-- own colour, level with the threat glow: the target's stays on top when
-- one member is both.
-- UnitIsUnit may answer with a secret: then the band's opacity takes the
-- answer as it is (SetAlphaFromBoolean), with no comparison here.
local TargetHighlight = { name = "TargetHighlight", unitEvents = {} }
ns.TargetHighlight = TargetHighlight

local Config, Secrets, Pixel, Border = ns.Config, ns.Secrets, ns.Pixel, ns.Border

-- Test mode: pretend party member 1 is your target, 2 your focus.
TargetHighlight.PARTY_SAMPLE = 1
TargetHighlight.SAMPLES = { target = 1, focus = 2 }

local function applies(frame)
    return frame.key == ns.Party.KEY or frame.key == ns.Party.PET_KEY
end

-- kind: "target" or "focus"; field: the frame's holders; level: above the
-- threat glow.
local KINDS = {
    { unit = "target", key = "targetHighlight", field = "targetHighlight", level = 1 },
    { unit = "focus", key = "focusHighlight", field = "focusHighlight", level = 0 },
}

local function setting(kind, suffix)
    return Config.Get(ns.Party.KEY, kind.key .. (suffix or ""))
end

function TargetHighlight.Build(frame)
    if not applies(frame) or not frame.frameRing then return end
    for _, kind in ipairs(KINDS) do
        local holders = {}
        for name, ring in pairs({ frame = frame.frameRing, block = frame.blockRing }) do
            local holder = CreateFrame("Frame", nil, ring)
            holder:SetAllPoints(ring)
            holder:Hide()
            holders[name] = holder
        end
        frame[kind.field] = holders
    end
end

function TargetHighlight.Style(frame)
    if not frame.targetHighlight then return end
    for _, kind in ipairs(KINDS) do
        local h = frame[kind.field]
        local size = Pixel.Snap(setting(kind, "Size"), nil, 1)
        local c = setting(kind, "Color")
        for _, holder in pairs({ h.frame, h.block }) do
            if frame.threat then holder:SetFrameLevel(frame.threat.frame:GetFrameLevel() + kind.level) end
            Border.DrawGlow(holder, frame.key, holder, frame.shapeRadius, size)
            Border.PaintGlow(holder, c[1], c[2], c[3], c[4])
        end
    end
    TargetHighlight.Update(frame)
end

local function show(h, shown, answer)
    for _, holder in pairs({ h.frame, h.block }) do
        holder:SetShown(shown)
        if shown then
            -- answer may be secret: its presence is asked with type(), not ==.
            if type(answer) == "nil" then
                holder:SetAlpha(1)
            else
                holder:SetAlphaFromBoolean(answer, 1, 0)
            end
        end
    end
end

local function update(frame, kind)
    local h = frame[kind.field]
    if h.sample ~= nil then
        show(h, h.sample and setting(kind) or false)
        return
    end
    if not setting(kind) or not frame.unit then
        show(h, false)
        return
    end
    local ok, answer = pcall(UnitIsUnit, frame.unit, kind.unit)
    if not ok then
        show(h, false)
    elseif Secrets.IsSecret(answer) then
        show(h, true, answer)
    else
        show(h, answer == true)
    end
end

function TargetHighlight.Update(frame)
    if not frame.targetHighlight then return end
    for _, kind in ipairs(KINDS) do update(frame, kind) end
end

function TargetHighlight.Preview(frame, on)
    if not frame.targetHighlight then return end
    for _, kind in ipairs(KINDS) do
        local h = frame[kind.field]
        if on then
            h.sample = frame.sampleIndex == TargetHighlight.SAMPLES[kind.unit]
        else
            h.sample = nil
        end
    end
    TargetHighlight.Update(frame)
end

-- A new target or focus: every party frame looks again.
local function updateAll()
    ns.Units.ForEachFrame(function(frame)
        if applies(frame) then TargetHighlight.Update(frame) end
    end)
end
ns.On("PLAYER_TARGET_CHANGED", updateAll)
ns.On("PLAYER_FOCUS_CHANGED", updateAll)
ns.On("GROUP_ROSTER_UPDATE", updateAll)

ns.RegisterElement(TargetHighlight)
