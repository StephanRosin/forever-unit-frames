local _, ns = ...

-- The first look, kept for what shows in the game (raid tools bar, buff
-- watch window): the options windows went gold (Options/Style.lua), these
-- keep their colours, 1 px edges and plain buttons.
local Style = {}
ns.ClassicStyle = Style

Style.COLORS = {
    bg = { 0.07, 0.07, 0.08, 0.96 }, panel = { 0.10, 0.10, 0.12, 1 },
    hover = { 1, 1, 1, 0.04 }, border = { 0, 0, 0, 1 },
    accent = { 0.31, 0.76, 0.97, 1 }, text = { 0.90, 0.90, 0.90, 1 },
    muted = { 0.55, 0.55, 0.58, 1 }, control = { 0.16, 0.16, 0.19, 1 },
    error = { 0.90, 0.30, 0.30, 1 },
}
Style.TEXTURE = "Interface\\Buttons\\WHITE8X8"

function Style.Fill(frame, colorKey, layer)
    local t = frame:CreateTexture(nil, layer or "BACKGROUND")
    t:SetAllPoints(frame)
    local c = Style.COLORS[colorKey]
    t:SetColorTexture(c[1], c[2], c[3], c[4])
    return t
end

function Style.Border(frame, colorKey)
    local c = Style.COLORS[colorKey or "border"]
    local edges = {}
    for i = 1, 4 do
        local t = frame:CreateTexture(nil, "BORDER")
        t:SetColorTexture(c[1], c[2], c[3], c[4])
        edges[i] = t
    end
    edges[1]:SetPoint("TOPLEFT"); edges[1]:SetPoint("TOPRIGHT"); edges[1]:SetHeight(1)
    edges[2]:SetPoint("BOTTOMLEFT"); edges[2]:SetPoint("BOTTOMRIGHT"); edges[2]:SetHeight(1)
    edges[3]:SetPoint("TOPLEFT"); edges[3]:SetPoint("BOTTOMLEFT"); edges[3]:SetWidth(1)
    edges[4]:SetPoint("TOPRIGHT"); edges[4]:SetPoint("BOTTOMRIGHT"); edges[4]:SetWidth(1)
    frame.edges = edges
    return edges
end

function Style.SetBorderColor(frame, colorKey)
    local c = Style.COLORS[colorKey]
    for _, t in ipairs(frame.edges or {}) do t:SetColorTexture(c[1], c[2], c[3], c[4]) end
end

function Style.Text(parent, size, colorKey, layer)
    local fs = parent:CreateFontString(nil, layer or "OVERLAY")
    -- In a family (Media.Family), or names in Cyrillic, Hangul or Hanzi
    -- become squares (smart buff window, CurseForge 23.11.2026).
    local font = ns.Media.Font("Friz Quadrata")
    local family = ns.Media.Family(font, size, "", true)
    if not (family and pcall(fs.SetFontObject, fs, family)) then fs:SetFont(font, size, "") end
    local c = Style.COLORS[colorKey or "text"]
    fs:SetTextColor(c[1], c[2], c[3], c[4])
    fs:SetShadowOffset(1, -1)
    return fs
end

-- Recolours a font string or edit box with one of the COLORS.
function Style.Paint(textRegion, colorKey)
    local c = Style.COLORS[colorKey]
    textRegion:SetTextColor(c[1], c[2], c[3], c[4])
end

-- The plain button: control fill, 1 px edges, accent under the mouse.
local function paintButton(button, hovered)
    if not button:IsEnabled() then
        Style.Paint(button.text, "muted"); Style.SetBorderColor(button, "border")
    elseif hovered then
        Style.Paint(button.text, "accent"); Style.SetBorderColor(button, "accent")
    else
        Style.Paint(button.text, "text"); Style.SetBorderColor(button, "border")
    end
end

function Style.Button(parent, opts)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(opts.width or 120, 24)
    Style.Fill(button, "control")
    Style.Border(button)
    button.text = Style.Text(button, 12, "text")
    button.text:SetPoint("CENTER")
    button.text:SetText(opts.text)
    button:SetScript("OnClick", function() opts.onClick() end)
    button:SetScript("OnEnter", function(self) paintButton(self, true) end)
    button:SetScript("OnLeave", function(self) paintButton(self, false) end)
    local nativeSetEnabled = button.SetEnabled
    function button:SetEnabled(on)
        nativeSetEnabled(self, on)
        paintButton(self, false)
    end
    return button
end
