local _, ns = ...

-- The raid frames' setup wizard: a window that walks through the raid
-- frames in steps (role template, layout, healing and warnings,
-- click-casting, look, raid sizes, summary) and applies all of it as one
-- change (Raid/Templates.lua), which Undo takes back. It opens once by
-- itself: the first time the raid window opens for a character whose raid
-- profile nobody has changed, after the login loading screen
-- (ForeverUnitFramesDB.raidWizardSeen[character] remembers it); at any
-- time from the first row of the raid window's General tab and from the
-- Templates section on the Profiles page.
-- Its promises: nothing is set before Apply; click-casting only fills
-- empty slots, each one listed and ticked (a taken slot shows what it
-- keeps); a step with nothing for the class is skipped. For an untouched
-- profile the wizard suggests (the role from the class, all sizes, the
-- debuff row, the click preset ticked); once someone has changed it,
-- every choice starts at "keep", as a role template would overwrite their
-- work. Apply waits for the end of combat (its button is off in combat).
local Wizard = {}
ns.RaidWizard = Wizard

local Style, Widgets, Chrome, L = ns.Style, ns.Widgets, ns.Chrome, ns.L
local Templates, Page, RaidConfig, Raid = ns.RaidTemplates, ns.RaidTemplatesPage, ns.RaidConfig, ns.Raid
local Presets, Schema, RaidSettings = ns.RaidClickPresets, ns.RaidSchema, ns.RaidSettings

local WINDOW_NAME = "ForeverUnitFramesRaidWizard"
local WIDTH, HEIGHT, TITLE_SIZE, INSET, GAP, BUTTON_W = 580, 500, 14, 16, 8, 110
local TEXT_H, MAX_CLICKS, MAX_CORNERS = 48, 8, 5
Wizard.STEPS = { "role", "layout", "indicators", "healing", "clicks", "look", "sizes", "summary" }
-- Roles whose click and corner suggestions start ticked (untouched
-- profile only).
local HEALING_ROLES = { healer = true, dispel = true }
local KEEP = "KEEP"

-- The layout and healing step's choices: a setting each (or a pick that
-- sets several), its items, and the values an item sets.
Wizard.CELL_SIZES = { SMALL = { 72, 32 }, MEDIUM = { 96, 44 }, LARGE = { 120, 52 } }
Wizard.PICKS = {
    layout = {
        { id = "groupBy", key = "groupBy", values = { "GROUP", "CLASS", "ROLE", "NONE" } },
        { id = "blockDirection", key = "blockDirection", values = { "HORIZONTAL", "VERTICAL" } },
        { id = "cellSize", values = { "SMALL", "MEDIUM", "LARGE" } },
    },
    healing = {
        { id = "debuffs", key = "debuffRowMode", values = { "OFF", "PRIORITY", "IMPORTANT", "ALL" } },
        { id = "hotPrediction", key = "hotPrediction", values = { "ON", "OFF" } },
        { id = "lowManaWarn", key = "lowManaWarn", values = { "ON", "OFF" } },
    },
}

-- The settings a pick's value sets: { { key, value } }.
function Wizard.PickValues(id, value)
    if value == KEEP then return {} end
    if id == "cellSize" then
        local wh = Wizard.CELL_SIZES[value]
        return { { "cellWidth", wh[1] }, { "cellHeight", wh[2] } }
    elseif id == "debuffs" then
        if value == "OFF" then return { { "debuffRow", false } } end
        return { { "debuffRow", true }, { "debuffRowMode", value } }
    elseif value == "ON" or value == "OFF" then
        return { { id, value == "ON" } }
    end
    return { { id, value } }
end

local frame
local loadingDone = false   -- the login loading screen is gone
local inCombat = false
-- The choices: role and look template ids (KEEP: none), the sizes ("SIZE"
-- or "ALL") and the size meant by "SIZE", the picks by id, the click
-- preset and which of its slots are ticked, the binding card.
local choice = {}

-- Choices -----------------------------------------------------------------------------

local function resetChoices()
    local fresh = Wizard.Untouched()
    local role = fresh and Templates.SuggestRole() or KEEP
    choice = { role = role, look = KEEP, sizes = fresh and "ALL" or "SIZE",
        size = ns.RaidOptions.Size(), picks = {}, preset = "MODIFIERS", ticked = {},
        card = fresh }
    for _, list in pairs(Wizard.PICKS) do
        for _, pick in ipairs(list) do choice.picks[pick.id] = KEEP end
    end
    Wizard.DefaultTicks()
end

-- An untouched profile and a healing role: the preset's empty slots and
-- the HoT corners ticked (listed, to untick); else none. Again when the
-- role or the preset changes.
function Wizard.DefaultTicks()
    choice.ticked, choice.corners = {}, {}
    if not (Wizard.Untouched() and HEALING_ROLES[choice.role]) then return end
    for _, pair in ipairs((Presets.Plan(choice.preset))) do choice.ticked[pair[1]] = true end
    for _, c in ipairs(Wizard.Corners()) do
        if not c.taken then choice.corners[c.key] = true end
    end
end

-- The class's HoTs the spell book knows, one corner each (Raid/
-- TemplateData.lua): { key ("indicatorTopLeft"), spell, ids, taken (the
-- corner's spells in the size edited, when it has any) }.
function Wizard.Corners()
    local list = {}
    for _, hot in ipairs(Templates.HOTS[Templates.PlayerClass()] or {}) do
        local ids = Templates.SpellIDs(hot.spell)
        if ids then
            local key = "indicator" .. hot.indicator
            local now = RaidConfig.Get(Raid.Scope(choice.size or ns.RaidOptions.Size()), key .. "Spells")
            list[#list + 1] = { key = key, spell = hot.spell, ids = ids, taken = now ~= "" and now or nil }
        end
    end
    return list
end

-- The choices so far (tests read them).
function Wizard.Choice() return choice end

-- The steps for this class: click-casting only with a preset for it,
-- the corners only with a HoT it knows.
function Wizard.Steps()
    local list = {}
    for _, id in ipairs(Wizard.STEPS) do
        local skip = (id == "clicks" and #Presets.For() == 0) or (id == "indicators" and #Wizard.Corners() == 0)
        if not skip then list[#list + 1] = id end
    end
    return list
end

local function sizes()
    if choice.sizes == "ALL" then return Raid.SIZES end
    return { choice.size }
end

local function sizesText()
    if choice.sizes == "ALL" then return L.RAID_TEMPLATE_ALL end
    return Page.SizeText(choice.size)
end

-- The preset's plan: { key, binding } for the empty slots, and the taken
-- slots ({ key }).
local function plan()
    local list, taken, _, bound = Presets.Plan(choice.preset)
    return list, taken, bound
end

local function tickedBindings()
    local list = {}
    for _, pair in ipairs((plan())) do
        if choice.ticked[pair[1]] == true then list[#list + 1] = pair end
    end
    return list
end

-- The picks' settings, per size (the later ones win over templates).
local function pickChanges()
    local values = {}
    for _, step in ipairs({ "layout", "healing" }) do
        for _, pick in ipairs(Wizard.PICKS[step]) do
            for _, pair in ipairs(Wizard.PickValues(pick.id, choice.picks[pick.id])) do values[#values + 1] = pair end
        end
    end
    local changes = {}
    if #values == 0 then return changes end
    for _, size in ipairs(sizes()) do changes[#changes + 1] = { scope = Raid.Scope(size), values = values } end
    return changes
end

-- The ticked corners, per size, where the corner is still empty there.
local function cornerChanges()
    local changes = {}
    for _, size in ipairs(sizes()) do
        local scope, values = Raid.Scope(size), {}
        for _, c in ipairs(Wizard.Corners()) do
            if choice.corners[c.key] and RaidConfig.Get(scope, c.key .. "Spells") == "" then
                values[#values + 1] = { c.key .. "Spells", c.ids }
                values[#values + 1] = { c.key .. "Own", true }
            end
        end
        if #values > 0 then changes[#changes + 1] = { scope = scope, values = values } end
    end
    return changes
end

local function clickChanges()
    local values = tickedBindings()
    if choice.card and RaidConfig.Get("general", "clickCard") ~= true then values[#values + 1] = { "clickCard", true } end
    if #values == 0 then return {} end
    return { { scope = "general", values = values } }
end

-- Everything Apply sets, as one change; nil when a template holds a
-- value this version refuses.
function Wizard.Changes()
    local parts = {}
    for _, id in ipairs({ choice.role, choice.look }) do
        if id ~= KEEP then
            local changes = Templates.Changes(Templates.Find(id), sizes())
            if not changes then return nil end
            parts[#parts + 1] = changes
        end
    end
    parts[#parts + 1] = pickChanges()
    parts[#parts + 1] = cornerChanges()
    parts[#parts + 1] = clickChanges()
    return Templates.Merge(parts)
end

-- A slot in words: its button's and its modifiers' ("Left button,
-- Shift-click").
function Wizard.SlotText(key)
    local slot = Raid.CLICK_SLOT_BY_KEY[key]
    for _, b in ipairs(Raid.CLICK_BUTTONS) do
        if b.button == slot.button then
            return L.RAID_WIZARD_SLOT:format(Schema.SectionTitle("click" .. b.name), Schema.Label(key))
        end
    end
    return key
end

-- A pick's value in words.
local function valueText(pick, value)
    if pick.id == "cellSize" or value == "ON" or value == "OFF" then return L["RAID_WIZARD_VALUE_" .. value] end
    return Schema.EnumText(RaidSettings.Get(pick.key), value)
end
Wizard.ValueText = valueText

-- What a pick is now, in the size edited ("Keep: Group").
local function currentText(pick)
    local get = function(key) return RaidConfig.Get(Raid.Scope(choice.size), key) end
    if pick.id == "cellSize" then return ("%d × %d"):format(get("cellWidth"), get("cellHeight")) end
    if pick.id == "debuffs" and get("debuffRow") ~= true then return L.RAID_WIZARD_VALUE_OFF end
    local v = get(pick.key)
    if type(v) == "boolean" then return L[v and "RAID_WIZARD_VALUE_ON" or "RAID_WIZARD_VALUE_OFF"] end
    return valueText(pick, v)
end

-- The summary's lines; a heading's lines indented under it.
local INDENT = "    "
function Wizard.SummaryLines()
    local lines = {}
    for _, id in ipairs({ choice.role, choice.look }) do
        if id ~= KEEP then
            lines[#lines + 1] = L.RAID_WIZARD_SUMMARY_TEMPLATE:format(Page.Title(Templates.Find(id)), sizesText())
        end
    end
    local picked = {}
    for _, step in ipairs({ "layout", "healing" }) do
        for _, pick in ipairs(Wizard.PICKS[step]) do
            local v = choice.picks[pick.id]
            if v ~= KEEP then
                picked[#picked + 1] = L.RAID_WIZARD_SUMMARY_CLICK:format(L["RAID_WIZARD_PICK_" .. pick.id], valueText(pick, v))
            end
        end
    end
    if #picked > 0 then
        lines[#lines + 1] = L.RAID_WIZARD_SUMMARY_SETTINGS:format(sizesText())
        for _, line in ipairs(picked) do lines[#lines + 1] = INDENT .. line end
    end
    local corners = {}
    for _, c in ipairs(Wizard.Corners()) do
        if choice.corners[c.key] and not c.taken then
            corners[#corners + 1] = INDENT .. L.RAID_WIZARD_SUMMARY_CLICK:format(Schema.SectionTitle(c.key),
                ns.ClickCast.SpellName(c.spell) or tostring(c.spell))
        end
    end
    if #corners > 0 then
        lines[#lines + 1] = L.RAID_WIZARD_SUMMARY_CORNERS:format(sizesText())
        for _, line in ipairs(corners) do lines[#lines + 1] = line end
    end
    local clicks = tickedBindings()
    if #clicks > 0 then
        lines[#lines + 1] = L.RAID_WIZARD_SUMMARY_CLICKS:format(#clicks)
        for _, c in ipairs(clicks) do
            lines[#lines + 1] = INDENT .. L.RAID_WIZARD_SUMMARY_CLICK:format(Wizard.SlotText(c[1]), Schema.BindingText(c[2], c[1]))
        end
    end
    if choice.card and RaidConfig.Get("general", "clickCard") ~= true then lines[#lines + 1] = L.RAID_WIZARD_SUMMARY_CARD end
    if #lines == 0 then lines[1] = L.RAID_WIZARD_SUMMARY_NOTHING end
    return lines
end

-- Window -------------------------------------------------------------------------------

local function stepText(parent)
    local text = Style.Text(parent, 11, "muted")
    text:SetPoint("TOPLEFT", parent, "TOPLEFT", INSET, -6)
    text:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -INSET, -6)
    text:SetJustifyH("LEFT")
    text:SetWordWrap(true)
    return text
end

local function placeRow(row, parent, index)
    row:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, -(TEXT_H + (index - 1) * Widgets.ROW_H))
    row:SetPoint("TOPRIGHT", parent, "TOPRIGHT", 0, -(TEXT_H + (index - 1) * Widgets.ROW_H))
    row:SetHeight(Widgets.ROW_H)
end

local function templateItems(list)
    local items = {}
    for _, t in ipairs(list) do items[#items + 1] = { value = t.id, text = Page.Title(t) } end
    items[#items + 1] = { value = KEEP, text = L.RAID_WIZARD_KEEP }
    return items
end

local function pickerPage(page, label, list, field)
    local row = Widgets.Dropdown(page, {
        label = label,
        items = function() return templateItems(list) end,
        get = function() return choice[field] end,
        set = function(v)
            choice[field] = v
            if field == "role" then Wizard.DefaultTicks() end
        end,
    })
    placeRow(row, page, 1)
    return row
end

local function sizesPage(page)
    local row = Widgets.Dropdown(page, {
        label = L.RAID_TEMPLATE_TARGET,
        items = function()
            return { { value = "SIZE", text = L.RAID_TEMPLATE_THIS_SIZE:format(Page.SizeText(choice.size)) },
                { value = "ALL", text = L.RAID_TEMPLATE_ALL } }
        end,
        get = function() return choice.sizes end,
        set = function(v) choice.sizes = v end,
    })
    placeRow(row, page, 1)
    return row
end

-- A step's picks: a dropdown each, its first item "keep" with what is
-- set now.
local function picksPage(page, step)
    local rows = {}
    for i, pick in ipairs(Wizard.PICKS[step]) do
        local row = Widgets.Dropdown(page, {
            label = L["RAID_WIZARD_PICK_" .. pick.id],
            items = function()
                local items = { { value = KEEP, text = L.RAID_WIZARD_KEEP_NOW:format(currentText(pick)) } }
                for _, v in ipairs(pick.values) do items[#items + 1] = { value = v, text = valueText(pick, v) } end
                return items
            end,
            get = function() return choice.picks[pick.id] end,
            set = function(v) choice.picks[pick.id] = v end,
        })
        placeRow(row, page, i)
        rows[pick.id] = row
    end
    return rows
end

-- The corner step: a row per HoT, ticked to put it on its corner; a
-- corner in use shows what it keeps, without a box.
local function cornerRows(page)
    local rows = {}
    for i = 1, MAX_CORNERS do
        local row
        row = Widgets.Checkbox(page, {
            label = "",
            get = function() return row.corner ~= nil and not row.corner.taken and choice.corners[row.corner.key] == true end,
            set = function(on) choice.corners[row.corner.key] = on end,
        })
        row.spell = Style.Text(row, 12, "text")
        row.spell:SetPoint("LEFT", row.box, "RIGHT", GAP, 0)
        placeRow(row, page, i)
        rows[i] = row
    end
    return rows
end

local function spellsText(list)
    local ids = Raid.SpellList(list) or {}
    return ids[1] and ns.ClickCast.SpellName(ids[1]) or list
end

local function renderCorners()
    local list = Wizard.Corners()
    for i, row in ipairs(Wizard.cornerRows) do
        local c = list[i]
        row.corner = c
        row:SetShown(c ~= nil)
        if c then
            row:SetLabel(Schema.SectionTitle(c.key))
            local name = ns.ClickCast.SpellName(c.spell) or tostring(c.spell)
            row.spell:SetText(c.taken and L.RAID_WIZARD_TAKEN:format(spellsText(c.taken)) or name)
            row:SetEnabled(not c.taken)
            row:Refresh()
        end
    end
end

-- The click step: the preset, a row per slot it fills (ticked to bind) or
-- leaves (taken: what it keeps, no box), the binding card.
local function clickRows(page)
    Wizard.presetPicker = Widgets.Dropdown(page, {
        label = L.RAID_CLICK_PRESET,
        items = function() return Presets.For() end,
        get = function() return choice.preset end,
        set = function(v)
            choice.preset = v
            local corners = choice.corners
            Wizard.DefaultTicks()
            choice.corners = corners
            Wizard.Render()
        end,
    })
    placeRow(Wizard.presetPicker, page, 1)
    local rows = {}
    for i = 1, MAX_CLICKS do
        local row
        row = Widgets.Checkbox(page, {
            label = "",
            get = function() return row.slot ~= nil and not row.taken and choice.ticked[row.slot] == true end,
            set = function(on) choice.ticked[row.slot] = on end,
        })
        row.spell = Style.Text(row, 12, "text")
        row.spell:SetPoint("LEFT", row.box, "RIGHT", GAP, 0)
        placeRow(row, page, i + 1)
        rows[i] = row
    end
    Wizard.cardBox = Widgets.Checkbox(page, {
        label = ns.RaidSchema.Label("clickCard"),
        get = function() return choice.card == true end,
        set = function(on) choice.card = on end,
    })
    placeRow(Wizard.cardBox, page, MAX_CLICKS + 2)
    return rows
end

local function renderClicks()
    local list, taken, bound = plan()
    local shown = {}
    for _, pair in ipairs(list) do shown[#shown + 1] = { slot = pair[1], binding = pair[2] } end
    for _, key in ipairs(taken) do
        shown[#shown + 1] = { slot = key, binding = RaidConfig.Get("general", key), taken = true }
    end
    for i, row in ipairs(Wizard.clickRows) do
        local e = shown[i]
        row.slot, row.taken = e and e.slot, e and e.taken
        row:SetShown(e ~= nil)
        if e then
            row:SetLabel(Wizard.SlotText(e.slot))
            local text = Schema.BindingText(e.binding, e.slot)
            row.spell:SetText(e.taken and L.RAID_WIZARD_TAKEN:format(text) or text)
            row:SetEnabled(not e.taken)
            row:Refresh()
        end
    end
    Wizard.presetPicker:Refresh()
    -- The card's row right under the slots.
    Wizard.cardBox:ClearAllPoints()
    placeRow(Wizard.cardBox, Wizard.pages.clicks, math.min(#shown, MAX_CLICKS) + 2)
    Wizard.cardBox:Refresh()
    local text = L.RAID_WIZARD_TEXT_clicks
    if #list == 0 then text = (#taken > 0 or #bound > 0) and L.RAID_WIZARD_TEXT_NO_CLICKS or L.RAID_WIZARD_TEXT_NO_SPELLS end
    Wizard.texts.clicks:SetText(text)
end

local function renderStep()
    if InCombatLockdown() then inCombat = true end
    local steps = Wizard.Steps()
    local step = steps[Wizard.step]
    for id, page in pairs(Wizard.pages) do page:SetShown(id == step) end
    frame.heading:SetText(L.RAID_WIZARD_STEP:format(Wizard.step, #steps, L["RAID_WIZARD_STEP_" .. step]))
    if step == "role" then
        Wizard.texts.role:SetText(L.RAID_WIZARD_TEXT_role:format(L["RAID_TEMPLATE_" .. Templates.SuggestRole()]))
    elseif step == "clicks" then
        renderClicks()
    elseif step == "indicators" then
        renderCorners()
    elseif step == "summary" then
        Wizard.summary:SetText(table.concat(Wizard.SummaryLines(), "\n"))
    end
    for _, row in ipairs({ Wizard.rolePicker, Wizard.lookPicker, Wizard.sizePicker }) do row:Refresh() end
    for _, rows in pairs(Wizard.pickRows) do
        for _, row in pairs(rows) do row:Refresh() end
    end
    Wizard.backButton:SetEnabled(Wizard.step > 1)
    Wizard.nextButton:SetShown(step ~= "summary")
    Wizard.applyButton:SetShown(step == "summary")
    Wizard.applyButton:SetEnabled(not inCombat)
end

Wizard.Render = renderStep

-- The step shown: its id.
function Wizard.Current()
    return Wizard.Steps()[Wizard.step]
end

function Wizard.Next()
    if Wizard.step < #Wizard.Steps() then
        Widgets.CloseList()
        Wizard.step = Wizard.step + 1
        renderStep()
    end
end

function Wizard.Back()
    if Wizard.step > 1 then
        Widgets.CloseList()
        Wizard.step = Wizard.step - 1
        renderStep()
    end
end

local function say(text)
    Wizard.message:SetText(text)
    Style.Paint(Wizard.message, "error")
end

-- Everything chosen, as one change; the window closes. False in combat,
-- or when a template is refused (the window says so, nothing is set).
function Wizard.Apply()
    if inCombat or InCombatLockdown() then return false end
    local changes = Wizard.Changes()
    if not changes or not Templates.ApplyChanges(changes) then
        say(L.RAID_TEMPLATE_REFUSED)
        return false
    end
    -- Nothing chosen sets nothing: no Undo to speak of.
    local any = false
    for _, c in ipairs(changes) do any = any or #c.values > 0 end
    ns.Print(any and L.RAID_WIZARD_DONE or L.RAID_WIZARD_SUMMARY_NOTHING)
    Wizard.Close()
    return true
end

local function button(parent, text, onClick)
    return Widgets.Button(parent, { text = text, width = BUTTON_W, onClick = onClick })
end

local function createFooter()
    local footer = Chrome.Footer(frame, { line = false })
    Wizard.cancelButton = button(footer, L.RAID_WIZARD_CANCEL, function() Wizard.Close() end)
    Wizard.cancelButton:SetPoint("LEFT", footer, "LEFT", INSET, 0)
    Wizard.nextButton = button(footer, L.RAID_WIZARD_NEXT, Wizard.Next)
    Wizard.nextButton:SetPoint("RIGHT", footer, "RIGHT", -INSET, 0)
    Wizard.applyButton = button(footer, L.RAID_TEMPLATE_APPLY, Wizard.Apply)
    Wizard.applyButton:SetPoint("RIGHT", footer, "RIGHT", -INSET, 0)
    Wizard.backButton = button(footer, L.RAID_WIZARD_BACK, Wizard.Back)
    Wizard.backButton:SetPoint("RIGHT", Wizard.nextButton, "LEFT", -GAP, 0)
    return footer
end

local function createPages(body)
    Wizard.pages, Wizard.texts = {}, {}
    for _, id in ipairs(Wizard.STEPS) do
        local page = CreateFrame("Frame", nil, body)
        page:SetAllPoints(body)
        Wizard.texts[id] = stepText(page)
        Wizard.pages[id] = page
    end
    Wizard.texts.look:SetText(L.RAID_WIZARD_TEXT_look)
    Wizard.texts.layout:SetText(L.RAID_WIZARD_TEXT_layout)
    Wizard.texts.healing:SetText(L.RAID_WIZARD_TEXT_healing)
    Wizard.texts.indicators:SetText(L.RAID_WIZARD_TEXT_indicators)
    Wizard.cornerRows = cornerRows(Wizard.pages.indicators)
    Wizard.pickRows = { layout = picksPage(Wizard.pages.layout, "layout"),
        healing = picksPage(Wizard.pages.healing, "healing") }
    Wizard.texts.sizes:SetText(L.RAID_WIZARD_TEXT_sizes)
    Wizard.texts.summary:SetText(L.RAID_WIZARD_TEXT_summary)
    Wizard.rolePicker = pickerPage(Wizard.pages.role, L.RAID_WIZARD_ROLE, Templates.ROLES, "role")
    Wizard.lookPicker = pickerPage(Wizard.pages.look, L.RAID_WIZARD_LOOK, Templates.LOOKS, "look")
    Wizard.sizePicker = sizesPage(Wizard.pages.sizes)
    Wizard.clickRows = clickRows(Wizard.pages.clicks)
    local summary = Style.Text(Wizard.pages.summary, 12, "text")
    summary:SetPoint("TOPLEFT", Wizard.pages.summary, "TOPLEFT", INSET, -TEXT_H)
    summary:SetPoint("TOPRIGHT", Wizard.pages.summary, "TOPRIGHT", -INSET, -TEXT_H)
    summary:SetJustifyH("LEFT")
    summary:SetWordWrap(true)
    Wizard.summary = summary
    local message = Style.Text(Wizard.pages.summary, 11, "error")
    message:SetPoint("BOTTOMLEFT", Wizard.pages.summary, "BOTTOMLEFT", INSET, GAP)
    message:SetPoint("BOTTOMRIGHT", Wizard.pages.summary, "BOTTOMRIGHT", -INSET, GAP)
    message:SetJustifyH("LEFT")
    message:SetWordWrap(true)
    Wizard.message = message
end

local function createWindow()
    frame = CreateFrame("Frame", WINDOW_NAME, UIParent)
    Wizard.frame = frame
    -- The gold frame around it (Chrome.FRAME_IN each side).
    frame:SetSize(WIDTH + 2 * Chrome.FRAME_IN, HEIGHT + 2 * Chrome.FRAME_IN)
    frame:SetFrameStrata("DIALOG")
    frame:SetToplevel(true)
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    frame:SetDontSavePosition(true)
    frame:EnableMouse(true)
    ns.Chrome.Window(frame)
    -- No line above the footer, no close cross (Cancel closes it).
    local bar = Chrome.TitleBar(frame, { title = L.RAID_WIZARD_TITLE, titleSize = TITLE_SIZE })
    frame.titleBar = bar
    frame.heading = Style.Text(frame, 12, "accent")
    frame.heading:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", INSET, -10)
    local footer = createFooter()
    local body = CreateFrame("Frame", nil, frame)
    body:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", 0, -30)
    body:SetPoint("BOTTOMRIGHT", footer, "TOPRIGHT", 0, 0)
    createPages(body)
    frame:SetScript("OnHide", function() Widgets.CloseList() end)
    frame:Hide()
    for _, name in ipairs(UISpecialFrames) do
        if name == WINDOW_NAME then return end
    end
    table.insert(UISpecialFrames, WINDOW_NAME)
end

-- Public API -----------------------------------------------------------------------------

function Wizard.IsOpen()
    return frame ~= nil and frame:IsShown()
end

-- Opens at the first step with the suggested choices.
function Wizard.Open()
    if not RaidConfig.Profile() then return end
    if not frame then createWindow() end
    resetChoices()
    Wizard.message:SetText("")
    Wizard.step = 1
    frame:ClearAllPoints()
    frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    frame:Show()
    renderStep()
end

function Wizard.Close()
    if frame then frame:Hide() end
end

-- Whether nobody has changed this character's raid profile.
function Wizard.Untouched()
    local profile = RaidConfig.Profile()
    if not profile then return false end
    for _, scope in ipairs(ns.RaidSettings.SCOPES) do
        if type(profile[scope]) == "table" and next(profile[scope]) ~= nil then return false end
    end
    return true
end

local function seenTable()
    local db = ForeverUnitFramesDB
    if type(db) ~= "table" then return nil end
    if type(db.raidWizardSeen) ~= "table" then db.raidWizardSeen = {} end
    return db.raidWizardSeen
end

-- The raid window opened: the wizard by itself, once per character, for
-- an untouched profile, after the login loading screen, out of combat
-- (a /reload in combat sends no PLAYER_REGEN_DISABLED: the lockdown is
-- asked too). Remembered only once it is seen: not while the interface
-- is hidden (as Core/News.lua).
function Wizard.MaybeOffer()
    if InCombatLockdown() then inCombat = true end
    if not loadingDone or inCombat or Wizard.IsOpen() or not Wizard.Untouched() then return end
    if not UIParent:IsShown() then return end
    local seen = seenTable()
    if not seen then return end
    local key = ns.RaidProfiles.CharKey()
    if seen[key] then return end
    Wizard.Open()
    if frame and frame:IsVisible() then seen[key] = true end
end

ns.Listen("RAID_WINDOW_OPENED", Wizard.MaybeOffer)
ns.On("LOADING_SCREEN_DISABLED", function() loadingDone = true end)
ns.On("PLAYER_REGEN_DISABLED", function()
    inCombat = true
    if Wizard.IsOpen() then renderStep() end
end)
ns.On("PLAYER_REGEN_ENABLED", function()
    inCombat = false
    if Wizard.IsOpen() then renderStep() end
end)
-- Every word is set when the window is built: a new language, a new one.
ns.Listen("LANGUAGE_CHANGED", function()
    if not frame then return end
    frame:Hide()
    frame, Wizard.frame = nil, nil
end)

-- The first row of the General tab: the wizard, under its own header.
ns.RaidOptions.TOP_ROWS.general = { function(page)
    local header = Widgets.Header(page, L.RAID_WIZARD_TITLE, ns.Options.HeaderIcon(page, "wizard"))
    header.isSection = true
    local row = Widgets.NewRow(page, { label = L.RAID_WIZARD_ROW, hint = L.RAID_WIZARD_HINT })
    local b = Widgets.Button(row, { text = L.RAID_WIZARD_OPEN, width = BUTTON_W, onClick = Wizard.Open })
    b:SetPoint("LEFT", row, "LEFT", Widgets.CONTROL_X, 0)
    Wizard.generalButton = b
    function row:Refresh() end
    function row:SetEnabled(on) b:SetEnabled(on) end
    return header, row
end }

-- The Templates section's button on the Profiles page (Raid/Options/
-- Templates.lua).
Page.MORE_ROWS[#Page.MORE_ROWS + 1] = function(page)
    local row = Widgets.NewRow(page, { label = L.RAID_WIZARD_TITLE, hint = L.RAID_WIZARD_HINT })
    local b = Widgets.Button(row, { text = L.RAID_WIZARD_OPEN, width = BUTTON_W, onClick = Wizard.Open })
    b:SetPoint("LEFT", row, "LEFT", Widgets.CONTROL_X, 0)
    Page.wizardButton = b
    function row:Refresh() end
    function row:SetEnabled(on) b:SetEnabled(on) end
    return row
end
