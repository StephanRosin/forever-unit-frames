local _, ns = ...

-- Low mana on raid cells and party frames (lowManaWarn): the power strip turns red while a
-- mana user's mana is below lowManaBelow percent, pulsing (lowManaPulse).
-- Other members' power is secret, so the share is never read: a step curve
-- (1 below the line, 0 at or above it) goes to UnitPowerPercent, and the
-- client's result goes straight into the red layer's opacity, as the
-- player frame's fade does with health (Elements/CombatFade.lua). Nothing
-- here compares it.
-- Raid cells track mana users by class, even in animal forms. In a
-- party the warning follows the visible resource in either layout.
-- The layer lies over the strip, so a cell without one shows nothing.
-- Plain frames: they change in combat.
local LowMana = { name = "RaidLowMana", unitEvents = { "UNIT_POWER_UPDATE", "UNIT_MAXPOWER", "UNIT_DISPLAYPOWER" } }
ns.RaidLowMana = LowMana

local Cell, Secrets, Config = ns.RaidCell, ns.Secrets, ns.Config

local function opt(frame, key) return Config.Get(frame.key, key) end

LowMana.MANA = Enum and Enum.PowerType and Enum.PowerType.Mana or 0
LowMana.COLOR = { 1, 0.1, 0.1 }
-- Over the strip's fill and its background, under the texts (+10).
LowMana.LEVELS = 5

-- One curve per threshold, shared by every cell.
local curve, curveBelow
local function lowCurve(below)
    if curve and curveBelow == below then return curve end
    curve = C_CurveUtil.CreateCurve()
    curve:SetType(Enum.LuaCurveType.Step)
    curve:AddPoint(0, 1)
    curve:AddPoint(below / 100, 0)
    curveBelow = below
    return curve
end

function LowMana.Build(frame)
    -- Raid cells (not pets) and the party.
    if not (frame.key == Cell.KEY or frame.key == ns.Party.KEY) or not frame.power then return end
    local holder = CreateFrame("Frame", nil, frame.power)
    holder:SetAllPoints(frame.power)
    local layer = holder:CreateTexture(nil, "OVERLAY")
    layer:SetAllPoints(holder)
    layer:SetColorTexture(LowMana.COLOR[1], LowMana.COLOR[2], LowMana.COLOR[3], 1)
    holder:Hide()
    frame.raidLowMana = { holder = holder, layer = layer }
end

local function manaUser(frame)
    if frame.key == ns.Party.KEY or Cell.Size() == ns.Raid.PARTY_SIZE then
        local powerType = frame.sample and frame.sample.powerType
        if powerType == nil then powerType = Secrets.Call(UnitPowerType, frame.unit) end
        if powerType ~= LowMana.MANA then return false end
    end
    local class = frame.sample and frame.sample.class
    if not class and frame.unit then
        local ok, _, token = pcall(UnitClass, frame.unit)
        class = ok and Secrets.Plain(token, "string") or nil
    end
    return class ~= nil and Cell.MANA_CLASSES[class] == true
end

-- Whether the layer may show at all: on, a strip to lie on, a mana user.
local function applies(frame)
    return opt(frame, "lowManaWarn") == true and frame.power:IsShown() and manaUser(frame)
end

-- The opacity from the client, or nil when it refuses (then nothing shows).
local function clientAlpha(frame)
    local ok, value = pcall(UnitPowerPercent, frame.unit, LowMana.MANA, false, lowCurve(opt(frame, "lowManaBelow")))
    if not ok or type(value) == "nil" then return nil end
    return value
end

-- alpha may be secret: its presence is asked with type(), it goes to
-- SetAlpha as it is.
local function show(frame, lm, alpha)
    local shown = type(alpha) ~= "nil"
    lm.holder:SetShown(shown)
    if shown then lm.holder:SetAlpha(alpha) end
    ns.Pulse.Set({ lm.layer }, shown and opt(frame, "lowManaPulse") == true)
end

function LowMana.Update(frame)
    local lm = frame.raidLowMana
    if not lm then return end
    if lm.preview then
        show(frame, lm, (applies(frame) and frame.sample and frame.sample.lowMana) and 1 or nil)
        return
    end
    if not (frame.unit and applies(frame)) then return show(frame, lm, nil) end
    show(frame, lm, clientAlpha(frame))
end

function LowMana.Style(frame)
    local lm = frame.raidLowMana
    if not lm then return end
    lm.holder:SetFrameLevel(frame:GetFrameLevel() + LowMana.LEVELS)
    LowMana.Update(frame)
end

function LowMana.Preview(frame, on)
    local lm = frame.raidLowMana
    if not lm then return end
    lm.preview = on or nil
    LowMana.Update(frame)
end

ns.RegisterElement(LowMana)
