local _, ns = ...
local Widgets = {}
ns.Widgets = Widgets
local Style, L = ns.Style, ns.L

-- Controls of the options window in the gold style (Options/Style.lua),
-- the same in every Forever addon. Every constructor except Button and
-- TextArea returns a 30 px row: label at the left, control at CONTROL_X,
-- optional inherit marker / Reset button at the right edge. Rows expose
-- Refresh() (re-read opts.get()) and SetEnabled(bool).

Widgets.ROW_H, Widgets.CONTROL_X, Widgets.CONTROL_W = 30, 240, 260
local LABEL_X = 16
-- Label and hint end this far left of the control.
local LABEL_MAX_W = Widgets.CONTROL_X - LABEL_X - 12
local DISABLED_ALPHA = 0.45
local FONT = "Friz Quadrata"
local ERROR_FLASH_SECONDS = 0.6
local ROW_HOVER_ALPHA = 0.7
local SLIDER_H, TRACK_H, FILL_H, KNOB_W, KNOB_H = 20, 8, 5, 11, 20
local CHECK_SIZE, FIELD_H = 20, 22

local function fontPath() return ns.Media.Font(FONT) end

-- Row hover ---------------------------------------------------------------
-- Moving the mouse from a row onto one of its controls fires the row's
-- OnLeave, so the hover is only dropped once the pointer left the row area.

-- A label or hint cut off at the column's end is shown in full in a
-- tooltip while the row is hovered.
local function cutOff(fontString)
    return fontString ~= nil and fontString.IsTruncated ~= nil and fontString:IsTruncated()
end

local function showFullText(row)
    if not (cutOff(row.label) or cutOff(row.hintText)) then return end
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    GameTooltip:SetText(row.label:GetText() or "", 1, 1, 1)
    if row.hintText then GameTooltip:AddLine(row.hintText:GetText() or "", nil, nil, nil, true) end
    GameTooltip:Show()
    row.fullTextShown = true
end

local function hideFullText(row)
    if row.fullTextShown and GameTooltip:IsOwned(row) then GameTooltip:Hide() end
    row.fullTextShown = nil
end

local function showHover(row)
    row.hover:Show()
    showFullText(row)
end
local function hideHoverIfOutside(row)
    if not row:IsMouseOver() then
        row.hover:Hide()
        hideFullText(row)
    end
end

local function trackHover(row, control)
    control:HookScript("OnEnter", function() showHover(row) end)
    control:HookScript("OnLeave", function() hideHoverIfOutside(row) end)
end

-- One line, left aligned, never running under the control. A clipped text
-- is a bug in the string: keep labels and hints short enough to fit.
local function fitLeftColumn(fontString, limit, alwaysFull)
    fontString:SetWordWrap(false)
    fontString:SetJustifyH("LEFT")
    -- Width 0 is the natural width: a label whose text changes is measured
    -- afresh instead of keeping an earlier limit. A label keeps its
    -- natural width (the inherit marker follows it).
    fontString:SetWidth(0)
    if alwaysFull or fontString:GetStringWidth() > limit then
        fontString:SetWidth(limit)
    end
end
Widgets.LABEL_MAX_W = LABEL_MAX_W

local function newRow(parent, opts)
    local row = CreateFrame("Frame", nil, parent)
    -- Standard settings pages share the added space between descriptions
    -- and controls. Compound editors retain their own column layout.
    local extra = parent.extraWidth or 0
    local labelExtra = math.floor(extra / 2)
    row.controlX = Widgets.CONTROL_X + labelExtra
    row.controlWidth = Widgets.CONTROL_W + extra - labelExtra
    local labelWidth = LABEL_MAX_W + labelExtra
    row:SetHeight(Widgets.ROW_H)
    row.hover = Style.Slice(row, "RowHover")
    row.hover:SetAlpha(ROW_HOVER_ALPHA)
    row.hover:Hide()
    row:EnableMouse(true)
    row:SetScript("OnEnter", showHover)
    row:SetScript("OnLeave", hideHoverIfOutside)
    row.label = Style.Text(row, 12, "text")
    row.label:SetPoint("LEFT", row, "LEFT", LABEL_X, opts.hint and 5 or 0)
    row.label:SetText(opts.label or "")
    fitLeftColumn(row.label, labelWidth)
    -- opts.hint: a string, or a function for a hint that follows the
    -- settings (read again on every refresh).
    local function hintValue()
        if type(opts.hint) == "function" then return opts.hint() or "" end
        return opts.hint
    end
    if opts.hint then
        row.hintText = Style.Text(row, 10, "muted")
        row.hintText:SetPoint("TOPLEFT", row.label, "BOTTOMLEFT", 0, -1)
        row.hintText:SetText(hintValue())
        fitLeftColumn(row.hintText, labelWidth, true)
    end
    if opts.inherit then
        row.inherited = Style.Text(row, 10, "muted")
        row.inherited:SetPoint("LEFT", row.label, "RIGHT", 6, 0)
        row.inherited:SetText(L.INHERITED)
        row.reset = CreateFrame("Button", nil, row)
        row.reset:SetSize(60, 18)
        row.reset:SetPoint("RIGHT", row, "RIGHT", -12, 0)
        row.reset.text = Style.Text(row.reset, 11, "accent")
        row.reset.text:SetPoint("CENTER")
        row.reset.text:SetText(L.RESET_OVERRIDE)
        row.reset:SetScript("OnClick", function() opts.inherit.clear() end)
        trackHover(row, row.reset)
    end
    function row:SetLabel(text)
        row.label:SetText(text)
        fitLeftColumn(row.label, labelWidth)
    end
    function row:RefreshInherit()
        if type(opts.hint) == "function" then row.hintText:SetText(hintValue()) end
        if not opts.inherit then return end
        local over = opts.inherit.isOverridden()
        row.inherited:SetShown(not over)
        row.reset:SetShown(over)
    end
    return row
end
Widgets.NewRow = newRow

-- Dims the whole row and locks its Reset button; controls are handled by
-- each widget's own SetEnabled.
local function dimRow(row, on)
    row:SetAlpha(on and 1 or DISABLED_ALPHA)
    if row.reset then row.reset:SetEnabled(on) end
end

local function controlBox(frame, art)
    Style.Field(frame, art)
end

-- Slider --------------------------------------------------------------------

local function round(v, step) return math.floor(v / step + 0.5) * step end

function Widgets.SliderTrack(s)
    local track = CreateFrame("Frame", nil, s)
    track:SetPoint("LEFT"); track:SetPoint("RIGHT"); track:SetHeight(TRACK_H)
    track:SetFrameLevel(s:GetFrameLevel())
    Style.Slice(track, "SliderTrack")
    -- Without a thumb texture a slider cannot be dragged.
    s:SetThumbTexture(Style.ArtPath("SliderKnob"))
    local thumb = s:GetThumbTexture()
    if thumb then
        local a = ns.GoldArt.SliderKnob
        thumb:SetTexCoord(0, a.w / a.tw, 0, a.h / a.th)
        thumb:SetSize(KNOB_W, KNOB_H)
        -- The molten gold runs from the left end up to the knob.
        local fill = CreateFrame("Frame", nil, track)
        fill:SetPoint("LEFT", track, "LEFT", 2, 0)
        fill:SetPoint("RIGHT", thumb, "CENTER")
        fill:SetHeight(FILL_H)
        Style.Slice(fill, "SliderFill", "ARTWORK")
    end
end

local function newSliderControl(row, opts, step)
    local s = CreateFrame("Slider", nil, row)
    s:SetOrientation("HORIZONTAL")
    s:SetSize(row.controlWidth - 70, SLIDER_H)
    s:SetPoint("LEFT", row, "LEFT", row.controlX or Widgets.CONTROL_X, 0)
    s:SetMinMaxValues(opts.min, opts.max)
    s:SetValueStep(step)
    s:SetObeyStepOnDrag(true)
    Widgets.SliderTrack(s)
    s:EnableMouseWheel(true)
    trackHover(row, s)
    return s
end

-- Hands a mouse wheel turn on to the nearest scroll frame above frame (the
-- options page), as if it had been turned there.
function Widgets.PassWheel(frame, delta)
    local parent = frame:GetParent()
    while parent do
        if parent:GetObjectType() == "ScrollFrame" then
            local handler = parent:GetScript("OnMouseWheel")
            if handler then handler(parent, delta) end
            return
        end
        parent = parent:GetParent()
    end
end

local function newNumberBox(row, anchor, gap)
    local e = CreateFrame("EditBox", nil, row)
    e:SetSize(60, FIELD_H)
    e:SetPoint("LEFT", anchor, "RIGHT", gap or 10, 0)
    e:SetAutoFocus(false)
    -- An edit box refuses SetText until it has a font.
    e:SetFont(fontPath(), 12, "")
    Style.Paint(e, "text")
    e:SetJustifyH("CENTER")
    e:SetMaxLetters(6)
    controlBox(e)
    e:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
    trackHover(row, e)
    return e
end

-- Each flash gets a token so the timer of an earlier flash cannot end a
-- newer one early.
local function flashError(box)
    local token = {}
    box.flashToken = token
    Style.SetBorderColor(box, "error")
    C_Timer.After(ERROR_FLASH_SECONDS, function()
        if box.flashToken == token then Style.SetBorderColor(box, "border") end
    end)
end

-- A typed number: Enter or leaving the box commits it, rounded to the
-- step; out of range or not a number flashes the border. Either way the
-- box then shows the stored value. ESC puts it back. b: step, show(v),
-- commit(v), parse(text), display(v).
local function bindNumberBox(e, opts, b)
    local function editCommit(self)
        local n = b.parse(self:GetText())
        if n and n == n and n >= opts.min and n <= opts.max then
            b.commit(round(n, b.step))
        else
            flashError(self)
        end
        b.show(opts.get())
        self:ClearFocus()
    end
    e:SetScript("OnEnterPressed", editCommit)
    e:SetScript("OnEditFocusLost", function(self)
        if self:GetText() ~= b.display(opts.get()) then editCommit(self) end
        self:HighlightText(0, 0)
    end)
    e:SetScript("OnEscapePressed", function(self) b.show(opts.get()); self:ClearFocus() end)
end

-- opts.zeroText (optional): what the box shows for 0 (or opts.zeroValue),
-- e.g. "Auto"; typing it (any case) sets that value.
function Widgets.Slider(parent, opts)
    local row = newRow(parent, opts)
    local step = opts.step or 1
    local s = newSliderControl(row, opts, step)
    local e = newNumberBox(row, s)
    row.slider, row.edit = s, e
    ns.MenuWindow.BindSlider(s, row)

    local zeroText, zeroValue = opts.zeroText, opts.zeroValue or 0
    local function display(v)
        if zeroText and v == zeroValue then return zeroText end
        return tostring(v)
    end
    local function parse(text)
        if zeroText and text:lower() == zeroText:lower() then return zeroValue end
        return tonumber(text)
    end

    local updating = false
    local function show(v, keepTyping)
        updating = true
        s:SetValue(v)
        -- A refresh must not wipe what is being typed into the box.
        if not (keepTyping and e:HasFocus()) then e:SetText(display(v)) end
        updating = false
    end
    local function commit(v)
        if v ~= opts.get() then opts.set(v) end
    end

    s:SetScript("OnValueChanged", function(_, v, userInput)
        if updating or userInput == false then return end
        local r = round(v, step)
        e:SetText(display(r))
        commit(r)
    end)
    -- The wheel scrolls the page, even over a slider (reported: scrolling
    -- down the page changed whatever slider passed under the cursor). With
    -- Shift held it moves the slider.
    s:SetScript("OnMouseWheel", function(_, delta)
        if not IsShiftKeyDown() then return Widgets.PassWheel(s, delta) end
        if not s:IsEnabled() then return end
        local v = math.max(opts.min, math.min(opts.max, opts.get() + delta * step))
        commit(v); show(opts.get())
    end)
    bindNumberBox(e, opts, { step = step, show = show, commit = commit, parse = parse, display = display })

    function row:Refresh() show(opts.get(), true); row:RefreshInherit() end
    function row:SetEnabled(on) s:SetEnabled(on); e:SetEnabled(on); dimRow(row, on) end
    return row
end

-- Stepper ---------------------------------------------------------------------
-- A number box between a - and a + button, for a range far too wide for a
-- slider (the raid panel's position: a slider pixel would be ~40 units).
-- A click moves by opts.step (default 1), with Shift by opts.bigStep
-- (default the step), within opts.min .. opts.max; the box takes any
-- number in range. Every change goes through opts.set; the box then shows
-- what was stored (opts.set may adjust it).

local STEP_BUTTON_W, STEP_GAP = 22, 4

local function stepButton(row, text, anchor)
    local b = Widgets.Button(row, { text = text, width = STEP_BUTTON_W, onClick = function() end })
    b:SetHeight(20)
    if anchor then
        b:SetPoint("LEFT", anchor, "RIGHT", STEP_GAP, 0)
    else
        b:SetPoint("LEFT", row, "LEFT", row.controlX or Widgets.CONTROL_X, 0)
    end
    trackHover(row, b)
    return b
end

function Widgets.Stepper(parent, opts)
    local row = newRow(parent, opts)
    local step = opts.step or 1
    local bigStep = opts.bigStep or step
    local minus = stepButton(row, "-")
    local e = newNumberBox(row, minus, STEP_GAP)
    local plus = stepButton(row, "+", e)
    row.minus, row.edit, row.plus = minus, e, plus

    local function show(v, keepTyping)
        if not (keepTyping and e:HasFocus()) then e:SetText(tostring(v)) end
    end
    local function commit(v)
        if v ~= opts.get() then opts.set(v) end
    end
    local function nudge(sign)
        local by = IsShiftKeyDown() and bigStep or step
        commit(math.max(opts.min, math.min(opts.max, opts.get() + sign * by)))
        show(opts.get())
    end
    minus:SetScript("OnClick", function() nudge(-1) end)
    plus:SetScript("OnClick", function() nudge(1) end)
    bindNumberBox(e, opts, { step = step, show = show, commit = commit, parse = tonumber, display = tostring })

    function row:Refresh() show(opts.get(), true); row:RefreshInherit() end
    function row:SetEnabled(on)
        if not on then e:ClearFocus() end
        minus:SetEnabled(on); plus:SetEnabled(on); e:SetEnabled(on); dimRow(row, on)
    end
    return row
end

-- Text input ------------------------------------------------------------------
-- One line of free text across the control column. Enter or leaving the
-- box commits; ESC puts the stored value back. opts.set returning false
-- (the value was refused) flashes the border and shows the stored value.

local function newTextBox(row, maxLetters)
    local e = CreateFrame("EditBox", nil, row)
    e:SetSize(row.controlWidth or Widgets.CONTROL_W, FIELD_H)
    e:SetPoint("LEFT", row, "LEFT", row.controlX or Widgets.CONTROL_X, 0)
    e:SetAutoFocus(false)
    e:SetFont(fontPath(), 12, "")
    Style.Paint(e, "text")
    e:SetJustifyH("LEFT")
    e:SetTextInsets(6, 6, 0, 0)
    e:SetMaxLetters(maxLetters or 0)
    controlBox(e)
    e:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
    trackHover(row, e)
    return e
end

-- Enter or leaving the box commits a changed text through opts.set; a
-- refusal (false) flashes the border. The box then shows opts.get() again
-- (e.ShowValue); ESC puts it back without committing.
local function bindTextBox(e, opts)
    local function show() e:SetText(opts.get() or "") end
    local function commit(self)
        local text = self:GetText() or ""
        if text ~= opts.get() and opts.set(text) == false then flashError(self) end
        show()
        self:ClearFocus()
    end
    e:SetScript("OnEnterPressed", commit)
    e:SetScript("OnEditFocusLost", function(self)
        if (self:GetText() or "") ~= opts.get() then commit(self) end
        self:HighlightText(0, 0)
    end)
    e:SetScript("OnEscapePressed", function(self) show(); self:ClearFocus() end)
    e.ShowValue = show
end

-- A text box of its own in a row, beside another control (the raid
-- window's click-casting rows): opts.get, opts.set, opts.maxLetters,
-- opts.width. Placed by the caller.
function Widgets.TextBox(row, opts)
    local e = newTextBox(row, opts.maxLetters)
    e:SetWidth(opts.width or row.controlWidth or Widgets.CONTROL_W)
    bindTextBox(e, opts)
    return e
end

function Widgets.TextInput(parent, opts)
    local row = newRow(parent, opts)
    local e = newTextBox(row, opts.maxLetters)
    row.edit = e
    bindTextBox(e, opts)

    -- A refresh must not wipe what is being typed.
    function row:Refresh()
        if not e:HasFocus() then e.ShowValue() end
        row:RefreshInherit()
    end
    function row:SetEnabled(on)
        if not on then e:ClearFocus() end
        e:SetEnabled(on)
        dimRow(row, on)
    end
    return row
end

-- Checkbox ------------------------------------------------------------------

-- The art's own empty and ticked box; the ticked one lies over the empty one.
local function artTexture(button, setter, getter, name)
    local a = ns.GoldArt[name]
    button[setter](button, Style.ArtPath(name))
    local t = button[getter](button)
    if t then t:SetTexCoord(0, a.w / a.tw, 0, a.h / a.th); t:SetAllPoints(button) end
    return t
end

local function newCheckBox(row)
    local box = CreateFrame("CheckButton", nil, row)
    box:SetSize(CHECK_SIZE, CHECK_SIZE)
    box:SetPoint("LEFT", row, "LEFT", row.controlX or Widgets.CONTROL_X, 0)
    artTexture(box, "SetNormalTexture", "GetNormalTexture", "Check")
    artTexture(box, "SetCheckedTexture", "GetCheckedTexture", "Checked")
    trackHover(row, box)
    return box
end

-- Makes the label clickable: an invisible button over the label area.
local function newLabelButton(row, onClick)
    local b = CreateFrame("Button", nil, row)
    b:SetPoint("TOPLEFT", row, "TOPLEFT", LABEL_X, 0)
    b:SetPoint("BOTTOMRIGHT", row, "BOTTOMLEFT", row.controlX - 8, 0)
    b:SetScript("OnClick", onClick)
    trackHover(row, b)
    return b
end

function Widgets.Checkbox(parent, opts)
    local row = newRow(parent, opts)
    local box = newCheckBox(row)
    row.box = box
    -- A CheckButton flips its own checked state before OnClick; the setting
    -- is the truth, so toggle from get() and redraw from it.
    local function toggle()
        if not box:IsEnabled() then return end
        opts.set(not opts.get())
        row:Refresh()
    end
    box:SetScript("OnClick", toggle)
    row.labelButton = newLabelButton(row, toggle)

    function row:Refresh() box:SetChecked(opts.get() and true or false); row:RefreshInherit() end
    function row:SetEnabled(on)
        box:SetEnabled(on); row.labelButton:SetEnabled(on); dimRow(row, on)
    end
    return row
end

-- Dropdown list (one shared list for all dropdowns) ---------------------------

local LIST_ROWS, LIST_ROW_H = 12, 22
local list

local function applyFont(fontString, item)
    local file = item and (item.fontFile or (item.font and ns.Media.Font(item.font)))
    Style.SetTextFont(fontString, file or fontPath(), 12)
end

local function indexOf(items, value)
    for i, item in ipairs(items) do
        if item.value == value then return i end
    end
end

local function maxOffset() return math.max(0, #list.items - LIST_ROWS) end

local function renderScrollThumb()
    local total = #list.items
    if total <= LIST_ROWS then list.scrollThumb:Hide(); return end
    local trackH = LIST_ROWS * LIST_ROW_H
    local thumbH = trackH * LIST_ROWS / total
    list.scrollThumb:SetHeight(thumbH)
    list.scrollThumb:SetPoint("TOPRIGHT", list, "TOPRIGHT", -1,
        -1 - (trackH - thumbH) * list.offset / maxOffset())
    list.scrollThumb:Show()
end

local function renderList()
    local current = list.owner.opts.get()
    for i, r in ipairs(list.rows) do
        local item = list.items[list.offset + i]
        r.item = item
        if item then
            r.text:SetText(item.text)
            applyFont(r.text, item)
            Style.Paint(r.text, item.value == current and "accent" or "text")
        end
        r:SetShown(item ~= nil)
    end
    list:SetHeight(math.min(#list.items, LIST_ROWS) * LIST_ROW_H + 2)
    renderScrollThumb()
end

-- Also the list's OnHide, so a hide from elsewhere cleans up the same way.
local function releaseList()
    list:UnregisterEvent("GLOBAL_MOUSE_DOWN")
    list:EnableKeyboard(false)
    list.owner = nil
end

function Widgets.CloseList()
    if not list or not list:IsShown() then return false end
    list:Hide()
    releaseList()
    return true
end

local function selectItem(listRow)
    local owner, value = list.owner, listRow.item.value
    Widgets.CloseList()
    owner.opts.set(value)
    owner:Refresh()
end

local function newListRow(i)
    local r = CreateFrame("Button", nil, list)
    r:SetHeight(LIST_ROW_H)
    r:SetPoint("TOPLEFT", list, "TOPLEFT", 1, -1 - (i - 1) * LIST_ROW_H)
    r:SetPoint("TOPRIGHT", list, "TOPRIGHT", -4, -1 - (i - 1) * LIST_ROW_H)
    r.hover = Style.Fill(r, "hover", "ARTWORK")
    r.hover:Hide()
    r.text = Style.Text(r, 12, "text")
    r.text:SetPoint("LEFT", r, "LEFT", 8, 0)
    r.text:SetPoint("RIGHT", r, "RIGHT", -8, 0)
    r.text:SetJustifyH("LEFT")
    r:SetScript("OnEnter", function(self) self.hover:Show() end)
    r:SetScript("OnLeave", function(self) self.hover:Hide() end)
    r:SetScript("OnClick", selectItem)
    return r
end

local function scrollList(_, delta)
    list.offset = math.max(0, math.min(maxOffset(), list.offset - delta))
    renderList()
end

-- A click anywhere outside the list closes it. The owner's button is left
-- out: its own OnClick toggles the list.
local function closeOnOutsideClick()
    if list:IsMouseOver() or list.owner.button:IsMouseOver() then return end
    Widgets.CloseList()
end

-- ESC closes only the list (the window behind stays open); every other key
-- goes on to the game. Same technique as Blizzard's colour picker, and it
-- leaves Blizzard's ESC handler table untouched (no taint on that path).
-- SetPropagateKeyboardInput is restricted in combat, so the list is never
-- open in combat.
local function onListKeyDown(self, key)
    if GetBindingFromClick(key) == "TOGGLEGAMEMENU" then
        -- The icon grid shares this handler: ESC closes whichever has the keys.
        if self == list then Widgets.CloseList() else self:Hide() end
        self:SetPropagateKeyboardInput(false)
    else
        self:SetPropagateKeyboardInput(true)
    end
end

local function createList()
    list = CreateFrame("Frame", nil, UIParent)
    list:SetFrameStrata("FULLSCREEN_DIALOG")
    list:SetClampedToScreen(true)
    list:EnableMouse(true)
    list:EnableMouseWheel(true)
    Style.Tile(list, "NavBackground")
    controlBox(list)
    list.scrollThumb = list:CreateTexture(nil, "ARTWORK")
    list.scrollThumb:SetColorTexture(unpack(Style.COLORS.accent))
    list.scrollThumb:SetWidth(2)
    list.rows = {}
    for i = 1, LIST_ROWS do list.rows[i] = newListRow(i) end
    list.items, list.offset = {}, 0
    list:SetScript("OnMouseWheel", scrollList)
    list:SetScript("OnEvent", closeOnOutsideClick)
    list:SetScript("OnKeyDown", onListKeyDown)
    list:SetScript("OnHide", releaseList)
    list:Hide()
    Widgets.list = list
end

local function openList(owner)
    list.owner = owner
    list.items = owner.opts.items()
    local index = indexOf(list.items, owner.opts.get()) or 1
    list.offset = math.max(0, math.min(maxOffset(), index - LIST_ROWS / 2))
    list:ClearAllPoints()
    -- opts.listAbove: a dropdown at the bottom of the window opens upwards.
    if owner.opts.listAbove then
        list:SetPoint("BOTTOMLEFT", owner.button, "TOPLEFT", 0, 2)
    else
        list:SetPoint("TOPLEFT", owner.button, "BOTTOMLEFT", 0, -2)
    end
    list:SetWidth(owner.button:GetWidth())
    renderList()
    list:Show()
    list:RegisterEvent("GLOBAL_MOUSE_DOWN")
    list:EnableKeyboard(true)
end

local function toggleList(owner)
    if list:IsShown() and list.owner == owner then
        Widgets.CloseList()
    elseif not InCombatLockdown() then
        openList(owner)
    end
end

ns.On("PLAYER_REGEN_DISABLED", function() Widgets.CloseList() end)

-- Dropdown ------------------------------------------------------------------

-- The dropdown art carries the arrow.
local function newDropdownButton(row, width)
    local b = CreateFrame("Button", nil, row)
    b:SetSize(width or row.controlWidth or Widgets.CONTROL_W, FIELD_H)
    b:SetPoint("LEFT", row, "LEFT", row.controlX or Widgets.CONTROL_X, 0)
    controlBox(b, "Dropdown")
    b.text = Style.Text(b, 12, "text")
    b.text:SetPoint("LEFT", b, "LEFT", 8, 0)
    b.text:SetPoint("RIGHT", b, "RIGHT", -24, 0)
    b.text:SetJustifyH("LEFT")
    b:SetScript("OnEnter", function(self) Style.SetBorderColor(self, "accent") end)
    b:SetScript("OnLeave", function(self) Style.SetBorderColor(self, "border") end)
    trackHover(row, b)
    return b
end

function Widgets.Dropdown(parent, opts)
    local row = newRow(parent, opts)
    if not list then createList() end
    row.opts, row.list = opts, list
    row.button = newDropdownButton(row, opts.width)
    row.button:SetScript("OnClick", function() toggleList(row) end)
    -- Hiding the window (or the tab) closes a list this row opened.
    row:SetScript("OnHide", function(self)
        if list.owner == self then Widgets.CloseList() end
    end)

    function row:Refresh()
        local items = opts.items()
        local item = items[indexOf(items, opts.get()) or 0]
        row.button.text:SetText(item and item.text or "")
        applyFont(row.button.text, item)
        if list.owner == row then renderList() end
        row:RefreshInherit()
    end
    function row:SetEnabled(on)
        if not on and list.owner == row then Widgets.CloseList() end
        row.button:SetEnabled(on)
        dimRow(row, on)
    end
    return row
end

-- A dropdown of its own in a row, beside other controls (the raid window's
-- click-casting rows): opts.items, opts.get, opts.set, opts.width, as a
-- Dropdown row's. Placed by the caller. b:Refresh() shows the current
-- item; b:SetUsable(on, grey) locks it (closing its list) and greys it
-- when grey is true (a row dimmed as a whole leaves its controls as they
-- are: grey false).
function Widgets.DropdownButton(row, opts)
    if not list then createList() end
    local b = newDropdownButton(row, opts.width)
    b.opts, b.button = opts, b
    b:SetScript("OnClick", function() toggleList(b) end)
    b:SetScript("OnHide", function(self)
        if list.owner == self then Widgets.CloseList() end
    end)
    function b:Refresh()
        local items = opts.items()
        local item = items[indexOf(items, opts.get()) or 0]
        b.text:SetText(item and item.text or "")
        applyFont(b.text, item)
        if list.owner == b then renderList() end
    end
    function b:SetUsable(on, grey)
        if not on and list.owner == b then Widgets.CloseList() end
        b:SetEnabled(on)
        b:SetAlpha(grey and DISABLED_ALPHA or 1)
    end
    return b
end

-- Color ---------------------------------------------------------------------

local function sameColor(a, b)
    return a[1] == b[1] and a[2] == b[2] and a[3] == b[3] and a[4] == b[4]
end

local SWATCH_W, SWATCH_H, CHECKER_CELL = 40, 16, 4

-- Alternating control/muted squares inside the 1 px border, so a dark or
-- transparent colour is still visible. Edge cells are clipped to fit.
local function drawChecker(s)
    s.checker = {}
    local innerW, innerH = SWATCH_W - 2, SWATCH_H - 2
    local row = 0
    for y = 0, innerH - 1, CHECKER_CELL do
        local col = 0
        for x = 0, innerW - 1, CHECKER_CELL do
            local cell = s:CreateTexture(nil, "BACKGROUND", nil, 1)
            local c = Style.COLORS[(row + col) % 2 == 0 and "control" or "muted"]
            cell:SetColorTexture(c[1], c[2], c[3], c[4])
            cell:SetSize(math.min(CHECKER_CELL, innerW - x), math.min(CHECKER_CELL, innerH - y))
            cell:SetPoint("TOPLEFT", s, "TOPLEFT", 1 + x, -1 - y)
            s.checker[#s.checker + 1] = cell
            col = col + 1
        end
        row = row + 1
    end
end

local function newSwatch(row)
    local s = CreateFrame("Button", nil, row)
    s:SetSize(SWATCH_W, SWATCH_H)
    s:SetPoint("LEFT", row, "LEFT", row.controlX or Widgets.CONTROL_X, 0)
    Style.Fill(s, "control")
    Style.Border(s, "muted")
    drawChecker(s)
    s.color = s:CreateTexture(nil, "ARTWORK")
    s.color:SetPoint("TOPLEFT", 1, -1)
    s.color:SetPoint("BOTTOMRIGHT", -1, 1)
    s:SetScript("OnEnter", function(self) Style.SetBorderColor(self, "accent") end)
    s:SetScript("OnLeave", function(self) Style.SetBorderColor(self, "muted") end)
    trackHover(row, s)
    return s
end

-- The picker session we opened last. Its callbacks only act while it is
-- still the current one and never in combat (Config.Set would reach
-- secure frames); starting combat ends it.
local pickerInfo

local function pickerIsOurs()
    return pickerInfo ~= nil and ColorPickerFrame:IsShown()
        and ColorPickerFrame.swatchFunc == pickerInfo.swatchFunc
end

-- Hiding does not run the picker's cancelFunc: the colour previewed so far
-- stays (it was set before combat), and no callback writes in combat.
ns.On("PLAYER_REGEN_DISABLED", function()
    if pickerIsOurs() then
        pickerInfo = nil
        ColorPickerFrame:Hide()
    end
end)

local function openPicker(row, opts)
    local r, g, b, a = unpack(opts.get())
    local previous = { r, g, b, a }
    local info
    local function active() return pickerInfo == info and not InCombatLockdown() end
    -- Opening the picker sets its wheel, which already fires swatchFunc -
    -- before the alpha is set. Those calls are ignored.
    local opening = true
    local function apply()
        if opening or not active() then return end
        local nr, ng, nb = ColorPickerFrame:GetColorRGB()
        local picked = { nr, ng, nb, ColorPickerFrame:GetColorAlpha() }
        if sameColor(picked, opts.get()) then return end
        opts.set(picked)
        row:Refresh()
    end
    info = {
        r = r, g = g, b = b, opacity = a, hasOpacity = true,
        swatchFunc = apply, opacityFunc = apply,
        cancelFunc = function()
            if not active() or sameColor(previous, opts.get()) then return end
            opts.set({ previous[1], previous[2], previous[3], previous[4] })
            row:Refresh()
        end,
    }
    pickerInfo = info
    ColorPickerFrame:SetupColorPickerAndShow(info)
    opening = false
end

function Widgets.Color(parent, opts)
    local row = newRow(parent, opts)
    row.swatch = newSwatch(row)
    row.swatch:SetScript("OnClick", function() openPicker(row, opts) end)

    function row:Refresh()
        local c = opts.get()
        row.swatch.color:SetColorTexture(c[1], c[2], c[3], c[4])
        row:RefreshInherit()
    end
    function row:SetEnabled(on) row.swatch:SetEnabled(on); dimRow(row, on) end
    return row
end

-- Icon --------------------------------------------------------------------

-- An icon row: the current icon on a button; a click opens a grid of the
-- game's macro icons (spells, then items, as the macro window offers
-- them), the wheel scrolls it. The first cell is opts.default (value 0).
-- The value is the icon's file ID.
Widgets.ICON_COLS, Widgets.ICON_ROWS, Widgets.ICON_CELL = 10, 6, 30
local iconGrid, iconList

-- The macro window's icons, read once.
function Widgets.IconList()
    if iconList then return iconList end
    iconList = {}
    if GetMacroIcons then GetMacroIcons(iconList) end
    if GetMacroItemIcons then GetMacroItemIcons(iconList) end
    return iconList
end

local function closeIconGrid()
    if iconGrid then iconGrid:Hide() end
end
Widgets.CloseIconGrid = closeIconGrid
ns.On("PLAYER_REGEN_DISABLED", closeIconGrid)

local function iconCount() return #Widgets.IconList() + 1 end
local function maxIconRow()
    return math.max(0, math.ceil(iconCount() / Widgets.ICON_COLS) - Widgets.ICON_ROWS)
end

-- Cell n (1: the default) shows icon n - 1 of the list.
local function iconAt(n, owner)
    if n == 1 then return 0, owner.opts.default end
    local icon = Widgets.IconList()[n - 1]
    return icon, icon
end

local function renderIconGrid()
    local g = iconGrid
    local current = g.owner.opts.get()
    for i, cell in ipairs(g.cells) do
        local n = g.offset * Widgets.ICON_COLS + i
        if n <= iconCount() then
            local value, texture = iconAt(n, g.owner)
            cell.value = value
            cell.icon:SetTexture(texture)
            Style.SetBorderColor(cell, value == current and "accent" or "border")
            cell:Show()
        else
            cell.value = nil
            cell:Hide()
        end
    end
end

local function createIconGrid()
    local g = CreateFrame("Frame", nil, UIParent)
    g:SetFrameStrata("FULLSCREEN_DIALOG")
    g:SetClampedToScreen(true)
    g:EnableMouse(true)
    g:EnableMouseWheel(true)
    Style.Fill(g, "panel")
    Style.Border(g)
    local size, gap = Widgets.ICON_CELL, 2
    g:SetSize(Widgets.ICON_COLS * (size + gap) + 6, Widgets.ICON_ROWS * (size + gap) + 6)
    g.cells = {}
    for i = 1, Widgets.ICON_COLS * Widgets.ICON_ROWS do
        local cell = CreateFrame("Button", nil, g)
        cell:SetSize(size, size)
        local col, line = (i - 1) % Widgets.ICON_COLS, math.floor((i - 1) / Widgets.ICON_COLS)
        cell:SetPoint("TOPLEFT", g, "TOPLEFT", 4 + col * (size + gap), -4 - line * (size + gap))
        Style.Border(cell)
        cell.icon = cell:CreateTexture(nil, "ARTWORK")
        cell.icon:SetPoint("TOPLEFT", 1, -1)
        cell.icon:SetPoint("BOTTOMRIGHT", -1, 1)
        cell.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        cell:SetScript("OnClick", function(self)
            local owner = g.owner
            if self.value == nil or InCombatLockdown() then return end
            closeIconGrid()
            if self.value ~= owner.opts.get() then owner.opts.set(self.value) end
            owner:Refresh()
        end)
        g.cells[i] = cell
    end
    g.offset = 0
    g:SetScript("OnMouseWheel", function(_, delta)
        g.offset = math.max(0, math.min(maxIconRow(), g.offset - delta))
        renderIconGrid()
    end)
    g:SetScript("OnEvent", function()
        if not g:IsMouseOver() and not g.owner.swatch:IsMouseOver() then closeIconGrid() end
    end)
    g:SetScript("OnKeyDown", onListKeyDown)
    g:SetScript("OnHide", function(self)
        self:UnregisterEvent("GLOBAL_MOUSE_DOWN")
        self:EnableKeyboard(false)
        self.owner = nil
    end)
    g:Hide()
    iconGrid = g
    Widgets.iconGrid = g
end

local function openIconGrid(row)
    if not iconGrid then createIconGrid() end
    if iconGrid:IsShown() and iconGrid.owner == row then return closeIconGrid() end
    if InCombatLockdown() then return end
    iconGrid.owner = row
    -- Open on the row of the current icon.
    local index = 1
    local current = row.opts.get()
    for i, icon in ipairs(Widgets.IconList()) do
        if icon == current then index = i + 1 break end
    end
    iconGrid.offset = math.max(0, math.min(maxIconRow(), math.floor((index - 1) / Widgets.ICON_COLS) - 1))
    iconGrid:ClearAllPoints()
    iconGrid:SetPoint("TOPLEFT", row.swatch, "BOTTOMLEFT", 0, -2)
    renderIconGrid()
    iconGrid:Show()
    iconGrid:RegisterEvent("GLOBAL_MOUSE_DOWN")
    iconGrid:EnableKeyboard(true)
end

function Widgets.Icon(parent, opts)
    local row = newRow(parent, opts)
    row.opts = opts
    local s = CreateFrame("Button", nil, row)
    s:SetSize(22, 22)
    s:SetPoint("LEFT", row, "LEFT", row.controlX or Widgets.CONTROL_X, 0)
    Style.Border(s, "muted")
    s.icon = s:CreateTexture(nil, "ARTWORK")
    s.icon:SetPoint("TOPLEFT", 1, -1)
    s.icon:SetPoint("BOTTOMRIGHT", -1, 1)
    s.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    s:SetScript("OnEnter", function(self) Style.SetBorderColor(self, "accent") end)
    s:SetScript("OnLeave", function(self) Style.SetBorderColor(self, "muted") end)
    s:SetScript("OnClick", function() openIconGrid(row) end)
    trackHover(row, s)
    row.swatch = s
    row:SetScript("OnHide", function(self)
        if iconGrid and iconGrid.owner == self then closeIconGrid() end
    end)
    function row:Refresh()
        local v = opts.get()
        s.icon:SetTexture(v ~= 0 and v or opts.default)
        if iconGrid and iconGrid.owner == row then renderIconGrid() end
        row:RefreshInherit()
    end
    function row:SetEnabled(on)
        if not on and iconGrid and iconGrid.owner == row then closeIconGrid() end
        s:SetEnabled(on)
        dimRow(row, on)
    end
    return row
end

-- Button --------------------------------------------------------------------

local BUTTON_H = 24

local function paintButton(button, hovered, pressed)
    if not button:IsEnabled() then
        button.skin:SetArt("Button")
        Style.Paint(button.text, "muted"); Style.SetBorderColor(button, "muted")
        return
    end
    button.skin:SetArt(pressed and "ButtonPressed" or hovered and "ButtonHover" or "Button")
    Style.Paint(button.text, hovered and "accent" or "text")
    Style.SetBorderColor(button, "accent")
end

function Widgets.Button(parent, opts)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(opts.width or 120, BUTTON_H)
    controlBox(button, "Button")
    button:SetScript("OnMouseDown", function(self) if self:IsEnabled() then paintButton(self, true, true) end end)
    button:SetScript("OnMouseUp", function(self) paintButton(self, self:IsMouseOver()) end)
    button.text = Style.Text(button, 12, "text")
    button.text:SetPoint("CENTER")
    button.text:SetText(opts.text)
    paintButton(button, false)
    button:SetScript("OnClick", function() opts.onClick() end)
    button:SetScript("OnEnter", function(self) paintButton(self, true) end)
    button:SetScript("OnLeave", function(self) paintButton(self, false) end)
    -- Keep the native enable state (it blocks clicks) and repaint with it.
    local nativeSetEnabled = button.SetEnabled
    function button:SetEnabled(on)
        nativeSetEnabled(self, on)
        paintButton(self, false)
    end
    return button
end

-- Key button ----------------------------------------------------------------
-- Shows a key; a click takes the next key pressed, with its modifiers, as
-- the client names it ("CTRL-SHIFT-F"), and hands it to opts.set (false:
-- refused, the border flashes). Escape or a click ends it unchanged, a
-- right click clears the key. The frame takes the keyboard only while it
-- waits, and never in combat: SetEnabled(false) ends it.

local MODIFIER_KEYS = { LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true, LALT = true, RALT = true }
local MOUSE_KEYS = { MiddleButton = "BUTTON3", Button4 = "BUTTON4", Button5 = "BUTTON5" }

local function heldModifiers()
    return (IsAltKeyDown() and "ALT-" or "") .. (IsControlKeyDown() and "CTRL-" or "")
        .. (IsShiftKeyDown() and "SHIFT-" or "")
end

-- opts: get, set, width. Placed by the caller. button.Commit(text) stores
-- a key, button.ShowValue() shows the stored one.
function Widgets.KeyButton(parent, opts)
    local button = Widgets.Button(parent, { text = "", width = opts.width or Widgets.CONTROL_W, onClick = function() end })
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    local waiting = false
    local onKeyDown, onWheel

    function button.ShowValue()
        if waiting then return end
        local key = opts.get() or ""
        button.text:SetText(key ~= "" and key or L.KEY_BUTTON_NONE)
    end
    local function stop()
        if not waiting then return end
        waiting = false
        button:SetScript("OnKeyDown", nil)
        button:SetScript("OnMouseWheel", nil)
        button:EnableKeyboard(false)
        button:EnableMouseWheel(false)
        button:UnregisterEvent("GLOBAL_MOUSE_DOWN")
        button.ShowValue()
    end
    function button.Commit(text)
        stop()
        if opts.set(text) == false then flashError(button) end
        button.ShowValue()
    end
    function button.IsWaiting() return waiting end

    local function start()
        -- A text box holding the focus would get the key instead.
        local focus = rawget(_G, "GetCurrentKeyBoardFocus") and GetCurrentKeyBoardFocus()
        if focus then focus:ClearFocus() end
        waiting = true
        button.text:SetText(L.KEY_BUTTON_PROMPT)
        -- Set only while waiting: a key script switches the keyboard on, and
        -- the client gives a key to the topmost such button, waiting or not
        -- (Key 4 waited, Key 9 took the key).
        button:SetScript("OnKeyDown", onKeyDown)
        button:SetScript("OnMouseWheel", onWheel)
        button:EnableKeyboard(true)
        button:EnableMouseWheel(true)
        button:RegisterEvent("GLOBAL_MOUSE_DOWN")
    end
    button:SetScript("OnClick", function(_, mouse)
        if waiting then
            stop()
        elseif mouse == "RightButton" then
            button.Commit("")
        else
            start()
        end
    end)
    onKeyDown = function(_, key)
        if key == "ESCAPE" then
            stop()
        elseif not MODIFIER_KEYS[key] then
            button.Commit(heldModifiers() .. key)
        end
    end
    button:SetScript("OnMouseDown", function(_, mouse)
        if waiting and MOUSE_KEYS[mouse] then button.Commit(heldModifiers() .. MOUSE_KEYS[mouse]) end
    end)
    onWheel = function(_, delta)
        button.Commit(heldModifiers() .. (delta > 0 and "MOUSEWHEELUP" or "MOUSEWHEELDOWN"))
    end
    button:SetScript("OnEvent", function(self)
        if not self:IsMouseOver() then stop() end
    end)
    button:SetScript("OnHide", stop)
    button:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(L.KEY_BUTTON_TIP, 1, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    button:HookScript("OnLeave", function(self)
        if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    local setEnabled = button.SetEnabled
    function button:SetEnabled(on)
        if not on then stop() end
        setEnabled(self, on)
    end
    button.ShowValue()
    return button
end

-- A row with a key button across the control column.
function Widgets.KeyInput(parent, opts)
    local row = newRow(parent, opts)
    local button = Widgets.KeyButton(row, opts)
    if not opts.width then button:SetWidth(row.controlWidth) end
    button:SetPoint("LEFT", row, "LEFT", row.controlX or Widgets.CONTROL_X, 0)
    button:SetHeight(FIELD_H)
    trackHover(row, button)
    row.keyBox = button
    function row:Refresh()
        button.ShowValue()
        row:RefreshInherit()
    end
    function row:SetEnabled(on)
        button:SetEnabled(on)
        dimRow(row, on)
    end
    return row
end

-- TextArea ------------------------------------------------------------------

local AREA_PADDING = 6
local WHEEL_STEP = 20

-- Keeps the cursor line inside the visible part of the scroll frame.
local function followCursor(scroll, y, lineHeight)
    local top, view = -y, scroll:GetHeight()
    local current = scroll:GetVerticalScroll()
    if top < current then
        scroll:SetVerticalScroll(top)
    elseif top + lineHeight > current + view then
        scroll:SetVerticalScroll(top + lineHeight - view)
    end
end

local function newAreaScroll(area)
    local scroll = CreateFrame("ScrollFrame", nil, area)
    scroll:SetPoint("TOPLEFT", AREA_PADDING, -AREA_PADDING)
    scroll:SetPoint("BOTTOMRIGHT", -AREA_PADDING, AREA_PADDING)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        local v = self:GetVerticalScroll() - delta * WHEEL_STEP
        self:SetVerticalScroll(math.max(0, math.min(self:GetVerticalScrollRange(), v)))
    end)
    return scroll
end

local function newAreaEdit(area, scroll, width)
    local edit = CreateFrame("EditBox", nil, scroll)
    edit:SetMultiLine(true)
    edit:SetAutoFocus(false)
    edit:SetMaxLetters(0)
    edit:SetFont(fontPath(), 12, "")
    Style.Paint(edit, "text")
    edit:SetWidth(width - 2 * AREA_PADDING)
    edit:SetHeight(1)
    scroll:SetScrollChild(edit)
    edit:SetScript("OnEscapePressed", edit.ClearFocus)
    edit:SetScript("OnCursorChanged", function(_, _, y, _, h) followCursor(scroll, y, h) end)
    return edit
end

-- Read-only areas hold export strings: focus selects everything for a quick
-- copy, and typing is undone.
local function makeReadOnly(area, edit)
    edit:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
    edit:SetScript("OnEditFocusLost", function(self) self:HighlightText(0, 0) end)
    edit:SetScript("OnTextChanged", function(self, userInput)
        if not userInput then return end
        self:SetText(area.value or "")
        self:HighlightText()
    end)
end

function Widgets.TextArea(parent, opts)
    local area = CreateFrame("Frame", nil, parent)
    area:SetSize(opts.width, opts.height)
    controlBox(area)
    local scroll = newAreaScroll(area)
    local edit = newAreaEdit(area, scroll, opts.width)
    area.scroll, area.edit = scroll, edit
    area:SetScript("OnSizeChanged", function(_, width)
        edit:SetWidth(math.max(1, width - 2 * AREA_PADDING))
    end)
    area:EnableMouse(true)
    area:SetScript("OnMouseDown", function() edit:SetFocus() end)
    if opts.readOnly then makeReadOnly(area, edit) end

    function area:SetText(s)
        area.value = s
        edit:SetText(s)
        edit:SetCursorPosition(0)
        scroll:SetVerticalScroll(0)
    end
    function area:GetText() return edit:GetText() end
    return area
end

-- Header --------------------------------------------------------------------

local HEADER_ICON, HEADER_LINE_H = 18, 6

-- icon (optional): a gold art name from Options/GoldArt.lua, or any texture
-- (path or file ID, e.g. a spell icon).
function Widgets.Header(parent, text, icon)
    local row = CreateFrame("Frame", nil, parent)
    row:SetHeight(Widgets.ROW_H)
    row.label = Style.Text(row, 14, "accent")
    row.label:SetText(text)
    local x = LABEL_X
    if icon then
        local t
        if ns.GoldArt[icon] then
            t = Style.Image(row, icon, "ARTWORK", HEADER_ICON, HEADER_ICON)
        else
            t = row:CreateTexture(nil, "ARTWORK")
            t:SetTexture(icon)
            t:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            t:SetSize(HEADER_ICON, HEADER_ICON)
        end
        t:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", LABEL_X, 6)
        row.icon = t
        x = LABEL_X + HEADER_ICON + 6
    end
    row.label:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", x, 8)
    row.line = CreateFrame("Frame", nil, row)
    row.line:SetHeight(HEADER_LINE_H)
    row.line:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", LABEL_X, 1)
    row.line:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -LABEL_X, 1)
    Style.Slice(row.line, "HeaderLine", "ARTWORK")
    function row:Refresh() end
    function row:SetEnabled() end
    return row
end
