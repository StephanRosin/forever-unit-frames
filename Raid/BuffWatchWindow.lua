local _, ns = ...

-- The buff watch window: a small panel with a header (its title, a gear
-- for the settings) and, below a rule, a row per watched buff somebody
-- needs (Raid/BuffWatch.lua): its icon and, next to it, up to two lines
-- with those members' names (Raid/BuffWatchNames.lua), or "unknown" while
-- the client keeps auras secret. Each row is a secure action button: a click casts that buff on whoever needs it most
-- (BuffWatch.Best), its spell and unit set out of combat. It shows in a
-- group (or alone with buffSolo) while the raid frames are on and a buff is watched (with "only
-- when missing": while one is missing or running out), and in raid test
-- mode so it can be placed (solo: a block per watched buff, without
-- counts or names, so it has its size in a group); its own mover (the
-- raid window's lock), its top-left corner in the character's settings;
-- lifted or moved back inside the screen when it grows beyond it (the
-- setting stays).
--
-- The rows make the window protected: it is built, shown, hidden, sized
-- and moved only out of combat (ns.AfterCombat). As combat starts
-- (PLAYER_REGEN_DISABLED, before lockdown) the rows are emptied and the
-- texts grey: in combat the window shows its last state and casts
-- nothing; the first scan after combat brings it back.
local Window = {}
ns.RaidBuffWindow = Window

-- In the game: the first look (Options/ClassicStyle.lua), not the options windows' gold.
local L, Style, Panel, Data = ns.L, ns.ClassicStyle, ns.RaidPanel, ns.RaidBuffData
local Watch, SmartBuff, Names = ns.RaidBuffWatch, ns.SmartBuff, ns.RaidBuffNames

Window.NAME = "ForeverUnitFramesBuffWatch"
Window.PADDING, Window.LINE_GAP, Window.GAP = 6, 4, 4
-- Rows made at most (a paladin's six blessings).
Window.MAX_ROWS = 6
Window.POSITION_KEYS = { buffWatchX = "x", buffWatchY = "y" }
Window.rows = {}
-- Its position shows in the raid window like a panel's.
Panel.others[#Panel.others + 1] = Window

local function general(key) return ns.RaidConfig.Get("general", key) end

-- The measures that follow the settings: the width, and what grows with
-- the names' size (title, header, icon, rows). Read anew by Window.Size
-- and Window.Refresh, so the size told and the size drawn agree.
local function readMeasures()
    local size = general("buffWatchFontSize")
    Window.WIDTH, Window.NAME_SIZE, Window.TITLE_SIZE = general("buffWatchWidth"), size, size + 1
    Window.NAME_LINE_H, Window.HEADER_H, Window.ICON, Window.ROW_H = size + 3, size + 7, size + 7, size + 9
    Window.NAMES_INDENT = Window.ICON + Window.GAP
end

-- The font chosen; nil: automatic.
local function chosenFont()
    local name = general("buffWatchFont")
    return name ~= "" and name or nil
end

local function setNameFont(fs)
    ns.Texts.SetFont(fs, ns.Media.Font(chosenFont() or "Friz Quadrata"), Window.NAME_SIZE, "NONE")
end

-- The title on a theme's banner (Classic 2.0's slate band,
-- ThemeArt.Banner): gold, as on the quest log's.
local BANNER_GOLD = { 1, 0.82, 0 }

-- Whether the cells' theme puts the title on a banner (not mere stripes).
local function bannered()
    local art = ns.Themes.Spec(ns.RaidCell.Theme()).art
    return art ~= nil and art.banner ~= nil and art.bannerTile ~= true
end

-- Where the blocks start: below the header, or below the banner (title
-- plus padding above and below it) with the same gap.
function Window.Top()
    local header = Window.PADDING + Window.HEADER_H + Window.LINE_GAP
    return bannered() and header + Window.PADDING or header
end
local function testing() return ns.RaidTestMode ~= nil and ns.RaidTestMode.IsOn() end

-- Whether some member misses a watched buff or has it running out.
local function anyNeeded()
    for _, st in ipairs(Watch.state.entries) do
        if #st.needs > 0 then return true end
    end
    return false
end

-- Whether the window shows now.
function Window.Shown()
    if not (Panel.Enabled() and general("buffWatchShow")) then return false end
    if testing() then return true end
    if not Watch.Active() or #Watch.state.entries == 0 then return false end
    return not general("buffWatchOnlyMissing") or anyNeeded()
end

-- The rows' states: the watch's where somebody needs the buff or it cannot
-- be told; in test mode while the watch has none (solo), a preview per
-- watched buff ({ entry, preview = true }).
local function states()
    local entries, list = Watch.state.entries, {}
    if #entries == 0 and testing() then
        for i, entry in ipairs(Watch.Watched()) do list[i] = { entry = entry, preview = true } end
        return list
    end
    for _, st in ipairs(entries) do
        if st.unknown or #st.needs > 0 then list[#list + 1] = st end
    end
    return list
end

-- A buff's block: the icon's height holds the first name line, the others
-- add to it.
function Window.BlockHeight(lineCount)
    return Window.ROW_H + math.max(0, lineCount - 1) * Window.NAME_LINE_H
end

-- A text in the names' font, with the shadow Texts.SetFont keeps.
local function nameText(parent)
    local fs = Style.Text(parent, Window.NAME_SIZE, "text")
    ns.Texts.SetShadow(fs, true)
    return fs
end

-- Measures a text in the names' font; made on first use, as the mover asks
-- for the size before the window is built.
local scratch
local function measure(text)
    if not scratch then
        scratch = nameText(UIParent)
        scratch:Hide()
    end
    setNameFont(scratch)
    scratch:SetText(text)
    return scratch:GetStringWidth()
end

-- Test mode shows two sample names, so the window has a realistic size.
-- Built per call: the language can change while the window lives.
local function sampleItems()
    return {
        { name = L.RAID_BUFF_SAMPLE_MISSING, missing = true, left = -1, reach = true },
        { name = L.RAID_BUFF_SAMPLE_EXPIRING, missing = false, left = 120, reach = true },
    }
end

-- The lines next to the icon: the names, packed to the room there, or
-- "unknown". Size and render both ask here, so the height they use always
-- agrees.
local function linesOf(st)
    if st.unknown then return { L.RAID_BUFF_UNKNOWN } end
    local items = st.preview and sampleItems() or Names.Of(st)
    return Names.Pack(items, Window.WIDTH - 2 * Window.PADDING - Window.NAMES_INDENT, measure)
end

-- Its size: the header, a block per watched buff.
function Window.Size()
    readMeasures()
    local entries = states()
    local h = Window.Top() + Window.PADDING
    for i = 1, math.min(#entries, Window.MAX_ROWS) do
        h = h + Window.BlockHeight(#linesOf(entries[i]))
    end
    return Window.WIDTH, h
end

function Window.Reachable(axis, v)
    local w, h = Window.Size()
    return Panel.Reach(w, h, axis, v)
end

function Window.MoverSpec()
    return {
        scope = "general", config = ns.RaidConfig, xKey = "buffWatchX", yKey = "buffWatchY", id = "raidBuffWatch",
        group = "raid", alsoGroup = "units", point = "TOPLEFT", origin = "TOPLEFT", anchor = false, size = Window.Size,
        active = Window.Shown, clamp = Window.Reachable, label = function() return L.RAID_BUFF_WATCH_TITLE end,
    }
end

-- The settings key of a state's buff (a blessing entry: the blessings').
local function keyOf(entry)
    if entry.classes then return Data.BLESSINGS_KEY end
    for _, buff in ipairs(Data.BUFFS) do
        if buff.id == entry.id then return buff.key end
    end
end

-- Out of combat: the buff is no longer watched (the options' switch).
function Window.SwitchOff(st)
    if InCombatLockdown() or not st or st.preview then return end
    local key = keyOf(st.entry)
    if key then ns.RaidConfig.Set("general", key, false) end
end

-- Rows ------------------------------------------------------------------------------

-- What no cast means: someone misses it but none is in range, or nothing
-- to buff.
local function noCast(needed)
    return needed and L.RAID_BUFF_OUT_OF_RANGE or L.RAID_BUFF_NOTHING
end

-- On whom a click casts; in combat nothing (the rows cast nothing then,
-- and no range is asked), nor on a preview row (test mode: it casts
-- nothing).
local function tooltip(row)
    row:SetScript("OnEnter", function(self)
        local st, text = self.state, nil
        local live = st and not st.preview and not InCombatLockdown()
        if live then text = SmartBuff.Describe(Watch.Best(st)) end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(text or noCast(live and #st.needs > 0), 1, 1, 1)
        -- The row shows only an icon: no cast named, the buff's name here.
        if not text and st then GameTooltip:AddLine(st.entry.single.name) end
        if live then
            for _, item in ipairs(Names.Of(st)) do GameTooltip:AddLine(Names.Text(item)) end
            GameTooltip:AddLine(L.RAID_BUFF_RIGHT_CLICK, 0.6, 0.6, 0.6)
        end
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function(self)
        if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
end

-- Out of combat: row i, made once. Both strokes, as the raid tools'
-- secure buttons (Raid/Tools.lua).
local function row(i)
    local r = Window.rows[i]
    if r then return r end
    r = CreateFrame("Button", nil, Window.frame, "SecureActionButtonTemplate")
    r:RegisterForClicks("AnyUp", "AnyDown")
    -- ATTRIBUTE_NOOP: the right button casts nothing, under any modifier
    -- ("*type2" beats the plain "type" the smart buff key sets); its plain
    -- click stops watching.
    r:SetAttribute("*type2", "")
    -- After the secure click; only the up stroke (rows take both), and
    -- not with Shift, Ctrl or Alt held.
    r:SetScript("PostClick", function(self, button, down)
        SmartBuff.NoteClick(self)
        if button == "RightButton" and not down and not IsModifierKeyDown() then
            Window.SwitchOff(self.state)
        end
    end)
    r.icon = r:CreateTexture(nil, "ARTWORK")
    -- The members who need it, next to the icon.
    r.lines = {}
    for n = 1, Names.MAX_LINES do
        local line = nameText(r)
        line:SetJustifyH("LEFT")
        line:SetWordWrap(false)
        r.lines[n] = line
    end
    tooltip(r)
    Window.rows[i] = r
    return r
end

-- Out of combat: a row's width, icon and lines at the current measures
-- (render sets its place and height: the blocks differ).
local function layoutRow(r)
    r:SetWidth(Window.WIDTH - 2 * Window.PADDING)
    r.icon:SetSize(Window.ICON, Window.ICON)
    r.icon:SetPoint("TOPLEFT", r, "TOPLEFT", 0, -(Window.ROW_H - Window.ICON) / 2)
    local top = (Window.ROW_H - Window.NAME_LINE_H) / 2
    for n, line in ipairs(r.lines) do
        setNameFont(line)
        -- Both top corners: a RIGHT point would centre every line in the row,
        -- one over the other.
        local y = -(top + (n - 1) * Window.NAME_LINE_H)
        line:SetHeight(Window.NAME_LINE_H)
        line:SetPoint("TOPLEFT", r, "TOPLEFT", Window.NAMES_INDENT, y)
        line:SetPoint("TOPRIGHT", r, "TOPRIGHT", 0, y)
    end
end

local function paint(colorKey)
    if not Window.frame then return end
    if not bannered() then
        Style.Paint(Window.title, colorKey)
        return
    end
    -- Muted (combat): the gold dimmed, as the other colours are.
    local k = colorKey == "muted" and Style.COLORS.muted[1] / Style.COLORS.text[1] or 1
    Window.title:SetTextColor(BANNER_GOLD[1] * k, BANNER_GOLD[2] * k, BANNER_GOLD[3] * k, 1)
end

-- Out of combat: the blocks of the state, top-down, their casts. Returns the window's height, as Window.Size counts it.
local function render()
    local entries = states()
    local y = Window.Top()
    for i = 1, math.max(#Window.rows, math.min(#entries, Window.MAX_ROWS)) do
        local st = i <= Window.MAX_ROWS and entries[i] or nil
        local r = st and row(i) or Window.rows[i]
        if r then
            r.state = st
            SmartBuff.Set(r, st and not st.preview and Watch.Best(st) or nil)
            if st then
                layoutRow(r)
                local lines = linesOf(st)
                r.icon:SetTexture(st.entry.single.icon)
                for n = 1, Names.MAX_LINES do
                    r.lines[n]:SetText(lines[n] or "")
                    r.lines[n]:SetShown(lines[n] ~= nil)
                end
                r:SetHeight(Window.BlockHeight(#lines))
                r:ClearAllPoints()
                r:SetPoint("TOPLEFT", Window.frame, "TOPLEFT", Window.PADDING, -y)
                y = y + Window.BlockHeight(#lines)
            end
            r:SetShown(st ~= nil)
        end
    end
    paint("text")
    -- The colour codes in the names ignore the grey of combat; their alpha
    -- does not (see PLAYER_REGEN_DISABLED).
    for _, r in ipairs(Window.rows) do
        for _, line in ipairs(r.lines) do line:SetAlpha(1) end
    end
    return y + Window.PADDING
end

-- Out of combat: its own mover holds it, the window moved back inside
-- the screen where its size would leave it (the setting stays: it fits
-- again when the window shrinks); before the mover is there, its
-- position, inside the screen as well.
local function place(w, h)
    local f = Window.frame
    local x, y = general("buffWatchX"), general("buffWatchY")
    local dx, dy = Panel.Reach(w, h, "x", x) - x, Panel.Reach(w, h, "y", y) - y
    f:ClearAllPoints()
    if f.mover then
        ns.Movers.Sync(f)
        f:SetPoint("TOPLEFT", f.mover, "TOPLEFT", ns.Pixel.Snap(dx), ns.Pixel.Snap(dy))
    else
        f:SetPoint("TOPLEFT", UIParent, "CENTER", ns.Pixel.Snap(x + dx), ns.Pixel.Snap(y + dy))
    end
end

-- The header under a theme's banner (ThemeArt.Banner): the title and the
-- gear clear its ends, the rule gives way to the banner's lower edge.
local function placeHeader(id)
    local f = Window.frame
    local inset = ns.ThemeArt.Banner(f, id, Window.HEADER_H + 2 * Window.PADDING, true) or 0
    Window.title:ClearAllPoints()
    Window.title:SetPoint("TOPLEFT", f, "TOPLEFT", Window.PADDING + inset, -Window.PADDING)
    Window.gear:ClearAllPoints()
    Window.gear:SetPoint("TOPRIGHT", f, "TOPRIGHT", -(Window.PADDING + inset), -Window.PADDING)
    -- A large title in a narrow window is cut before the gear.
    Window.title:SetPoint("TOPRIGHT", Window.gear, "TOPLEFT", -Window.GAP, 0)
    local ruleY = -(Window.PADDING + Window.HEADER_H + Window.LINE_GAP / 2)
    Window.rule:SetPoint("TOPLEFT", f, "TOPLEFT", Window.PADDING, ruleY)
    Window.rule:SetPoint("TOPRIGHT", f, "TOPRIGHT", -Window.PADDING, ruleY)
    Window.rule:SetShown(not bannered())
end

-- The raid cells' theme (Raid/Cell.lua): its backdrop, banner and title
-- font (unless one is chosen); Classic the plain dark glass.
local function applyTheme()
    local id = ns.RaidCell.Theme()
    local spec = ns.Themes.Spec(id)
    placeHeader(id)
    -- A window (title bar, content) at every height: corners coming and going
    -- with its rows would look like a fault.
    ns.ThemeArt.WindowCorners(Window.frame, id, ns.Border.Extent(Panel.PANEL_SCOPE), true)
    local bg = Window.bg
    bg:SetVertexColor(1, 1, 1, 1)
    if spec.art and spec.art.back then
        ns.ThemeArt.Paint(bg, spec)
    else
        bg:SetColorTexture(0, 0, 0, 0.6)
    end
    local chosen, themed = chosenFont(), ns.Themes.CellLook(id, "fontFace")
    -- The theme's extra size is for the theme's own font.
    local size = Window.TITLE_SIZE + (themed and not chosen and spec.fontSizeAdd or 0)
    ns.Texts.SetFont(Window.title, ns.Media.Font(chosen or themed or "Friz Quadrata"), size,
        themed and "OUTLINE" or "NONE")
end

-- Out of combat: everything anew.
function Window.Refresh()
    local f = Window.frame
    if not f or InCombatLockdown() then return end
    readMeasures()
    -- Measured once: every block's names are a range check per member.
    local h = render()
    f:SetSize(Window.WIDTH, h)
    place(Window.WIDTH, h)
    ns.Border.Draw(f, Panel.PANEL_SCOPE, f, 0)
    applyTheme()
    f:SetShown(Window.Shown())
end

local function generalSwitch(key)
    return function() return ns.RaidConfig.Get("general", key) == true end,
        function()
            if InCombatLockdown() then return end
            ns.RaidConfig.Set("general", key, not (ns.RaidConfig.Get("general", key) == true))
        end
end

-- The gear's menu: every group buff of your class, as the options'
-- Buffs tab lists them; one the spell book does not know yet greyed.
function Window.OpenMenu(owner)
    if InCombatLockdown() then return end
    local class = Watch.PlayerClass()
    MenuUtil.CreateContextMenu(owner, function(_, root)
        root:CreateTitle(L.RAID_BUFF_WATCH_TITLE)
        for _, buff in ipairs(Data.BUFFS) do
            if buff.class == class then
                local learned = Data.Highest(buff.single) ~= nil
                local text = L["RAID_SETTING_" .. buff.key]
                if not learned then text = text .. " (" .. L.RAID_BUFF_NOT_LEARNED .. ")" end
                local box = root:CreateCheckbox(text, generalSwitch(buff.key))
                if not learned then box:SetEnabled(false) end
            end
        end
        if class == "PALADIN" then
            local known = false
            for _, spells in pairs(Data.BLESSING) do
                if Data.Highest(spells.single) then known = true end
            end
            local box = root:CreateCheckbox(L.RAID_SETTING_buffBlessings, generalSwitch(Data.BLESSINGS_KEY))
            if not known then box:SetEnabled(false) end
        end
    end)
end

-- Built once, out of combat, after the raid profile is attached.
function Window.Create()
    if Window.frame then return Window.frame end
    readMeasures()
    local f = CreateFrame("Frame", Window.NAME, UIParent)
    Window.bg = f:CreateTexture(nil, "BACKGROUND")
    Window.bg:SetAllPoints(f)
    Window.title = Style.Text(f, Window.TITLE_SIZE, "text")
    Window.title:SetPoint("TOPLEFT", f, "TOPLEFT", Window.PADDING, -Window.PADDING)
    Window.title:SetJustifyH("LEFT")
    Window.title:SetWordWrap(false)
    Window.title:SetText(L.RAID_BUFF_WATCH_TITLE)
    local gear = CreateFrame("Button", nil, f)
    gear:SetSize(14, 14)
    gear:SetPoint("TOPRIGHT", f, "TOPRIGHT", -Window.PADDING, -Window.PADDING)
    gear.icon = gear:CreateTexture(nil, "ARTWORK")
    gear.icon:SetAllPoints(gear)
    gear.icon:SetTexture("Interface\\Buttons\\UI-OptionsButton")
    gear:SetScript("OnClick", function(self) Window.OpenMenu(self) end)
    gear:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(L.RAID_BUFF_MENU_TIP, 1, 1, 1)
        GameTooltip:Show()
    end)
    gear:SetScript("OnLeave", function(self)
        if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    Window.gear = gear
    -- A rule between the header and the blocks.
    Window.rule = f:CreateTexture(nil, "ARTWORK")
    Window.rule:SetColorTexture(1, 1, 1, 0.15)
    Window.rule:SetHeight(1)
    Window.frame = f
    f:Hide()
    ns.Movers.Attach(f, Window.MoverSpec())
    Window.Refresh()
    return f
end

local function update()
    if Window.frame then ns.AfterCombat("raidBuffWindow", Window.Refresh) end
end

-- Combat starts (before lockdown): the rows cast nothing, the texts grey.
ns.On("PLAYER_REGEN_DISABLED", function()
    if not Window.frame or InCombatLockdown() then return end
    for _, r in ipairs(Window.rows) do SmartBuff.Set(r, nil) end
    paint("muted")
    -- The names carry their own colours: only the alpha greys them.
    for _, r in ipairs(Window.rows) do
        for _, line in ipairs(r.lines) do line:SetAlpha(0.4) end
    end
end)
ns.Listen("RAID_BUFFS_CHANGED", update)
ns.On("GROUP_ROSTER_UPDATE", update)
ns.Listen("RAID_TEST_MODE", update)
ns.Listen("LANGUAGE_CHANGED", update)
ns.Listen("RAID_CONFIG_CHANGED", function(scope, key)
    if scope == nil or key == nil or scope == "general" then update() end
end)
