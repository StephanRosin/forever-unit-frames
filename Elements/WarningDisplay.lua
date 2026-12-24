local _, ns = ...

-- Mana and health share a visual layout. Only mana owns click actions,
-- fades, sound and chat. The parent carries the client's secret opacity,
-- so the pulse must animate the children instead.
local Display = {}
ns.WarningDisplay = Display
local Pixel, Config = ns.Pixel, ns.Config
local EDGE_DEPTH, EDGE_ALPHA = 64, 0.6

function Display.Build(frame, kind)
    local holder = CreateFrame(kind, nil, frame)
    holder:Hide()
    holder:EnableMouse(false)
    local block = { holder = holder }
    block.icon = holder:CreateTexture(nil, "ARTWORK")
    block.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    block.text = holder:CreateFontString(nil, "OVERLAY")
    -- The screen's edges hang on the block: they come, go, fade and take
    -- a secret share's opacity with it.
    local edge = CreateFrame("Frame", nil, holder)
    edge:SetAllPoints(UIParent)
    edge:EnableMouse(false)
    block.edge = edge
    block.edges = {}
    for i = 1, 4 do block.edges[i] = edge:CreateTexture(nil, "BACKGROUND") end
    -- Animating a gradient texture directly can replace its vertex colours.
    -- Pulse the containing frame and leave the four gradients untouched.
    block.content = { block.icon, block.text, edge }
    return block
end

function Display.Pulse(block, on)
    ns.Pulse.Set(block.content, on)
end

-- The client evaluates this curve without exposing the percentage to Lua.
function Display.LowCurve(below)
    local curve = C_CurveUtil.CreateCurve()
    curve:SetType(Enum.LuaCurveType.Step)
    curve:AddPoint(0, 1)
    curve:AddPoint(below / 100, 0)
    return curve
end

-- Four glows along the screen's edges, each opaque at the edge and clear
-- towards the middle.
local function layoutEdges(block, c, show)
    local depth = Pixel.Snap(EDGE_DEPTH)
    local solid, clear = CreateColor(c[1], c[2], c[3], EDGE_ALPHA), CreateColor(c[1], c[2], c[3], 0)
    local top, bottom, left, right = block.edges[1], block.edges[2], block.edges[3], block.edges[4]
    for _, t in ipairs(block.edges) do
        t:ClearAllPoints()
        t:SetTexture(ns.Media.StatusBar("Flat"))
    end
    top:SetPoint("TOPLEFT", block.edge, "TOPLEFT")
    top:SetPoint("TOPRIGHT", block.edge, "TOPRIGHT")
    top:SetHeight(depth)
    top:SetGradient("VERTICAL", clear, solid)
    bottom:SetPoint("BOTTOMLEFT", block.edge, "BOTTOMLEFT")
    bottom:SetPoint("BOTTOMRIGHT", block.edge, "BOTTOMRIGHT")
    bottom:SetHeight(depth)
    bottom:SetGradient("VERTICAL", solid, clear)
    left:SetPoint("TOPLEFT", block.edge, "TOPLEFT")
    left:SetPoint("BOTTOMLEFT", block.edge, "BOTTOMLEFT")
    left:SetWidth(depth)
    left:SetGradient("HORIZONTAL", solid, clear)
    right:SetPoint("TOPRIGHT", block.edge, "TOPRIGHT")
    right:SetPoint("BOTTOMRIGHT", block.edge, "BOTTOMRIGHT")
    right:SetWidth(depth)
    right:SetGradient("HORIZONTAL", clear, solid)
    block.edge:SetShown(show)
end

local function setting(prefix, suffix)
    return Config.Get("player", prefix .. suffix)
end

local function showsIcon(prefix) return setting(prefix, "Show") ~= "TEXT" end
local function showsText(prefix) return setting(prefix, "Show") ~= "ICON" end

-- The block's size: the icon and the text beside it, either or both.
function Display.Size(prefix)
    local icon = showsIcon(prefix) and Pixel.Snap(setting(prefix, "Size")) or 0
    local font = setting(prefix, "FontSize")
    local textW = showsText(prefix) and font * 7 or 0
    local gap = (icon > 0 and textW > 0) and 4 or 0
    return math.max(icon + gap + textW, 16), math.max(icon, showsText(prefix) and font + 4 or 0, 16)
end

local function clamp(prefix, axis, v)
    local w, h = Pixel.UnitSize(Display.Size(prefix))
    local half = axis == "x" and (UIParent:GetWidth() - w) / 2 or (UIParent:GetHeight() - h) / 2
    if half <= 0 then return 0 end
    return math.max(-half, math.min(half, v))
end

function Display.MoverSpec(prefix, labelKey)
    return {
        id = prefix .. ":player", scope = "player", xKey = prefix .. "X", yKey = prefix .. "Y", anchor = false,
        label = function() return ns.L[labelKey] end,
        size = function() return Display.Size(prefix) end,
        active = function() return ns.FrameEnabled("player") and Config.Get("player", prefix) end,
        clamp = function(axis, v) return clamp(prefix, axis, v) end,
    }
end

local function place(block, prefix)
    local holder = block.holder
    holder:ClearAllPoints()
    if holder.mover then
        ns.Movers.Sync(holder)
        holder:SetAllPoints(holder.mover)
    else
        local w, h = Display.Size(prefix)
        holder:SetSize(w, h)
        holder:SetPoint("CENTER", UIParent, "CENTER", Pixel.UnitCentre(setting(prefix, "X"), w),
            Pixel.UnitCentre(setting(prefix, "Y"), h))
    end
end

-- Icon on the left, the text after it; either alone in the middle.
function Display.Style(block, frame, prefix, text)
    place(block, prefix)
    local size = Pixel.Snap(setting(prefix, "Size"))
    block.icon:SetSize(size, size)
    local icon = setting(prefix, "Icon")
    block.icon:SetTexture(icon ~= 0 and icon or ns.Settings.Get(prefix .. "Icon").icon)
    block.icon:ClearAllPoints()
    block.text:ClearAllPoints()
    block.icon:SetShown(showsIcon(prefix))
    block.text:SetShown(showsText(prefix))
    if showsIcon(prefix) and showsText(prefix) then
        block.icon:SetPoint("LEFT", block.holder, "LEFT", 0, 0)
        block.text:SetPoint("LEFT", block.icon, "RIGHT", 4, 0)
    else
        block.icon:SetPoint("CENTER", block.holder, "CENTER", 0, 0)
        block.text:SetPoint("CENTER", block.holder, "CENTER", 0, 0)
    end
    ns.Texts.SetFont(block.text, ns.Media.Font(Config.Get("player", "fontFace")), setting(prefix, "FontSize"),
        Config.Get("player", "fontOutline"))
    local c = setting(prefix, "Color")
    block.text:SetTextColor(c[1], c[2], c[3], c[4])
    block.text:SetText(text)
    layoutEdges(block, c, setting(prefix, "Edge"))
    block.holder:SetFrameLevel(frame:GetFrameLevel() + ns.Auras.LEVELS)
end
