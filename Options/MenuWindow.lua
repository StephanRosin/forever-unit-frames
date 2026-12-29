local _, ns = ...

-- Controls shared by the two settings windows. Keep window preferences
-- out of the profiles players exchange with each other.
local Menu = {}
ns.MenuWindow = Menu

local Chrome, Style, L = ns.Chrome, ns.Style, ns.L
local GRIP, FOLDED_WIDTH = 160, 320
local FOLDED_HEIGHT = Chrome.TITLE_H + 2 * Chrome.FRAME_IN
local BUTTON, GAP, TRACK = 22, 4, 82
local MIN_ALPHA, MAX_ALPHA, ALPHA_STEP, DEFAULT_ALPHA = 10, 100, 5, 30

local function preferences(raid)
    local key = raid and "raidWindowOptions" or "windowOptions"
    ForeverUnitFramesDB = ForeverUnitFramesDB or {}
    local db = ForeverUnitFramesDB
    if type(db[key]) ~= "table" then db[key] = {} end
    return db[key]
end

function Menu.Size(raid)
    return Chrome.MenuSize(raid, preferences(raid).compact == true)
end

local function anchor(frame, x, y)
    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, y)
end

-- Leave a piece of the top rim to drag even when the search box and
-- buttons occupy the entire visible part of the title. Check saved
-- positions too, including a change of resolution within a size tier.
function Menu.KeepReachable(frame)
    local x, y = frame:GetLeft(), frame:GetTop()
    if not x or not y then return end
    local grip = math.min(UIParent:GetWidth(), frame.folded and frame:GetWidth() or GRIP)
    local left = math.max(grip - frame:GetWidth(), math.min(x, UIParent:GetWidth() - grip))
    local top = math.min(UIParent:GetHeight(), math.max(y, FOLDED_HEIGHT))
    if left ~= x or top ~= y then anchor(frame, left, top) end
end

-- A fresh installation should start fully on screen. Only an explicit
-- drag may put part of the window outside the visible area.
function Menu.RestorePosition(frame, key, default)
    local pos = ForeverUnitFramesDB[key]
    frame:ClearAllPoints()
    if type(pos) == "table" and type(pos.point) == "string"
        and type(pos.x) == "number" and type(pos.y) == "number" then
        frame:SetPoint(pos.point, UIParent, pos.relativePoint or pos.point, pos.x, pos.y)
    else
        local x = math.min(default.x, math.max(0, UIParent:GetWidth() - frame:GetWidth()))
        local y = math.max(default.y, math.min(0, math.floor((frame:GetHeight() - UIParent:GetHeight()) / 2)))
        frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", x, y)
    end
end

function Menu.SavePosition(frame, key)
    Menu.KeepReachable(frame)
    if frame.folded then
        frame.foldMoved = key
        return
    end
    local point, _, relativePoint, x, y = frame:GetPoint(1)
    if point then
        ForeverUnitFramesDB[key] = { point = point, relativePoint = relativePoint or point, x = x, y = y }
    end
end

local function stopFade(frame)
    local row = frame.fadingRow
    if not row then return end
    frame.fadingRow = nil
    frame:UnregisterEvent("GLOBAL_MOUSE_UP")
    frame:UnregisterEvent("PLAYER_REGEN_DISABLED")
    frame:SetAlpha(1)
    frame.titleBar:SetIgnoreParentAlpha(false)
    if row ~= frame.titleBar then
        row:SetIgnoreParentAlpha(false)
        row.dragBackground:Hide()
    end
end

local function startFade(frame, row)
    stopFade(frame)
    frame.fadingRow = row
    if row ~= frame.titleBar then
        if not row.dragBackground then row.dragBackground = Style.Fill(row, "panel") end
        row.dragBackground:Show()
        row:SetIgnoreParentAlpha(true)
    end
    frame.titleBar:SetIgnoreParentAlpha(true)
    frame:SetAlpha(frame.opacity:GetValue() / 100)
    -- The release can land outside the slider. Combat can also lock
    -- the control before its own mouse-up handler runs.
    frame:RegisterEvent("GLOBAL_MOUSE_UP")
    frame:RegisterEvent("PLAYER_REGEN_DISABLED")
end

function Menu.BindSlider(slider, row)
    local frame = row:GetParent()
    while frame and not frame.menuWidth do frame = frame:GetParent() end
    if not frame then return end
    slider:HookScript("OnMouseDown", function(self, button)
        if button == "LeftButton" and self:IsEnabled() then startFade(frame, row) end
    end)
    local function finish()
        if frame.fadingRow == row then stopFade(frame) end
    end
    slider:HookScript("OnMouseUp", function(_, button) if button == "LeftButton" then finish() end end)
    slider:HookScript("OnHide", finish)
end

local function tooltip(widget, text)
    widget:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:SetText(text(), 1, 0.8, 0.38)
        GameTooltip:Show()
    end)
    widget:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function titleButton(bar, right, hint, click)
    local b = CreateFrame("Button", nil, bar)
    b:SetSize(BUTTON, BUTTON)
    b:SetPoint("RIGHT", right, "LEFT", -GAP, 0)
    Style.Field(b)
    b:SetScript("OnClick", function()
        GameTooltip:Hide()
        click()
    end)
    tooltip(b, hint)
    return b
end

local function opacityControl(frame, right, prefs)
    local bar = frame.titleBar
    local label = Style.Text(bar, 11, "accent")
    label:SetWidth(38)
    label:SetPoint("RIGHT", right, "LEFT", -GAP, 0)
    local s = CreateFrame("Slider", nil, bar)
    frame.opacity = s
    s:SetOrientation("HORIZONTAL")
    s:SetSize(TRACK, BUTTON)
    s:SetPoint("RIGHT", label, "LEFT", -GAP, 0)
    s:SetMinMaxValues(MIN_ALPHA, MAX_ALPHA)
    s:SetValueStep(ALPHA_STEP)
    s:SetObeyStepOnDrag(true)
    ns.Widgets.SliderTrack(s)
    local value = prefs.dragOpacity
    if type(value) ~= "number" or value < MIN_ALPHA or value > MAX_ALPHA then value = DEFAULT_ALPHA end
    s:SetValue(value)
    label:SetText(value .. "%")
    s:SetScript("OnValueChanged", function(_, v)
        prefs.dragOpacity = math.floor(v + 0.5)
        label:SetText(prefs.dragOpacity .. "%")
        if frame.fadingRow then frame:SetAlpha(prefs.dragOpacity / 100) end
    end)
    tooltip(s, function() return L.MENU_DRAG_OPACITY end)
    Menu.BindSlider(s, bar)
    return label
end

local function restoreScroll(frame, offset)
    frame.scroll:UpdateScrollChildRect()
    frame.scroll:SetVerticalScroll(math.min(offset, math.max(0, frame.scroll:GetVerticalScrollRange())))
    frame.updateScrollbar()
end

-- Keep the original frame shown: closing it would end the raid preview.
-- The folded frame itself shrinks, so the area below accepts game clicks.
function Menu.Fold(frame, folded)
    if frame.folded == folded then return end
    stopFade(frame)
    local x, y = frame:GetLeft(), frame:GetTop()
    if folded then
        ns.Widgets.CloseList()
        frame.search:ClearFocus()
        frame.search.list:Hide()
        frame.fullPoint = { frame:GetPoint(1) }
        frame.fullScroll = frame.scroll:GetVerticalScroll()
        for _, part in ipairs(frame.fullParts) do part:Hide() end
    end
    frame.folded = folded
    frame.plus:SetShown(folded)
    if folded then
        frame:SetSize(FOLDED_WIDTH, FOLDED_HEIGHT)
        if x and y then anchor(frame, x, y) end
    else
        frame:SetSize(frame.menuWidth, frame.menuHeight)
        if frame.foldMoved and x and y then
            anchor(frame, x, y)
            Menu.SavePosition(frame, frame.foldMoved)
        else
            frame:ClearAllPoints()
            frame:SetPoint(unpack(frame.fullPoint))
        end
        frame.foldMoved = nil
        for _, part in ipairs(frame.fullParts) do part:Show() end
        restoreScroll(frame, frame.fullScroll)
    end
    Menu.KeepReachable(frame)
end

local function resize(menu, raid)
    local frame = menu.frame
    if not frame then return end
    local w, h = Menu.Size(raid)
    if w ~= frame.menuWidth or h ~= frame.menuHeight then
        local folded = frame.folded
        if folded then Menu.Fold(frame, false) end
        local offset = frame.scroll:GetVerticalScroll()
        stopFade(frame)
        frame.menuWidth, frame.menuHeight = w, h
        frame:SetSize(w, h)
        menu.ResizePages(w, h)
        restoreScroll(frame, offset)
        if folded then Menu.Fold(frame, true) end
    end
    Menu.KeepReachable(frame)
end

function Menu.Watch(menu, raid)
    ns.Listen("PIXEL_GRID_CHANGED", function() resize(menu, raid) end)
end

function Menu.Attach(menu, raid, side, footer, updateScrollbar)
    local frame, search, prefs = menu.frame, menu.searchBox, preferences(raid)
    local bar = frame.titleBar
    prefs.compact = prefs.compact == true
    frame.menuWidth, frame.menuHeight = frame:GetWidth(), frame:GetHeight()
    frame.folded, frame.search, frame.updateScrollbar = false, search, updateScrollbar
    frame.foldButton = titleButton(bar, bar.close,
        function() return frame.folded and L.MENU_RESTORE or L.MENU_FOLD end,
        function() Menu.Fold(frame, not frame.folded) end)
    local function stroke(w, h)
        local line = frame.foldButton:CreateTexture(nil, "ARTWORK")
        line:SetColorTexture(unpack(Style.COLORS.accent))
        line:SetSize(w, h)
        line:SetPoint("CENTER")
        return line
    end
    stroke(12, 2)
    frame.plus = stroke(2, 12)
    frame.plus:Hide()

    local function paintSize()
        if prefs.compact then frame.sizeIcon:SetSize(14, 12) else frame.sizeIcon:SetSize(9, 8) end
    end
    local size = titleButton(bar, frame.foldButton,
        function() return prefs.compact and L.MENU_AUTO_SIZE or L.MENU_COMPACT end,
        function()
            prefs.compact = not prefs.compact
            paintSize()
            resize(menu, raid)
        end)
    frame.compactButton = size
    frame.sizeIcon = CreateFrame("Frame", nil, size)
    frame.sizeIcon:SetPoint("CENTER")
    paintSize()
    Style.Border(frame.sizeIcon, "accent")
    local label = opacityControl(frame, size, prefs)
    search:ClearAllPoints()
    search:SetPoint("RIGHT", frame.opacity, "LEFT", -10, 0)
    frame.fullParts = { frame.body, side, footer, search, bar.sub, size, frame.opacity, label }
    frame:SetScript("OnEvent", function(_, event, button)
        if event == "PLAYER_REGEN_DISABLED" or button == "LeftButton" then stopFade(frame) end
    end)
    frame:HookScript("OnHide", function()
        stopFade(frame)
        Menu.Fold(frame, false)
    end)
    frame:HookScript("OnShow", Menu.KeepReachable)
end
