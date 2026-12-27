local _, ns = ...

local G, L, W, S, Chrome = ns.Community, ns.L, ns.Widgets, ns.Style, ns.Chrome
local Gallery = {}
ns.Gallery = Gallery

local URL = "https://github.com/StephanRosin/forever-unit-frames/discussions/categories/show-and-tell"
local WIDTH, HEIGHT, ROW, PER_PAGE = 820, 584, 138, 3
local window, trialBar
local raid, class, size, page = false, nil, 20, 1
local refresh

local function text(parent, x, y, width, font, color)
    local fs = S.Text(parent, font, color)
    fs:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
    fs:SetWidth(width)
    fs:SetJustifyH("LEFT")
    return fs
end

local function button(parent, label, width, x, y, click)
    local b = W.Button(parent, { text = label, width = width, onClick = click })
    b:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
    return b
end

local function shell(name, title, w, h, close)
    local f = CreateFrame("Frame", name, UIParent)
    f:Hide()
    f:SetSize(w, h)
    f:SetScale(math.min(1, (UIParent:GetWidth() - 12) / w, (UIParent:GetHeight() - 12) / h))
    f:SetFrameStrata("DIALOG")
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    Chrome.Window(f)
    f.bar = Chrome.TitleBar(f, { title = title, onClose = close })
    Chrome.RegisterForEscape(f)
    return f
end

local function field(parent, x, y, width)
    local row = CreateFrame("Frame", nil, parent)
    row:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
    row:SetSize(width, 24)
    row.hover = S.Fill(row, "hover")
    row.hover:Hide()
    return row
end

local function edit(parent, x, y, width, limit, read)
    local row = field(parent, x, y, width)
    local e = W.TextBox(row, { width = width, maxLetters = limit,
        get = read, set = function() return true end })
    e:ClearAllPoints()
    e:SetPoint("LEFT")
    -- Keep exactly what the player typed until the Save click.
    if limit then
        e:SetScript("OnEditFocusLost", function(self) self:HighlightText(0, 0) end)
        e:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    end
    e.ShowValue()
    return e
end

local function message(key)
    local fs = G.Active() and trialBar.notice or window.notice
    S.Paint(fs, "error")
    fs:SetText(L[key])
end

local function back()
    if not G.Active() then return end
    local ok, why = G.Back()
    if not ok then message(why) end
end

local function save()
    local ok, name, backup = G.Save(trialBar.name:GetText())
    if not ok then message(name); return end
    ns.Print(backup and L.COMMUNITY_SAVED:format(name, backup) or L.PROFILE_SAVED:format(name))
end

local function minimize(small)
    trialBar.small = small
    trialBar.controls:SetShown(not small)
    trialBar:SetSize(small and 344 or 700, small and 60 or 130)
    trialBar.minimize.text:SetText(small and "+" or "-")
end

local function buildTrial()
    trialBar = shell("ForeverUnitFramesCommunityTrial", L.COMMUNITY_TRIAL, 700, 130, back)
    Gallery.trialBar = trialBar
    trialBar:SetPoint("TOP", UIParent, "TOP", 0, -42)
    local controls = CreateFrame("Frame", nil, trialBar)
    trialBar.controls = controls
    controls:SetAllPoints()
    local b = W.Button(trialBar.bar, { text = "-", width = 34, onClick = function() minimize(not trialBar.small) end })
    b:SetPoint("RIGHT", trialBar.bar.close, "LEFT", -8, 0)
    trialBar.minimize = b
    trialBar.name = edit(controls, 30, 53, 244, 40, function() return trialBar.suggestion end)
    trialBar.back = button(controls, L.RAID_WIZARD_BACK, 112, 284, 53, back)
    trialBar.save = button(controls, "", 264, 406, 53, save)
    trialBar.notice = text(controls, 30, 87, 640, 12, "muted")
    trialBar:SetScript("OnHide", function()
        if G.Active() then
            if InCombatLockdown() then
                ns.AfterCombat("communityClose", back)
            else back() end
        end
    end)
end

local function try(card)
    if not trialBar then buildTrial() end
    local ok, name, backup = G.Try(card.entry, size)
    if not ok then message(name); return end
    window:Hide()
    trialBar.suggestion = name
    trialBar.name:SetMaxLetters(raid and ns.RaidTemplates.OWN_NAME_LETTERS or ns.UnitProfiles.NAME_LETTERS)
    trialBar.name.ShowValue()
    trialBar.save.text:SetText(raid and L.COMMUNITY_SAVE_RAID or L.COMMUNITY_SAVE_UNIT)
    S.Paint(trialBar.notice, "text")
    trialBar.notice:SetText(backup and L.COMMUNITY_KEEP:format(backup) or L.COMMUNITY_RETURN)
    minimize(false)
    trialBar:Show()
end

local function createCard(i)
    local row = CreateFrame("Frame", nil, window)
    row:SetPoint("TOPLEFT", window, "TOPLEFT", 28, -92 - (i - 1) * ROW)
    row:SetSize(WIDTH - 56, ROW - 8)
    S.Fill(row, "panel")
    S.Border(row)
    local canvas = CreateFrame("Frame", nil, row)
    canvas:SetPoint("LEFT", row, "LEFT", 8, 0)
    canvas:SetSize(252, 114)
    S.Fill(canvas, "bg")
    row.canvas = canvas
    row.title = text(row, 276, 12, 312, 16, "accent")
    row.by = text(row, 276, 34, 316, 12, "muted")
    row.description = text(row, 276, 55, 316, 12, "text")
    row.note = text(row, 276, 94, 470, 11, "accent")
    row.try = button(row, L.COMMUNITY_TRY, 148, 602, 46, function() try(row) end)
    return row
end

local function showCard(card, entry)
    card.entry = entry
    card:SetShown(entry ~= nil)
    if not entry then return end
    local large = raid and #G.Filter(raid, class) == 1
    card:SetHeight(large and 400 or ROW - 8)
    card.canvas:ClearAllPoints()
    card.canvas:SetPoint("BOTTOMLEFT", card, "BOTTOMLEFT", 8, 8)
    card.canvas:SetSize(large and 748 or 252, large and 274 or 114)
    for _, fs in ipairs({ card.title, card.by, card.description, card.note }) do
        local _, _, _, _, y = fs:GetPoint(1)
        fs:ClearAllPoints()
        fs:SetPoint("TOPLEFT", card, "TOPLEFT", large and 16 or 276, y)
        fs:SetWidth(large and 564 or (fs == card.note and 470 or 316))
    end
    local view = G.View(entry, size)
    card.title:SetText(entry.name)
    local names = LOCALIZED_CLASS_NAMES_MALE or {}
    local label = entry.class and (names[entry.class] or entry.class) or L.COMMUNITY_ALL
    card.by:SetText(label .. "  /  " .. entry.author .. "  #" .. entry.discussion)
    card.description:SetText(L["COMMUNITY_" .. entry.key])
    card.canvas:SetShown(view ~= nil)
    card.try:SetEnabled(view ~= nil and not InCombatLockdown())
    if not view then card.note:SetText(L.COMMUNITY_INVALID); return end
    G.Draw(card.canvas, view)
    local media = G.Missing(view.profile, raid)
    if view.moved then media = (media ~= "" and media .. "   /   " or "") .. L.COMMUNITY_MOVED end
    card.note:SetText(media)
end

local function selectTab(isRaid)
    raid, page = isRaid, 1
    refresh()
end

local function picker(width, x, items, get, set)
    local b = W.DropdownButton(field(window, x, 56, width), { width = width, items = items, get = get, set = set })
    b:ClearAllPoints()
    b:SetPoint("LEFT")
    return b
end

local function classes()
    local list = { { value = "ALL", text = L.COMMUNITY_ALL } }
    for _, token in ipairs(ns.Raid.Classes()) do
        list[#list + 1] = { value = token, text = (LOCALIZED_CLASS_NAMES_MALE or {})[token] or token }
    end
    return list
end

local function sizes()
    local list = {}
    for _, n in ipairs(ns.Raid.SIZES) do list[#list + 1] = { value = n, text = tostring(n) } end
    return list
end

local function create()
    window = shell("ForeverUnitFramesCommunity", L.COMMUNITY_TITLE, WIDTH, HEIGHT, function() window:Hide() end)
    Gallery.window = window
    window:SetPoint("CENTER")
    window.units = button(window, L.COMMUNITY_UNITS, 142, 28, 56, function() selectTab(false) end)
    window.raids = button(window, L.COMMUNITY_RAIDS, 142, 178, 56, function() selectTab(true) end)
    window.selected = Chrome.Line(window, "accent")
    window.selected:SetSize(134, 2)
    window.classes = picker(182, 330, classes, function() return class or "ALL" end,
        function(v) class = v ~= "ALL" and v or nil; page = 1; refresh() end)
    window.sizes = picker(80, 522, sizes, function() return size end, function(v) size = v; refresh() end)
    window.prev = button(window, "<", 38, 664, 56, function() page = page - 1; refresh() end)
    window.next = button(window, ">", 38, 754, 56, function() page = page + 1; refresh() end)
    window.page = text(window, 702, 61, 52, 12, "text")
    window.page:SetJustifyH("CENTER")
    window.cards = {}
    for i = 1, PER_PAGE do window.cards[i] = createCard(i) end
    window.notice = text(window, 30, 506, 760, 12, "muted")
    window.empty = text(window, 30, 146, 760, 15, "text")
    window.empty:SetText(L.COMMUNITY_EMPTY)
    window.empty:SetJustifyH("CENTER")
    window.link = edit(window, 204, 532, 586, nil, function() return URL end)
    button(window, L.COMMUNITY_SHARE, 168, 28, 532, function()
        window.link.ShowValue()
        window.link:SetFocus()
        window.link:HighlightText()
    end)
    window:SetScript("OnHide", W.CloseList)
end

function refresh()
    local entries = G.Filter(raid, class)
    local last = math.max(1, math.ceil(#entries / PER_PAGE))
    page = math.max(1, math.min(page, last))
    for i, row in ipairs(window.cards) do showCard(row, entries[(page - 1) * PER_PAGE + i]) end
    window.empty:SetShown(#entries == 0)
    window.classes:Refresh()
    window.sizes:SetShown(raid)
    window.sizes:Refresh()
    window.prev:SetShown(last > 1)
    window.next:SetShown(last > 1)
    window.prev:SetEnabled(page > 1)
    window.next:SetEnabled(page < last)
    window.page:SetText(last > 1 and page .. "/" .. last or "")
    window.selected:ClearAllPoints()
    window.selected:SetPoint("TOP", raid and window.raids or window.units, "BOTTOM", 0, -2)
    S.SetBorderColor(window.units, raid and "border" or "accent")
    S.SetBorderColor(window.raids, raid and "accent" or "border")
    S.Paint(window.notice, "muted")
    window.notice:SetText(InCombatLockdown() and L.PROFILE_COMBAT or L.COMMUNITY_HINT)
end

function Gallery.Open(isRaid)
    if G.Active() then
        if trialBar then minimize(false); trialBar:Show() end
        return
    end
    ns.Options.Close()
    ns.RaidOptions.Close()
    if not window then create() end
    class = nil
    selectTab(isRaid == true)
    window:Show()
end

function Gallery.Link(parent, isRaid)
    local row = CreateFrame("Frame", nil, parent)
    local b = W.Button(row, { text = L.COMMUNITY_TITLE, width = 230, onClick = function() Gallery.Open(isRaid) end })
    b:SetPoint("LEFT", row, "LEFT", 14, 0)
    function row:SetEnabled(on) b:SetEnabled(on) end
    function row:Refresh() end
    row.button = b
    return row
end

ns.Listen("COMMUNITY_TRIAL", function()
    if not G.Active() and trialBar then
        trialBar:Hide()
        window:Show()
        refresh()
    end
end)
local function update()
    if window and window:IsShown() then refresh() end
end
ns.On("PLAYER_REGEN_DISABLED", update)
ns.On("PLAYER_REGEN_ENABLED", update)
ns.Listen("PIXEL_GRID_CHANGED", update)
ns.Listen("LANGUAGE_CHANGED", function()
    local open = window and window:IsShown()
    if window then window:Hide() end
    window, trialBar = nil, nil
    if open then Gallery.Open(raid) end
end)
