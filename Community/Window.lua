local _, ns = ...

local G, L, W, S, Chrome = ns.Community, ns.L, ns.Widgets, ns.Style, ns.Chrome
local Gallery = {}
ns.Gallery = Gallery

local DISCUSSIONS = "https://github.com/StephanRosin/forever-unit-frames/discussions/"
local URL = DISCUSSIONS .. "new?category=show-and-tell"
local WIDTH, HEIGHT, ROW, PER_PAGE = 820, 584, 138, 3
local window, trialBar, announcement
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
    e:SetScript("OnEditFocusLost", function(self) self:HighlightText(0, 0) end)
    e:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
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

-- LaunchURL is restricted. Only offer links to the curated discussion
-- numbers, preselected for copying into the player's own browser.
local function source(entry)
    W.CloseList()
    window.notice:ClearAllPoints()
    window.notice:SetPoint("TOPLEFT", window.browse, "TOPLEFT", 30, -510)
    window.notice:SetText(L.COMMUNITY_SOURCE:format(entry.name))
    S.Paint(window.notice, "accent")
    window.link:SetText(DISCUSSIONS .. entry.discussion)
    window.link:Show()
    window.link.edit:SetFocus()
    window.link.edit:HighlightText()
end

local function createCard(i)
    local row = CreateFrame("Frame", nil, window.browse)
    row:SetPoint("TOPLEFT", window.browse, "TOPLEFT", 28, -92 - (i - 1) * ROW)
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
    row.try = button(row, L.COMMUNITY_TRY, 148, 602, 24, function() try(row) end)
    row.source = button(row, "", 148, 602, 58, function() source(row.entry) end)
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
    card.source.text:SetText("GitHub  #" .. entry.discussion)
    local names = LOCALIZED_CLASS_NAMES_MALE or {}
    local label = entry.class and (names[entry.class] or entry.class) or L.COMMUNITY_ALL
    card.by:SetText(label .. "  /  " .. entry.author)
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
    W.CloseList()
    window.sharing:Hide()
    window.browse:Show()
    raid, page = isRaid, 1
    refresh()
end

local function picker(width, x, items, get, set)
    local b = W.DropdownButton(field(window.browse, x, 56, width), { width = width, items = items, get = get, set = set })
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

local function markTab(tab)
    window.selected:ClearAllPoints()
    window.selected:SetPoint("TOP", tab, "BOTTOM", 0, -2)
    window.selected:SetSize(tab:GetWidth() - 8, 2)
    for _, b in ipairs({ window.units, window.raids, window.share }) do
        S.SetBorderColor(b, b == tab and "accent" or "border")
    end
end

local function copyField(parent, label, y, height)
    local area = W.TextArea(parent, { width = WIDTH - 64, height = height, readOnly = true })
    area:SetPoint("TOPLEFT", parent, "TOPLEFT", 32, -y - 30)
    text(parent, 32, y + 4, 540, 15, "accent"):SetText(label)
    area.select = button(parent, L.COMMUNITY_SELECT, 184, WIDTH - 216, y, function()
        area.edit:SetFocus()
        area.edit:HighlightText()
    end)
    return area
end

local function sharingPane()
    local pane = CreateFrame("Frame", nil, window)
    pane:SetAllPoints()
    text(pane, 32, 104, 756, 13, "text"):SetText(L.COMMUNITY_COPY)
    pane.link = copyField(pane, "GitHub  /  Show and tell", 148, 40)
    pane.link:SetText(URL)
    pane.unit = copyField(pane, L.COMMUNITY_UNITS, 236, 82)
    pane.raid = copyField(pane, L.COMMUNITY_RAIDS .. "  /  5 · 10 · 20 · 40", 368, 82)
    text(pane, 32, 506, 756, 13, "muted"):SetText(L.COMMUNITY_SCREENSHOT)
    return pane
end

local function share()
    W.CloseList()
    window.browse:Hide()
    local pane = window.sharing
    pane.unit:SetText(G.ShareCode(false))
    pane.raid:SetText(G.ShareCode(true))
    pane:Show()
    markTab(window.share)
end

local function create()
    window = shell("ForeverUnitFramesCommunity", L.COMMUNITY_TITLE, WIDTH, HEIGHT, function() window:Hide() end)
    Gallery.window = window
    window:SetPoint("CENTER")
    window.units = button(window, L.COMMUNITY_UNITS, 134, 28, 56, function() selectTab(false) end)
    window.raids = button(window, L.COMMUNITY_RAIDS, 134, 170, 56, function() selectTab(true) end)
    window.share = button(window, L.COMMUNITY_SHARE, 186, 312, 56, share)
    window.selected = Chrome.Line(window, "accent")
    window.sharing = sharingPane()
    local browse = CreateFrame("Frame", nil, window)
    window.browse = browse
    browse:SetAllPoints()
    window.classes = picker(184, 520, classes, function() return class or "ALL" end,
        function(v) class = v ~= "ALL" and v or nil; page = 1; refresh() end)
    window.sizes = picker(80, 712, sizes, function() return size end, function(v) size = v; refresh() end)
    window.prev = button(browse, "<", 38, 664, 528, function() page = page - 1; refresh() end)
    window.next = button(browse, ">", 38, 754, 528, function() page = page + 1; refresh() end)
    window.page = text(browse, 702, 533, 52, 12, "text")
    window.page:SetJustifyH("CENTER")
    window.cards = {}
    for i = 1, PER_PAGE do window.cards[i] = createCard(i) end
    window.notice = text(browse, 30, 522, 616, 13, "muted")
    window.link = W.TextArea(browse, { width = 616, height = 32, readOnly = true })
    window.link:SetPoint("TOPLEFT", browse, "TOPLEFT", 28, -530)
    window.empty = text(browse, 30, 146, 760, 15, "text")
    window.empty:SetText(L.COMMUNITY_EMPTY)
    window.empty:SetJustifyH("CENTER")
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
    markTab(raid and window.raids or window.units)
    window.link:Hide()
    window.notice:ClearAllPoints()
    window.notice:SetPoint("TOPLEFT", window.browse, "TOPLEFT", 30, -522)
    S.Paint(window.notice, "muted")
    window.notice:SetText(InCombatLockdown() and L.PROFILE_COMBAT or L.COMMUNITY_HINT)
end

-- Both signals are account-wide. Closing the login notice does not
-- dismiss the navigation highlight. Visiting the gallery dismisses both.
function Gallery.Highlight(b)
    if not ForeverUnitFramesDB or ForeverUnitFramesDB.communitySeen then return end
    b.glow = S.Fill(b, "accent")
    b.glow:SetAlpha(0.32)
    b.marker = Chrome.Line(b, "accent")
    b.marker:SetWidth(3)
    b.marker:SetPoint("TOPLEFT")
    b.marker:SetPoint("BOTTOMLEFT")
    local elapsed = 0
    b:SetScript("OnUpdate", function(_, dt)
        elapsed = elapsed + dt
        b.glow:SetAlpha(0.25 + 0.16 * math.cos(elapsed * 3))
    end)
end

function Gallery.Announce()
    if ns.NewsWindow.IsOpen() or G.Active() then return false end
    if not announcement then
        announcement = shell("ForeverUnitFramesCommunityNews", L.COMMUNITY_TITLE, 508, 202,
            function() announcement:Hide() end)
        Gallery.announcement = announcement
        announcement:SetPoint("CENTER", UIParent, "CENTER", 0, 60)
        text(announcement, 30, 60, 448, 14, "text"):SetText(L.COMMUNITY_ANNOUNCE)
        announcement.open = button(announcement, L.COMMUNITY_OPEN, 290, 30, 144, function() Gallery.Open() end)
        button(announcement, L.NEWS_CLOSE, 146, 332, 144, function() announcement:Hide() end)
    end
    announcement:Show()
    return announcement:IsVisible()
end

function Gallery.Close()
    if window then window:Hide() end
    if announcement then announcement:Hide() end
end

function Gallery.Open(isRaid)
    if not ForeverUnitFramesDB or not ns.Config.Profile() or not ns.RaidConfig.Profile() then return end
    if G.Active() then
        if trialBar then minimize(false); trialBar:Show() end
        return
    end
    if announcement then announcement:Hide() end
    ns.Options.Close()
    ns.RaidOptions.Close()
    if not window then create() end
    class = nil
    selectTab(isRaid == true)
    window:Show()
    ForeverUnitFramesDB.communitySeen = true
    local b = ns.Options.navButtons and ns.Options.navButtons.community
    if b and b.glow then
        b:SetScript("OnUpdate", nil)
        b.glow:Hide()
        b.marker:Hide()
    end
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
    if window and window:IsShown() and window.browse:IsShown() then refresh() end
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
