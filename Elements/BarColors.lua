local _, ns = ...

-- Only the client sees the current share. Lua builds the curve from
-- plain settings, once per scope (one for the whole raid) and bar.
local BarColors = {}
ns.BarColors = BarColors
local cache, stamp = {}, nil

local function build(scope, bar, mode)
    local curve = C_CurveUtil.CreateColorCurve()
    local function add(share, suffix)
        local c = ns.Config.Get(scope, bar .. suffix)
        curve:AddPoint(share, CreateColor(c[1], c[2], c[3]))
    end
    if mode == "GRADIENT" then
        add(0, "GradientLow")
        add(0.5, "GradientMid")
        add(1, "GradientHigh")
    else
        curve:SetType(Enum.LuaCurveType.Step)
        add(0, "StepBase")
        -- Keep each colour with its percentage even when thresholds
        -- cross. At the same percentage the last entry wins.
        local points, order = {}, {}
        for i = 1, 3 do
            local pct = ns.Config.Get(scope, bar .. "Threshold" .. i)
            if not points[pct] then order[#order + 1] = pct end
            points[pct] = "Step" .. i
        end
        table.sort(order)
        for _, pct in ipairs(order) do add(pct / 100, points[pct]) end
    end
    return curve
end

local function paint(frame, bar, mode)
    if stamp ~= ns.configStamp then cache, stamp = {}, ns.configStamp end
    local scope = frame.key
    if not cache[scope] then cache[scope] = {} end
    local curves = cache[scope]
    if not curves[bar] then curves[bar] = build(scope, bar, mode) end
    local curve = curves[bar]
    local color
    if bar == "health" then
        local sample = ns.Health.Sample(frame)
        if sample then
            color = curve:Evaluate(sample.health)
        else
            color = UnitHealthPercent(frame.unit, true, curve)
        end
    else
        color = UnitPowerPercent(frame.unit, nil, false, curve)
    end
    if type(color) == "nil" then return false end
    local r, g, b = color:GetRGB()
    if type(r) == "nil" or type(g) == "nil" or type(b) == "nil" then return false end
    frame[bar]:SetStatusBarColor(r, g, b)
    return true
end

-- The result can itself be secret. Protect the entire hand-off through
-- the widget. On refusal the caller paints its normal colour this update.
function BarColors.Paint(frame, bar, mode)
    if mode ~= "GRADIENT" and mode ~= "THRESHOLDS" then return false end
    local ok, painted = pcall(paint, frame, bar, mode)
    return ok and painted
end
