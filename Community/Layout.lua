local _, ns = ...

-- Build the cards on detached profiles. Only move a whole group at a
-- time, using the same coordinates for the card and the live trial.
local Catalog, Layout = ns.Community, ns.RaidLayout
local function clamp(value, low, high)
    low, high = math.ceil(low), math.floor(high)
    if low > high then return math.floor((low + high) / 2) end
    return math.min(high, math.max(low, value))
end

local function fit(view, values, xKey, yKey, x, y, w, h, topLeft)
    local dx, dy = topLeft and 0 or w / 2, topLeft and 0 or h / 2
    local halfW, halfH = view.width / 2, view.height / 2
    local left = clamp(x, -halfW + dx, halfW - w + dx)
    local top = clamp(y, -halfH + h - dy, halfH - dy)
    if x ~= left or y ~= top then
        values[xKey], values[yKey], view.moved = left, top, true
    end
    return left - dx, top + dy
end

local function add(view, frame)
    view.frames[#view.frames + 1] = frame
    view.left = math.min(view.left or frame.x, frame.x)
    view.top = math.max(view.top or frame.y, frame.y)
    view.right = math.max(view.right or frame.x, frame.x + frame.w)
    view.bottom = math.min(view.bottom or frame.y, frame.y - frame.h)
end

-- As in Party.BlockSize and Single.ColumnSize, allow for docked casts
-- between rows even though cast bars aren't drawn on the card.
local function docked(scope, get)
    if not ns.Castbar.Applies(scope) or not get("castbarEnabled") then return 0 end
    local pos = ns.Settings.AppliesTo(ns.Settings.Get("castbarPosition"), scope)
        and get("castbarPosition") or get("castbarDock")
    if pos ~= "ABOVE" and pos ~= "BELOW" then return 0 end
    return get("castbarHeight") + (get("borderShow") and get("borderSize") + get("borderPadding") or 0)
end

local function unit(view, def, scale)
    local p, key = view.profile, def.key
    local function get(k) return ns.Config.ValueIn(p, key, k) end
    if not get("enabled") or (def.available and not def.available()) then return end
    local portrait, body = get("portraitMode"), get("height")
    local strip = portrait == "TOP" and get("portraitHeight") or 0
    local title, health, power = ns.Layout.Rows(body, get("titlePercent"), get("healthPercent"),
        get("powerPercent"), get("powerEnabled"))
    local w, h = get("width") * scale, (body + strip + get("footerHeight")) * scale
    local count = def.group and (ns.Party.MEMBERS + (get("partyShowPlayer") and 1 or 0)) or def.count or 1
    local per = def.group and math.min(count, get("partyPerLine")) or count
    local horizontal = def.group and get("partyOrientation") == "HORIZONTAL"
    local lines = math.ceil(count / per)
    local cols, rows = horizontal and per or lines, horizontal and lines or per
    local gap = def.group and get("partySpacing") or def.count and get("bossSpacing") or 0
    local stepX, stepY = w + gap * scale, h + (gap + docked(key, get)) * scale
    local x, y = fit(view, p[key], "x", "y", get("x"), get("y"), w + (cols - 1) * stepX, h + (rows - 1) * stepY)
    for i = 0, count - 1 do
        local line, slot = math.floor(i / per), i % per
        if def.group and get("partyGrowReverse") then slot = per - slot - 1 end
        add(view, { key = key, x = x + (horizontal and slot or line) * stepX,
            y = y - (horizontal and line or slot) * stepY, w = w, h = h, portrait = portrait,
            strip = strip * scale, title = title * scale, health = health * scale, power = power * scale,
            texture = get("barTexture") })
    end
end

local function raidPanel(view, size, get, scale, id, blocks)
    local panel = not blocks
    local inset = get("cellBorder") and get("cellBorderSize") or 0
    local shape = {
        cellWidth = get("cellWidth"), cellHeight = id == "pets" and get("petsCellHeight") or get("cellHeight"),
        inset = inset, cellGap = (id == "pets" and ns.Raid.PetsSpacing(get) or get("cellSpacing")) + 2 * inset,
        cellGrowth = get(panel and id .. "Growth" or "cellGrowth"),
        cellsPerLine = get(panel and id .. "PerLine" or "cellsPerLine"),
        titleHeight = get(panel and id .. "Title" or "blockTitles") and ns.RaidPanel.TITLE_HEIGHT or 0,
        blockGap = get("blockSpacing") + (get("blockBorder") and 6 or 0),
        blockDirection = get("blockDirection"), blocksPerLine = get("blocksPerLine"),
    }
    local counts = {}
    if panel then
        counts[1] = #ns.RaidTestMode.PanelMembers(id, size, get("mainTanksRole"))
    else
        local lists = ns.RaidTestMode.Distribute(blocks, ns.RaidTestMode.Members(size), size, get("sortBy"))
        for i, list in ipairs(lists) do counts[i] = Layout.Room(blocks[i], #list, get("hideEmpty")) or 0 end
    end
    local sizes = {}
    for i, n in ipairs(counts) do sizes[i] = n > 0 and { Layout.BlockSize(shape, n) } or false end
    local positions, width, height = Layout.Arrange(shape, sizes)
    -- A class may be absent from the sample roster. Keep its anchor
    -- reachable just like Panel.Size, without painting a fake member.
    if width == 0 then width, height = Layout.BlockSize(shape, 1) end
    if blocks and id and get(id .. "Title") ~= "" then
        height = height + ns.RaidPanel.OffsetTitle(positions)
    end
    local xKey, yKey = id and id .. "X" or "x", id and id .. "Y" or "y"
    local x, y = fit(view, view.profile[ns.Raid.Scope(size)], xKey, yKey, get(xKey), get(yKey),
        width * scale, height * scale, true)
    if size ~= view.size then return end
    local hx, hy = Layout.HeaderOffset(shape)
    local h = shape.cellHeight * scale
    local power = get("powerStrip") == "OFF" and 0 or h * get("powerStripHeight") / 100
    for i, n in ipairs(counts) do
        for j = 1, n do
            local a, b = Layout.CellOffset(shape, j)
            add(view, { x = x + (positions[i].x + hx + a) * scale, y = y + (positions[i].y + hy + b) * scale,
                w = shape.cellWidth * scale, h = h, health = h - power, power = power, texture = get("barTexture") })
        end
    end
end

function Catalog.View(entry, size, width, height)
    local profile, sizes = Catalog.Decode(entry)
    if not profile then return nil end
    local view = { profile = profile, frames = {}, size = size or 20, sizes = sizes,
        width = width or UIParent:GetWidth(), height = height or UIParent:GetHeight() }
    if entry.raid then
        local own = ns.RaidOwnPanels
        local scale = ns.RaidConfig.FrameScale()
        -- Legacy codes can cover a single size or omit the party size.
        local preferred = view.size
        view.size = sizes[1]
        for _, n in ipairs(sizes) do
            if n == preferred then view.size = n end
        end
        for _, n in ipairs(sizes) do
            local function read(key) return ns.RaidConfig.ValueIn(profile, ns.Raid.Scope(n), key) end
            for _, column in ipairs(own.Columns(n, read)) do
                local get = column.slot and own.Reader(column.slot, read) or read
                raidPanel(view, n, get, scale, column.slot and column.id, column.blocks)
            end
            for _, panel in ipairs(ns.Raid.PANELS) do
                if read(panel.id .. "Show") then raidPanel(view, n, read, scale, panel.id) end
            end
        end
    elseif ns.Config.ValueIn(profile, "general", "unitFrames") then
        local scale = ns.Config.ValueIn(profile, "general", "globalScale") / 100
        for _, def in ipairs(ns.Units.List) do unit(view, def, scale) end
    end
    if #view.frames > 0 then return view end
end
