local _, ns = ...

-- The parts the addon's windows share (the unit frames' window, the raid
-- window, What's New, the raid setup wizard): the title bar with its close
-- cross, the footer strip, the hover paint of menu entries and the
-- two-click confirm button, and the gold window around them. Plain
-- (non-secure) frames, in Options/Style.lua's gold style.
local Chrome = {}
ns.Chrome = Chrome

local Style, Widgets, L = ns.Style, ns.Widgets, ns.L

local TITLE_H, TITLE_SIZE, SUB_SIZE, FOOTER_H, INSET = 30, 16, 11, 40, 16
-- The gold frame is about 17 px thick; title bar and footer sit inside it.
local FRAME_IN = 15
-- The bars' heights and the frame's inset, for the windows that lay out around them.
Chrome.TITLE_H, Chrome.FOOTER_H, Chrome.FRAME_IN = TITLE_H, FOOTER_H, FRAME_IN
-- The sub-title sits right of the title, on its baseline.
local SUB_GAP, SUB_RAISE = 8, 1
local CLOSE_SIZE = 22
local CONFIRM_W, CONFIRM_SECONDS = 160, 3

-- UIParent is already in scaled UI units. Keep the native font and
-- control heights. Only rebuild at a breakpoint, not on every pixel.
function Chrome.MenuSize(raid)
    local w, h = UIParent:GetWidth(), UIParent:GetHeight()
    local width = raid and 900 or 820
    if w >= 1550 then width = raid and 1160 or 1120
    elseif w >= 1200 then width = raid and 1020 or 980 end
    local height = h >= 920 and 800 or h >= 740 and 666 or 590
    return width, height
end

function Chrome.WatchMenuSize(menu, raid)
    ns.Listen("PIXEL_GRID_CHANGED", function()
        if not menu.frame then return end
        local w, h = Chrome.MenuSize(raid)
        if menu.frame:GetWidth() ~= w or menu.frame:GetHeight() ~= h then menu.Rebuild() end
    end)
end

-- A texture of one of Style.COLORS (thin lines, accent bars).
function Chrome.Line(parent, colorKey)
    local t = parent:CreateTexture(nil, "BORDER")
    t:SetColorTexture(unpack(Style.COLORS[colorKey]))
    return t
end

-- A 1 px border-coloured line along parent's TOP or BOTTOM edge.
function Chrome.HorizontalLine(parent, anchor)
    local t = Chrome.Line(parent, "border")
    t:SetHeight(1)
    t:SetPoint(anchor .. "LEFT"); t:SetPoint(anchor .. "RIGHT")
    return t
end

-- ESC looks up each name in UISpecialFrames. After a language change
-- the client can still point that name at the first, now hidden window.
function Chrome.RegisterForEscape(frame)
    local name = frame:GetName()
    _G[name] = frame
    for _, registered in ipairs(UISpecialFrames) do
        if registered == name then return end
    end
    table.insert(UISpecialFrames, name)
end

-- The gold window: the slate tile as its ground and the ornate frame over
-- everything (it takes no clicks). Title bar and footer keep inside it.
function Chrome.Window(frame)
    Style.Tile(frame, "Background")
    local border = CreateFrame("Frame", nil, frame)
    border:SetAllPoints(frame)
    border:SetFrameLevel(frame:GetFrameLevel() + 50)
    Style.Slice(border, "Frame", "OVERLAY")
    frame.goldBorder = border
    return border
end

-- The round gold close button at the title bar's right end, brighter
-- under the mouse.
function Chrome.CloseCross(bar, onClick)
    local b = CreateFrame("Button", nil, bar)
    b:SetSize(CLOSE_SIZE, CLOSE_SIZE)
    b:SetPoint("RIGHT", bar, "RIGHT", -6, 0)
    local normal = Style.Image(b, "Close", "ARTWORK", CLOSE_SIZE, CLOSE_SIZE)
    local hover = Style.Image(b, "CloseHover", "ARTWORK", CLOSE_SIZE, CLOSE_SIZE)
    normal:SetPoint("CENTER"); hover:SetPoint("CENTER")
    hover:Hide()
    b.normal, b.hover = normal, hover
    b:SetScript("OnEnter", function() hover:Show(); normal:Hide() end)
    b:SetScript("OnLeave", function() hover:Hide(); normal:Show() end)
    b:SetScript("OnClick", onClick)
    return b
end

-- The bar across the top of frame that drags it. opts (all optional):
-- title and sub (texts; the sub-title muted and smaller, right of the
-- title; sub = true: one whose text is set later), titleSize, onDragStop (after
-- the move, e.g. to save the position), onClose (a close cross that calls
-- it). Keeps bar.title, bar.sub and bar.close.
function Chrome.TitleBar(frame, opts)
    local bar = CreateFrame("Frame", nil, frame)
    bar:SetHeight(TITLE_H)
    bar:SetPoint("TOPLEFT", frame, "TOPLEFT", FRAME_IN, -FRAME_IN)
    bar:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -FRAME_IN, -FRAME_IN)
    Style.Slice(bar, "TitleBar")
    bar:EnableMouse(true)
    bar:RegisterForDrag("LeftButton")
    bar:SetScript("OnDragStart", function() frame:StartMoving() end)
    bar:SetScript("OnDragStop", function()
        frame:StopMovingOrSizing()
        if opts.onDragStop then opts.onDragStop() end
    end)
    bar.title = Style.Text(bar, opts.titleSize or TITLE_SIZE, "accent")
    bar.title:SetPoint("LEFT", bar, "LEFT", INSET, 0)
    if opts.title then bar.title:SetText(opts.title) end
    if opts.sub ~= nil then
        bar.sub = Style.Text(bar, SUB_SIZE, "muted")
        bar.sub:SetPoint("BOTTOMLEFT", bar.title, "BOTTOMRIGHT", SUB_GAP, SUB_RAISE)
        if opts.sub ~= true then bar.sub:SetText(opts.sub) end
    end
    if opts.onClose then bar.close = Chrome.CloseCross(bar, opts.onClose) end
    -- The gold frame's rim moves the window too.
    Style.DragRim(frame, bar)
    return bar
end

-- The strip along the bottom of frame that holds its buttons (placed by
-- the window), on the dark sidebar tile; line = false: no line above it.
function Chrome.Footer(frame, opts)
    local footer = CreateFrame("Frame", nil, frame)
    footer:SetHeight(FOOTER_H)
    footer:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", FRAME_IN, FRAME_IN)
    footer:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -FRAME_IN, FRAME_IN)
    Style.Tile(footer, "NavBackground")
    if not (opts and opts.line == false) then Chrome.HorizontalLine(footer, "TOP") end
    return footer
end

-- A menu entry selected (accent) or not (idleColor); Hoverable leaves a
-- selected one alone.
function Chrome.PaintSelection(entry, selected, idleColor)
    Style.Paint(entry.text, selected and "accent" or idleColor)
    entry.selected = selected
end

-- A menu entry's hover paint: "text" under the mouse, idleColor after,
-- unless it is selected (button.selected); button.hover (optional) is a
-- fill shown under the mouse.
function Chrome.Hoverable(button, idleColor)
    button:SetScript("OnEnter", function(self)
        if not self.selected then Style.Paint(self.text, "text") end
        if self.hover then self.hover:Show() end
    end)
    button:SetScript("OnLeave", function(self)
        if not self.selected then Style.Paint(self.text, idleColor) end
        if self.hover then self.hover:Hide() end
    end)
end

-- Two-click action: the first click arms the button for a few seconds, the
-- second runs it. armedText (optional): the armed button's word, for a
-- button narrower than L.CONFIRM needs. needed (optional): asked at the
-- first click; false runs the action at once (nothing to confirm).
-- onDisarm (optional): called when an armed button disarms without running
-- (time, Disarm), e.g. to take back what the first click said.
function Chrome.ConfirmButton(parent, text, action, armedText, needed, onDisarm)
    local button, armed
    local function paintArmed() if armed then Style.Paint(button.text, "error") end end
    local function disarm()
        armed = nil
        button.text:SetText(text)
        button:GetScript("OnLeave")(button)
    end
    local function disarmUnused()
        local was = armed
        disarm()
        if was and onDisarm then onDisarm() end
    end
    button = Widgets.Button(parent, { text = text, width = CONFIRM_W, onClick = function()
        if armed then disarm(); action(); return end
        if needed and not needed() then action(); return end
        local token = {}
        armed = token
        button.text:SetText(armedText or L.CONFIRM)
        paintArmed()
        C_Timer.After(CONFIRM_SECONDS, function() if armed == token then disarmUnused() end end)
    end })
    button:HookScript("OnEnter", paintArmed)
    button:HookScript("OnLeave", paintArmed)
    button.Disarm = disarmUnused
    return button
end
