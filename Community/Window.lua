local _, ns = ...

local G, L, W, S, Chrome = ns.Community, ns.L, ns.Widgets, ns.Style, ns.Chrome
local Gallery = {}
ns.Gallery = Gallery

local DISCUSSIONS = "https://github.com/StephanRosin/forever-unit-frames/discussions/"
local URL = DISCUSSIONS .. "new?category=show-and-tell"
local PER_PAGE, INSET = 3, 10
local trialBar, announcement, returnTab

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
    local fs = G.Active() and trialBar.notice or ns.Options.page.notice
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

local function try(card, size)
    local raid = card.entry.raid
    if not trialBar then buildTrial() end
    local ok, name, backup = G.Try(card.entry, size)
    if not ok then message(name); return end
    returnTab = ns.Options.currentTab
    ns.Options.Close()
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
local function source(page, entry)
    W.CloseList()
    page.notice:SetText(L.COMMUNITY_SOURCE:format(entry.name))
    S.Paint(page.notice, "accent")
    page.link:SetText(DISCUSSIONS .. entry.discussion)
    page.link:Show()
    page.link.edit:SetFocus()
    page.link.edit:HighlightText()
end

local function createCard(page, i)
    local row = CreateFrame("Frame", nil, page)
    row:SetPoint("TOPLEFT", page, "TOPLEFT", INSET, -38 - (i - 1) * page.rowHeight)
    row:SetSize(page.width - 2 * INSET, page.rowHeight - 6)
    S.Fill(row, "panel")
    S.Border(row)
    local canvas = CreateFrame("Frame", nil, row)
    canvas:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 6, 6)
    S.Fill(canvas, "bg")
    row.canvas = canvas
    local inset = math.floor((page.rowHeight - 120) / 3)
    row.title = text(row, 0, inset + 9, 250, 15, "accent")
    row.by = text(row, 0, inset + 29, 250, 12, "muted")
    row.description = text(row, 0, inset + 48, 250, 12, "text")
    row.note = text(row, 0, inset + 86, 390, 11, "accent")
    local x = row:GetWidth() - 146
    row.try = button(row, L.COMMUNITY_TRY, 136, x, inset + 15, function() try(row, page.size) end)
    row.source = button(row, "", 136, x, inset + 48, function() source(page, row.entry) end)
    return row
end

local function showCard(page, card, entry, large)
    card.entry = entry
    card:SetShown(entry ~= nil)
    if not entry then return end
    local height = page.rowHeight * (large and PER_PAGE or 1) - 6
    local previewWidth = large and card:GetWidth() - 12 or 172 + math.floor((page.width - 608) * 2 / 3)
    local header = large and 110 + math.floor((page.rowHeight - 120) / 3) or 0
    card:SetHeight(height)
    card.canvas:SetSize(previewWidth, height - header - 12)
    local x = large and 12 or previewWidth + 14
    for _, fs in ipairs({ card.title, card.by, card.description, card.note }) do
        local _, _, _, _, y = fs:GetPoint(1)
        fs:ClearAllPoints()
        fs:SetPoint("TOPLEFT", card, "TOPLEFT", x, y)
        fs:SetWidth(card:GetWidth() - x - (fs == card.note and 10 or 152))
    end
    local view = G.View(entry, page.size)
    card.title:SetText(entry.name)
    card.source.text:SetText("GitHub  #" .. entry.discussion)
    local names = LOCALIZED_CLASS_NAMES_MALE or {}
    local label = entry.class and (names[entry.class] or entry.class) or L.COMMUNITY_ALL
    card.by:SetText(label .. "  /  " .. entry.author)
    local desc = entry.description
    card.description:SetText(desc and (desc[ns.Locale.Current()] or desc.enUS) or L["COMMUNITY_" .. entry.key])
    card.canvas:SetShown(view ~= nil)
    card.try:SetEnabled(view ~= nil and not InCombatLockdown())
    if not view then card.note:SetText(L.COMMUNITY_INVALID); return end
    G.Draw(card.canvas, view)
    local media = G.Missing(view.profile, entry.raid)
    if view.moved then media = (media ~= "" and media .. "   /   " or "") .. L.COMMUNITY_MOVED end
    card.note:SetText(media)
end

local function picker(page, width, x, items, get, set)
    local b = W.DropdownButton(field(page, x, 7, width), { width = width, items = items, get = get, set = set })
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

local function copyField(page, label, y, height)
    local area = W.TextArea(page, { width = page.width - 32, height = height, readOnly = true })
    area:SetPoint("TOPLEFT", page, "TOPLEFT", 16, -y - 28)
    text(page, 16, y + 4, 388, 14, "accent"):SetText(label)
    area.select = button(page, L.COMMUNITY_SELECT, 168, page.width - 184, y, function()
        area.edit:SetFocus()
        area.edit:HighlightText()
    end)
    return area
end

local function sharingPane(page)
    text(page, 16, 12, page.width - 32, 13, "text"):SetText(L.COMMUNITY_COPY)
    page.link = copyField(page, "GitHub  /  Show and tell", 62, 38)
    page.link:SetText(URL)
    local extra = math.floor((page.height - 452) / 2)
    page.unit = copyField(page, L.COMMUNITY_UNITS, 144, 74 + extra)
    page.raid = copyField(page, L.COMMUNITY_RAIDS .. "  /  5 · 10 · 20 · 40", 262 + extra, 74 + extra)
    text(page, 16, 384 + 2 * extra, page.width - 32, 13, "muted"):SetText(L.COMMUNITY_SCREENSHOT)
    page.onShow = function()
        page.unit:SetText(G.ShareCode(false))
        page.raid:SetText(G.ShareCode(true))
    end
end

local function refresh(page)
    local entries = G.Filter(page.isRaid, page.class)
    local last = math.max(1, math.ceil(#entries / PER_PAGE))
    page.index = math.max(1, math.min(page.index, last))
    for i, row in ipairs(page.cards) do
        showCard(page, row, entries[(page.index - 1) * PER_PAGE + i], page.isRaid and #entries == 1)
    end
    page.empty:SetShown(#entries == 0)
    page.classes:Refresh()
    if page.sizes then page.sizes:Refresh() end
    page.prev:SetShown(last > 1)
    page.next:SetShown(last > 1)
    page.prev:SetEnabled(page.index > 1)
    page.next:SetEnabled(page.index < last)
    page.counter:SetText(last > 1 and page.index .. "/" .. last or "")
    page.link:Hide()
    S.Paint(page.notice, "muted")
    page.notice:SetText(InCombatLockdown() and L.PROFILE_COMBAT or L.COMMUNITY_HINT)
end

local function browsingPane(page, raid)
    page.isRaid, page.index, page.size = raid, 1, 20
    page.classes = picker(page, 186, INSET, classes, function() return page.class or "ALL" end,
        function(v) page.class = v ~= "ALL" and v or nil; page.index = 1; refresh(page) end)
    if raid then
        page.sizes = picker(page, 80, 206, sizes, function() return page.size end,
            function(v) page.size = v; refresh(page) end)
    end
    page.prev = button(page, "<", 38, page.width - 138, 7, function() page.index = page.index - 1; refresh(page) end)
    page.next = button(page, ">", 38, page.width - 48, 7, function() page.index = page.index + 1; refresh(page) end)
    page.counter = text(page, page.width - 100, 12, 52, 12, "text")
    page.counter:SetJustifyH("CENTER")
    page.rowHeight = math.floor((page.height - 92) / PER_PAGE)
    page.cards = {}
    for i = 1, PER_PAGE do page.cards[i] = createCard(page, i) end
    page.notice = text(page, INSET, page.height - 52, page.width - 2 * INSET, 12, "muted")
    page.link = W.TextArea(page, { width = page.width - 2 * INSET, height = 30, readOnly = true })
    page.link:SetPoint("TOPLEFT", page, "TOPLEFT", INSET, 35 - page.height)
    page.empty = text(page, INSET, 138, page.width - 2 * INSET, 15, "text")
    page.empty:SetText(L.COMMUNITY_EMPTY)
    page.empty:SetJustifyH("CENTER")
    page.onShow = function() refresh(page) end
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

function Gallery.DismissAnnouncement()
    if announcement then announcement:Hide() end
end

function Gallery.Open(isRaid)
    if not ForeverUnitFramesDB or not ns.Config.Profile() or not ns.RaidConfig.Profile() then return end
    if G.Active() then
        if trialBar then minimize(false); trialBar:Show() end
        return
    end
    ns.RaidOptions.Close()
    ns.Options.Open("community", isRaid and "communityRaid" or "communityUnits")
end

function Gallery.Build(page, id, width, height)
    page.width, page.height, page.rows = width, height - 2, {}
    if id == "communityShare" then sharingPane(page)
    else browsingPane(page, id == "communityRaid") end
    if not ForeverUnitFramesDB then return end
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
    if not G.Active() and returnTab then
        local tab = returnTab
        returnTab = nil
        trialBar:Hide()
        ns.Options.Open("community", tab)
    end
end)

local function update()
    local page = ns.Options.page
    if ns.Options.IsOpen() and ns.Options.currentScope == "community" and page and page.cards then refresh(page) end
end
ns.On("PLAYER_REGEN_DISABLED", update)
ns.On("PLAYER_REGEN_ENABLED", update)
ns.Listen("PIXEL_GRID_CHANGED", update)
ns.Listen("LANGUAGE_CHANGED", function()
    if not G.Active() then trialBar = nil end
end)
