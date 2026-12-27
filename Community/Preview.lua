local _, ns = ...

-- One reusable set of regions per card. These are pictures, not unit
-- buttons: no secure attributes, real units or model widgets.
local colors = {
    { 0.94, 0.94, 0.94 }, { 0.25, 0.78, 0.92 }, { 0.67, 0.83, 0.45 },
    { 0.78, 0.61, 0.43 }, { 0.96, 0.55, 0.73 },
}
local portraits = { "PRIEST", "WARRIOR", "HUNTER", "PALADIN", "MAGE" }
local dark, title, power = { 0.13, 0.16, 0.20 }, { 0.20, 0.23, 0.28 }, { 0.19, 0.42, 0.83 }
local function region(canvas, index, x, y, w, h, color, texture)
    if h <= 0 or w <= 0 then return index end
    index = index + 1
    local r = canvas.parts[index] or canvas:CreateTexture(nil, "ARTWORK")
    canvas.parts[index] = r
    r:ClearAllPoints()
    r:SetPoint("TOPLEFT", canvas, "TOPLEFT", x, -y)
    r:SetSize(math.max(1, w), math.max(1, h))
    r:SetTexture(texture or ns.Style.TEXTURE)
    r:SetTexCoord(0, 1, 0, 1)
    r:SetVertexColor(unpack(color))
    r:Show()
    return index
end

local function draw(canvas, view, factor, left, top)
    local index = 0
    for i, f in ipairs(view.frames) do
        local x, y = left + (f.x - view.left) * factor, top + (view.top - f.y) * factor
        local w, h = f.w * factor, f.h * factor
        local c = colors[(i - 1) % #colors + 1]
        if f.key == "target" then c = colors[4] end
        local texture = ns.Media.StatusBar(f.texture)
        index = region(canvas, index, x, y, w, h, dark)
        local portrait = f.portrait
        if portrait and portrait ~= "OFF" then
            local strip = portrait == "TOP"
            local pw, ph = strip and w or math.min(w / 2, h), strip and f.strip * factor or h
            local px = x + (portrait == "RIGHT" and w - pw or 0)
            -- Use a square class emblem even on a wide portrait strip.
            local side = math.min(pw, ph)
            local token = portraits[(i - 1) % #portraits + 1]
            index = region(canvas, index, px + (pw - side) / 2, y, side, side,
                { 1, 1, 1 }, "Interface\\Icons\\ClassIcon_" .. token)
            local coords = CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[token]
            if coords then
                canvas.parts[index]:SetTexture("Interface\\Glues\\CharacterCreate\\UI-CharacterCreate-Classes")
                canvas.parts[index]:SetTexCoord(unpack(coords))
            end
            if strip then y = y + ph else
                w = w - pw
                if portrait == "LEFT" then x = x + pw end
            end
        end
        local th = (f.title or 0) * factor
        index = region(canvas, index, x, y, w, th, title)
        index = region(canvas, index, x, y + th, w * 0.82, f.health * factor, c, texture)
        index = region(canvas, index, x, y + th + f.health * factor, w * 0.68, f.power * factor, power, texture)
    end
    for i = index + 1, #canvas.parts do canvas.parts[i]:Hide() end
end

function ns.Community.Draw(canvas, view)
    canvas.parts = canvas.parts or {}
    local w, h = canvas:GetWidth(), canvas:GetHeight()
    local spanX, spanY = view.right - view.left, view.top - view.bottom
    local factor = math.min((w - 18) / spanX, (h - 18) / spanY)
    draw(canvas, view, factor, (w - spanX * factor) / 2, (h - spanY * factor) / 2)
end
