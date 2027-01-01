-- Writes the settings reference of the GitHub wiki (docs/wiki/Settings-*.md,
-- docs/wiki/Raid-*.md and _Sidebar.md) from the same sources the options
-- windows read: the menus (Options/Schema.lua, Raid/Options/Schema.lua),
-- the English labels and hints, and the defaults of the addon as shipped
-- (preset included). Home.md and FAQ.md are written by hand.
--
-- Run from the repository root:  tools/make_wiki
-- (loads the addon the way the tests do: tests/mock.lua, no game needed).
-- The output is deterministic; running it again changes nothing unless the
-- options did.

local H = _G.H
local ns = H.LoadShipped()
local S, L, Schema = ns.Settings, ns.L, ns.Schema
local RS, RaidSchema = ns.RaidSettings, ns.RaidSchema

-- WIKI_OUT (optional): another folder, e.g. for the test that checks the
-- committed pages are current.
local OUT = (rawget(_G, "WIKI_OUT") or (ADDONDIR .. "/docs/wiki")) .. "/"
local FRAMES = { "player", "target", "targettarget", "focus", "pet", "party", "boss" }

local function label(key, fallback)
    local v = L[key]
    if v == nil or v == key then return fallback end
    return v
end

local function frameName(scope) return label("FRAME_" .. scope, scope) end

-- A value as the options window shows it; enumText (optional): the words
-- of an enum's choices, the unit frames' by default.
local function valueText(def, v, enumText)
    if v == "" and def.emptyText then return label(def.emptyText, "(none)") end
    if v == nil or v == "" then return "(none)" end
    local t = def.type
    if t == "bool" then return v and "On" or "Off" end
    if t == "enum" then return (enumText or Schema.EnumText)(def, v) or tostring(v) end
    if t == "color" then
        local hex = ("#%02x%02x%02x"):format(math.floor(v[1] * 255 + 0.5), math.floor(v[2] * 255 + 0.5),
            math.floor(v[3] * 255 + 0.5))
        local a = v[4] or 1
        if a < 1 then return ("`%s`, %d %% opaque"):format(hex, math.floor(a * 100 + 0.5)) end
        return "`" .. hex .. "`"
    end
    if t == "int" and v == (def.zeroValue or 0) and def.zeroText then return label(def.zeroText, tostring(v)) end
    if t == "media" then return tostring(v) end
    return tostring(v)
end

-- What can be chosen: a range, or the enum's choices. The raid's own
-- words for its choices and texts (raid = true).
local function choices(def, raid)
    local t = def.type
    local enumText = raid and RaidSchema.EnumText or Schema.EnumText
    if def.icon then return "Any of the macro icons" end
    if t == "int" then
        local range = ("%d – %d"):format(def.lowest or def.min or 0, def.max or 0)
        if def.zeroText then range = range .. (" (%d: %s)"):format(def.zeroValue or 0, label(def.zeroText, "0")) end
        return range
    end
    if t == "enum" and def.values == S.POINTS then
        return "Any of the 9 points (corners, edges, center)"
    end
    if t == "enum" then
        local list = {}
        for _, v in ipairs(def.values) do list[#list + 1] = enumText(def, v) or v end
        return table.concat(list, ", ")
    end
    if t == "color" then return "Color" end
    if t == "media" and def.emptyText then
        return (def.mediaKind == "font" and "Font" or "Texture") .. ", or " .. label(def.emptyText, ""):lower()
    end
    if t == "media" then return def.mediaKind == "font" and "Font" or "Texture" end
    if t == "text" and def.blocklist then
        return ("Spell IDs or names, up to %d spells"):format(ns.AuraBlocklist.MAX)
    end
    if def.key == "textTemplate" then return "Plain text with up to 8 tags" end
    if t == "text" then return raid and "Text" or "Text (a spell name or ID)" end
    if t == "bool" then return "On, Off" end
    return ""
end

-- The frames an option is on (in the order of the navigation).
local function framesOf(def)
    local list = {}
    for _, scope in ipairs(FRAMES) do
        if S.AppliesTo(def, scope) then list[#list + 1] = scope end
    end
    return list
end

-- The default, per frame when it differs.
local function defaultText(def, scopes)
    if #scopes == 0 then return valueText(def, S.Default(def, "general")) end
    local groups, order = {}, {}
    for _, scope in ipairs(scopes) do
        local text = valueText(def, S.Default(def, scope))
        if not groups[text] then groups[text] = {}; order[#order + 1] = text end
        table.insert(groups[text], frameName(scope))
    end
    if #order == 1 then return order[1] end
    local parts = {}
    for _, text in ipairs(order) do parts[#parts + 1] = ("%s: %s"):format(table.concat(groups[text], ", "), text) end
    return table.concat(parts, "; ")
end

-- A table cell's HTML: escaped, `code` as <code>.
local function cell(s)
    s = tostring(s):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"):gsub("\n", " ")
    return (s:gsub("`(.-)`", "<code>%1</code>"))
end

-- Fixed column widths: GitHub sizes Markdown tables to their content, so
-- every table looked different. The wiki's text column is 896 px wide;
-- both layouts fill it without scrolling.
local WIDTHS = {
    [4] = { 190, 350, 190, 160 },
    [5] = { 170, 280, 160, 150, 130 },
}
local HEADINGS = { "Option", "What it does", "Choices", "Default", "Frames" }

-- GitHub's anchor for a heading: lower case, spaces to hyphens, most
-- punctuation dropped.
local function anchor(title)
    return (title:lower():gsub("[^%w%s%-]", ""):gsub("%s", "-"))
end

-- What each frame tab is for (the page's first line).
local TAB_INTRO = {
    layout = "Size, position, the rows of the frame, portrait, border and corners, shadow, and how see-through the"
        .. " frame is: its opacity, range fading and (player) fading out of combat.",
    group = "The party only: how the members are arranged (also sorted by role), their pets and their targets. Its Buffs section at the end holds the raid window's smart buff key, Also when solo and the buff window's switch, and its Raid view section the raid window's Raid view in a party (the party as raid cells, with the raid window's Party profile): the same values, in effect while the raid frames are on.",
    bars = "Colors and textures of the bars, shields (the player's shield watch too), incoming heals, power colors"
        .. " and the druid's mana.",
    text = "The font first, then what the texts on the title row and the bars show, the damage and heal numbers"
        .. " and how the texts read.",
    auras = "Buffs and debuffs, each with a block for your own, the party's dispellable debuffs and the player's"
        .. " totems. Where the icons sit and grow is folded under **Position and growth** in each section.",
    status = "Icons and markers on the frame (the elite marker too), combo points, threat (glow and the threat"
        .. " bar) and highlights. Where an icon sits is folded under **Position and growth**.",
    castbar = "Castbars: what they show and where.",
}

local function write(name, lines)
    local fh = assert(io.open(OUT .. name, "w"))
    fh:write(table.concat(lines, "\n"), "\n")
    fh:close()
end

local GENERATED = "<!-- Generated by tools/make_wiki from the addon's own options. Do not edit by hand. -->"

-- A table's start: its fixed column widths and headings, up to <tbody>.
local function tableStart(lines, columns)
    lines[#lines + 1] = "<table>"
    local head = {}
    for i, w in ipairs(WIDTHS[columns]) do
        head[#head + 1] = ('<th align="left" width="%d">%s</th>'):format(w, HEADINGS[i])
    end
    lines[#lines + 1] = "<thead><tr>" .. table.concat(head) .. "</tr></thead>"
    lines[#lines + 1] = "<tbody>"
end

-- A section's first paragraph, where its table alone does not say enough.
local PALETTE_NOTE = "Choose a gradient or **Thresholds**, then expand the row below the color selector."
    .. " A gradient blends the colors at 0%, 50% and 100%. Thresholds switch colors immediately."
    .. " The starting color applies below the lowest threshold. Each other color starts at its own percentage"
    .. " (20%, 40% and 70% by default). If two percentages match, the last one wins."
    .. " If the game refuses a color, the bar uses its fixed health color or its usual power type color."
local SECTION_NOTE = {
    health = PALETTE_NOTE,
    powerColors = "The power bar has its own gradient and thresholds for the current resource."
        .. " Expand the row below **Power color** to change them. A separate low mana warning can still cover the bar.",
    theme = "**Copy from theme** replaces the current unit frame settings with a saved theme's settings."
        .. " **Copy to theme** saves the current settings to another theme, even one you have never used."
        .. " Select a theme and click **Copy** twice to confirm. This includes every frame, its position and"
        .. " its appearance. The destination keeps its theme and color. Personal preferences such as language"
        .. " stay with you. For positions alone, use **Take positions from**.",
    frames = "Below **Use unit frames**, one switch per frame: the frame's own, as on its page (Layout tab). Off,"
        .. " **Use unit frames** makes every unit frame count as off and none of Blizzard's frames is hidden any"
        .. " more (they come back after a `/reload`). Each frame's own switch keeps its"
        .. " value and is grayed meanwhile; switched on again, every frame is as its own switch says. The raid"
        .. " frames do not depend on it: they have their own switch in `/fuf raid`.",
    healthText = "Each row (title, health and power) can have a center text as well. While one is set, the"
        .. " row's left and right texts keep to their third of the row and are cut off with \"...\" where they"
        .. " reach it; empty, the left and right texts share the row as before. With the row's left and right"
        .. " texts both on None, the center text takes the whole row (on the title row it stays clear of the"
        .. " class icon on either side), so a centered name is not cut short.",
    eliteMarker = "Where the marker (Marker style) sits: **Automatic** is its usual place, on the portrait's corner"
        .. " or as a word above the frame's top right corner, out of the class icon's way; the offset moves it"
        .. " from there. A point on the frame puts the marker's own point there instead, plus the offset: for"
        .. " the word, that point of the word itself (its own point **Left** puts the word's left end there)."
        .. " The border style ignores them.",
    outOfCombat = "With **Pet frame fades too** the pet frame takes the player frame's opacity whenever that"
        .. " fades, and shows in full while you miss health. Meanwhile the pet frame's own range fading waits;"
        .. " it is back whenever something keeps the player frame in full (combat, a cast, a target, test mode,"
        .. " unlocked frames, a group with the next option). With **Never fade in a group** the frames stay in"
        .. " full while you are in a party or raid, for healers who heal by mouse-over without a target.",
    fiveSecondRule = "After a spell that costs mana, your mana regenerates fully again only five seconds later."
        .. " While that runs, a white spark crosses the power bar; a countdown text and a dimmed bar can be added."
        .. " It starts when a spell that lists a mana cost really takes mana, so a free cast (Inner Focus,"
        .. " Clearcasting) leaves it alone; nothing shows at rest, and nothing while the power bar shows rage or"
        .. " energy (a druid in a form). A new paid spell restarts the five seconds. Test mode"
        .. " shows a running sample. Switch it off with **Five-second rule**.",
    shields = "The icons of your active absorb shields and the exact total of all your absorbs, like a"
        .. " WeakAura: Power Word: Shield, the mage's barriers and wards, the warlock's Shadow Ward and Sacrifice,"
        .. " protection potions and absorbing items, plus spells you add. Off by default: switch it on with"
        .. " **Shield watch**. The block has its own mover (unlock the frames to place it), or hangs from the"
        .. " player frame (**Place**: a point of the frame, the icons' own point and an offset; it moves and"
        .. " scales with the frame); test mode shows two"
        .. " sample icons and a sample total. The game draws the icons itself, in combat too, with their swipe and"
        .. " time left, and only for the shields on your list: your own class's, a priest's shield and the potions"
        .. " and items. The total is the game's own sum of every absorb on you (shields not on the list"
        .. " included); it shows while it is above zero, at a side of the icons. There is no amount per shield."
        .. " **Hide them in the buffs** leaves the watched shields out of your buffs.",
    auraBlock = "Auras hidden by spell, such as a campfire or a food buff: the list under General > Auras"
        .. " hides them on every frame and raid cell, each frame's own list on that frame (both apply; each raid"
        .. " size has one too, on the raid window's Debuffs tab). Type spell IDs or names (several, separated by"
        .. " commas) and press Enter; a name adds the ranks in your spell book and the game's own spell of that"
        .. " name, other ranks go in by ID. Up to " .. ns.AuraBlocklist.MAX .. " spells per list. Faster:"
        .. " **Shift + right-click** on a frame's auras lists that row's auras the game lets you hide on that unit,"
        .. " out of combat; pick one to hide it on that frame (**Shift + Ctrl**: everywhere). With nothing to offer"
        .. " the chat says why; a Shift (or Ctrl + Shift) right-click bound to click-casting casts instead."
        .. " `/fuf auras undo` takes the last one back. The game decides"
        .. " where a spell can be hidden: buffs on you, your group, pets and other friendly units; debuffs only on"
        .. " enemies, except spells the game never keeps secret (those everywhere). The list marks entries that"
        .. " will not hide everywhere on its frames.",
    clickCast = "The click-casting bindings (General > Click-casting here, or `/fuf raid` > General > Click-casting) on this frame:"
        .. " one switch on General for every unit frame, each frame can differ on its Layout tab. Works while the"
        .. " raid frames are off. With the default bindings nothing changes (left click targets, right click opens"
        .. " the menu).",
}

-- One table per section: option, what it does, choices, default, frames.
local function section(lines, sec, keys, scopesFor, showFrames, level)
    lines[#lines + 1] = level .. " " .. label("SECTION_" .. sec.id, sec.id)
    lines[#lines + 1] = ""
    if SECTION_NOTE[sec.id] then
        lines[#lines + 1] = SECTION_NOTE[sec.id]
        lines[#lines + 1] = ""
    end
    for _, id in ipairs(sec.actions or {}) do
        lines[#lines + 1] = ("Button: **%s**."):format(label("ACTION_" .. id, id))
        lines[#lines + 1] = ""
    end
    tableStart(lines, showFrames and 5 or 4)
    for _, key in ipairs(keys) do
        local def = S.Get(key)
        local scopes = scopesFor(def)
        local hint = label(sec.note and "NOTE_" .. sec.note or "HINT_" .. key, "")
        local row = { "<b>" .. cell(label("SETTING_" .. key, key)) .. "</b>", cell(hint), cell(choices(def)),
            cell(defaultText(def, scopes)) }
        if showFrames then
            local names = {}
            for _, scope in ipairs(scopes) do names[#names + 1] = frameName(scope) end
            row[#row + 1] = cell(#scopes == #FRAMES and "all" or table.concat(names, ", "))
        end
        lines[#lines + 1] = "<tr><td>" .. table.concat(row, "</td><td>") .. "</td></tr>"
    end
    lines[#lines + 1] = "</tbody>"
    lines[#lines + 1] = "</table>"
    lines[#lines + 1] = ""
end

-- General ---------------------------------------------------------------------------
local pages = {}
do
    local lines = { GENERATED, "", "# Settings: General", "",
        "The **General** page (top of the list on the left in `/fuf`) sets the look for every frame at once.",
        "Most of these can be overridden on a frame's own page; the frame then keeps its own value.",
        "Profiles, export, import and reset are on the **Profiles** page at the bottom of the list; see [[Home]].", "" }
    local body, toc = {}, { "**On this page:**", "" }
    for _, tab in ipairs(Schema.Tabs("general")) do
        if tab.custom == "clickCast" then
            -- The raid window's editor, on a tab here too.
            local title = label("TAB_" .. tab.id, tab.id)
            body[#body + 1] = "## " .. title
            body[#body + 1] = ""
            body[#body + 1] = "The click-casting editor, the same as the raid window's (`/fuf raid` > General >"
                .. " Click-casting) and bound to the same bindings of this character: a change in either window"
                .. " shows in the other. It works while the raid frames are off (the unit frames use the"
                .. " bindings too). The mouse slots, the 16 keys, the spell and rank dropdowns, **Copy from** and"
                .. " **Clear all** are described on [[Click-casting|Raid-Click-casting]]."
            body[#body + 1] = ""
            -- The Frames tab's section of the same name comes first: this
            -- heading's anchor is the second one ("-1").
            toc[#toc + 1] = ("- **[%s](#%s-1)**"):format(title, anchor(title))
        elseif tab.sections then
            local title = label("TAB_" .. tab.id, tab.id)
            body[#body + 1] = "## " .. title
            body[#body + 1] = ""
            local names = {}
            for _, sec in ipairs(tab.sections) do
                local keys = {}
                for _, key in ipairs(sec.keys) do
                    if S.AppliesTo(S.Get(key), "general") then keys[#keys + 1] = key end
                end
                if #keys > 0 then
                    section(body, sec, keys, function() return {} end, false, "###")
                    local name = label("SECTION_" .. sec.id, sec.id)
                    names[#names + 1] = ("[%s](#%s)"):format(name, anchor(name))
                end
            end
            toc[#toc + 1] = ("- **[%s](#%s):** %s"):format(title, anchor(title), table.concat(names, " · "))
        end
    end
    for _, l in ipairs(toc) do lines[#lines + 1] = l end
    lines[#lines + 1] = ""
    for _, l in ipairs(body) do lines[#lines + 1] = l end
    write("Settings-General.md", lines)
    pages[#pages + 1] = { "Settings-General", "General" }
end

-- Frame tabs: one page per tab, every frame that has the option listed.
for _, tab in ipairs(Schema.FRAME) do
    local title = label("TAB_" .. tab.id, tab.id)
    local lines = { GENERATED, "", "# Settings: " .. title, "",
        TAB_INTRO[tab.id] or "",
        "",
        ("The **%s** tab on each frame's page in `/fuf`. The last column says which frames have the option;"
            .. " a default that differs per frame is listed per frame."):format(title), "" }
    -- The tab's note, as the window shows it above the sections.
    if tab.note then
        lines[#lines + 1] = label("NOTE_" .. tab.note, "")
        lines[#lines + 1] = ""
    end
    local body, names = {}, {}
    local any = false
    for _, sec in ipairs(tab.sections) do
        -- The frames whose page shows the key in this section.
        local function shownOn(def)
            local list = {}
            for _, scope in ipairs(framesOf(def)) do
                for _, key in ipairs(Schema.SectionKeys(sec, scope)) do
                    if key == def.key then list[#list + 1] = scope end
                end
            end
            return list
        end
        local keys = {}
        for _, key in ipairs(sec.keys) do
            if #shownOn(S.Get(key)) > 0 then keys[#keys + 1] = key end
        end
        if #keys > 0 then
            any = true
            section(body, sec, keys, shownOn, true, "##")
            local name = label("SECTION_" .. sec.id, sec.id)
            names[#names + 1] = ("[%s](#%s)"):format(name, anchor(name))
        end
    end
    lines[#lines + 1] = "**On this page:** " .. table.concat(names, " · ")
    lines[#lines + 1] = ""
    for _, l in ipairs(body) do lines[#lines + 1] = l end
    if any then
        local name = "Settings-" .. title:gsub("%s+", "-")
        write(name .. ".md", lines)
        pages[#pages + 1] = { name, title }
    end
end

-- Raid tabs: one page per tab of the raid options window ---------------------------

-- What each raid tab is for (the page's first line).
local RAID_TAB_INTRO = {
    general = "The raid frames as a whole: on or off, the raid view in a 5-player group, Blizzard's raid frames,"
        .. " the raid frames' minimap button. The templates and the setup wizard are on the"
        .. " [[Profiles|Raid-Profiles]] page: see [[Templates|Raid-Templates]].",
    layout = "How the panel is made of blocks, how cells and blocks are arranged, the panel's position and borders.",
    arrangement = "Up to nine panels of your own beside the main panel (Panel 2 to Panel 10), per raid size. The"
        .. " tab shows a column per panel with its blocks; drag a block onto another panel's column, or click it"
        .. " for a menu (Move to …). Add and remove panels there, and pick each panel's grouping (group, class or"
        .. " role) and its blocks. A block of the main panel's grouping moves out of the main panel; a block of"
        .. " another grouping shows its players again. Each new panel starts at a spot of its own (the table shows"
        .. " Panel 2's).",
    panels = "Panels of their own beside the main panel, each with its own position per raid size: the main tanks"
        .. " and the main assists of the raid, your own lists of tanks and of favorites, and the raid's pets in"
        .. " smaller cells. Their players stay in their groups as well.",
    cell = "The size of a cell, its bars and colors (the power strip's height too), its border and corners, heals"
        .. " and shields.",
    tools = "The raid tools bar, in place of Blizzard's raid manager: where it is and which tools it holds.",
    texts = "The name and the second line in the middle of each cell: their colors and fonts.",
    debuffs = "The most important dispellable debuff, as an icon in the center or a square in a corner, the"
        .. " cell tinted or bordered in its type's color (the border lies inside the cell and follows rounded"
        .. " corners; tint and border combine), and a row that shows every debuff (the one in the center may"
        .. " appear there too). Hidden auras: spells this"
        .. " size leaves out of the debuff row and the corner indicators, together with the unit frames' list"
        .. " for everywhere (General > Auras); on your group the game hides debuffs only for spells it never"
        .. " keeps secret.",
    indicators = "Up to five small squares at the corners and the top edge, each for spells of your choice"
        .. " (heals over time, shields).",
    clickCast = "Heal, decurse, target, assist or focus raid members with one click: up to 40 mouse combinations"
        .. " (five buttons, with and without Shift, Ctrl and Alt) on the cells of every panel and on the unit"
        .. " frames (player, pet, target, target of target, focus, party and its pets; switched in the unit frames' options,"
        .. " General > Frames, per frame on its Layout tab, also while the raid frames are off), and up to 16 keys."
        .. " For **Cast a spell** two dropdowns stand beside the kind: the spell, from your spell book's spells"
        .. " that can be cast on others (heals, dispels, buffs, resurrections; no passives, no self-only spells),"
        .. " and its rank. **Max** (the default) keeps the spell by name, so the highest rank you know is cast,"
        .. " also one learned later; a rank picked is cast exactly (a key casts it as \"Renew(Rank 3)\"), and"
        .. " the rank dropdown is gray for a spell with one rank. **Other…**, the spell list's last item, shows"
        .. " a box for a spell typed by name (one not in the list: a racial, a self-centred spell); a typed ID is"
        .. " kept by its name (Max). Bindings"
        .. " of earlier versions are taken over once per character. The same editor is on the unit frames'"
        .. " window (`/fuf` > General > Click-casting), bound to the same bindings. A key with"
        .. " a spell or an item casts it on the friendly raid member under the mouse; a key with a macro runs it"
        .. " as written, so add [@mouseover] to it yourself. A key is taken only while the mouse is over a frame"
        .. " that takes click-casting (raid, party or unit frames, alone too); elsewhere it does what it is bound"
        .. " to (the wheel zooms; the window names that job). The keys' table below has one row for all sixteen. **Copy from** takes another"
        .. " character's bindings and keys (a spell this character does not know is left out, the chat names it);"
        .. " **Clear all** (click twice) puts back the defaults: the left click targets, the right click opens"
        .. " the menu, no keys. With Clique loaded, click-casting is off until switched on. Cells are made ahead"
        .. " of time, out of combat, so someone who joins in combat has the bindings at once; a cell the game"
        .. " still has to make in combat (when the raid grows past what was expected) gets them once combat"
        .. " ends. Blizzard's own click bindings (its click-casting window)"
        .. " win over these on the same click; and since this client lets target and the unit menu act only on"
        .. " clicks bound there (by default the plain left and right clicks), Target on any other click is done"
        .. " by a macro and the menu is offered on those two only.",
    buffs = "The buff watch: your class's group buffs (Fortitude, Divine Spirit, Shadow Protection, Arcane"
        .. " Intellect, Mark of the Wild, Thorns, the paladin blessings) on everyone in your raid or party."
        .. " Arcane Intellect and Divine Spirit go to those who use mana, Thorns to tanks only; a paladin picks one"
        .. " blessing per class. A buff your spell book does not know is not offered (its row is grayed)."
        .. " A small window, **Smart Buffs**, shows the icon of each buff somebody needs and next to it the names of who"
        .. " misses it or has it running out (under the time set here, at most a third of how long the buff lasts: a fresh"
        .. " blessing is not running out; those names are dimmed, out of range is gray, and the tooltip has the minutes left);"
        .. " the gear in the window's header opens a menu to choose the watched buffs, and a right click on"
        .. " a buff stops watching it. Members too far away for the client to see are not counted. By default it shows only"
        .. " while something is missing or running out. A click on its row casts it on the member who needs it most, and the **smart buff key** (set"
        .. " here, not one of the click-casting keys; taken while you are in a group, or alone with **Also when solo**) casts the next buff of all"
        .. " of them. It takes the key only while there is something to cast, so with nothing to buff and in combat the key does what it did before,"
        .. " such as an action bar's spell. A member the client refuses because a stronger buff is on them is passed over for two minutes. The group form (Prayer of Fortitude, Arcane Brilliance, Gift of the Wild, a greater"
        .. " blessing, which takes a Symbol of Kings and blesses a whole class; in WoW Forever a group form reaches the whole"
        .. " raid) is cast when enough members (for a blessing: of one class) miss it or have it running out and its"
        .. " reagent is in your bags; otherwise the single form, on the member with the least"
        .. " time left, missing first, alive and in range. Rebuffing is out of combat only (a rule of the client):"
        .. " in combat the rows and the key do nothing and the window shows its last state grayed. While the"
        .. " client keeps auras secret the window shows unknown rather than guess. Optionally an icon on a cell"
        .. " marks a member who misses a watched buff.",
    icons = "Role, raid target marker, leader, master looter and ready check icons, and the states: range,"
        .. " aggro, your target.",
}

-- The default per raid size when the sizes differ. A binding
-- (click-casting) in words.
local function raidDefault(def)
    if def.kinds then return RaidSchema.BindingText(RS.Default(def, "general"), def.key) end
    if def.scope == "general" then return valueText(def, RS.Default(def, "general"), RaidSchema.EnumText) end
    local groups, order = {}, {}
    for _, size in ipairs(ns.Raid.SIZES) do
        local text = valueText(def, RS.Default(def, ns.Raid.Scope(size)), RaidSchema.EnumText)
        if not groups[text] then groups[text] = {}; order[#order + 1] = text end
        table.insert(groups[text], RaidSchema.EnumText(RS.Get("sizeMode"), tostring(size)))
    end
    if #order == 1 then return order[1] end
    local parts = {}
    for _, text in ipairs(order) do parts[#parts + 1] = ("%s: %s"):format(table.concat(groups[text], ", "), text) end
    return table.concat(parts, "; ")
end

-- What a raid setting takes: a binding's kinds in words.
local function raidChoices(def)
    if not def.kinds then return choices(def, true) end
    local list = {}
    for _, kind in ipairs(def.kinds) do list[#list + 1] = RaidSchema.KindText(kind, def.key) end
    return table.concat(list, ", ")
end

-- One table of raid settings under a heading. Settings of the section
-- that share their words and their name (the click-casting keys) are one
-- row; the blessings share their words but each is named by its class.
local function raidSection(lines, title, keys)
    lines[#lines + 1] = "## " .. title
    lines[#lines + 1] = ""
    tableStart(lines, 4)
    local listed = {}
    for _, key in ipairs(keys) do
        local def, name = RS.Get(key), RaidSchema.Label(key)
        if not listed[name] then
            listed[name] = true
            local row = { "<b>" .. cell(RaidSchema.Label(key)) .. "</b>", cell(RaidSchema.Hint(key) or ""),
                cell(raidChoices(def)), cell(raidDefault(def)) }
            lines[#lines + 1] = "<tr><td>" .. table.concat(row, "</td><td>") .. "</td></tr>"
        end
    end
    lines[#lines + 1] = "</tbody>"
    lines[#lines + 1] = "</table>"
    lines[#lines + 1] = ""
end

-- A tab's sections as the page lists them: { title, keys }. Sections all
-- alike (the own panels) are one, for every panel.
local OWN_PANELS_TITLE = "Each own panel"
local function raidSections(tab)
    if tab.alike then return { { title = OWN_PANELS_TITLE, keys = tab.sections[1].keys } } end
    local list = {}
    for i, sec in ipairs(tab.sections) do list[i] = { title = RaidSchema.SectionTitle(sec.id), keys = sec.keys } end
    return list
end

-- What the tab's settings belong to: a raid size each, or (every setting
-- of the tab per character) the character.
local PER_SIZE = "The **%s** tab of the raid options window (`/fuf raid`), under a raid size in the top bar"
    .. " (General | 10 | 20 | 40 | Profiles). Each raid size (10, 20, 40) has a profile of its own: the size picked"
    .. " at the top is the one you edit; a default that differs per size is listed per size."
local PER_CHARACTER = "The **%s** tab of the raid options window (`/fuf raid`), under **General** in the top bar"
    .. " (General | 10 | 20 | 40 | Profiles). Its settings belong to the character, not to a raid size: they are"
    .. " the same at every size."
local perCharacter = RaidSchema.PerCharacter

-- More after a raid tab's settings: sections { title, lines }.
local RAID_TAB_EXTRA = {
    cell = {
        { "Health and power colors", {
            PALETTE_NOTE, "",
            "Each size keeps separate health and power colors. The low mana warning can still cover the power strip.", "",
        } },
    },
    general = {
        { "Copy between themes", {
        "Each character keeps separate raid settings for each cell theme. A new theme starts with the current"
            .. " settings. **Like the unit frames** follows the active unit theme. **Own look** uses the Classic"
            .. " set. HD colors share settings with their base theme.",
        "",
        "Under **Appearance**, choose **Copy from theme** to load another theme's saved settings or **Copy to"
            .. " theme** to save yours to another theme. Click **Copy** twice to replace the destination's general"
            .. " settings, click-casting bindings and all four sizes (Party, 10, 20 and 40). The selected cell"
            .. " theme stays the same. Unit frame settings are separate.",
        "",
        } },
    },
    tools = {
        -- Raid/Tools.lua: Tools.Fold.
        { "Folding the bar", {
        "Docked or free, a handle on the bar's left edge folds it out and in; folded in, only the handle shows."
            .. " `/fuf tools` and a right-click on the raid minimap button do the same, from anywhere (nothing"
            .. " happens while the bar does not show). In combat only the handle folds it (the bar is a protected"
            .. " frame, the handle's click is secure); `/fuf tools` and the minimap button then wait for the end of"
            .. " combat, and the chat says so. Folding is not a setting a template or its Undo touches.",
        "",
        } },
        -- Raid/Tools.lua: Tools.Marks, Tools.Leads, Tools.IsLeader.
        { "Who may use which tool", {
        "Each tool shows only to those who may use it, as Blizzard's raid manager decides; in test mode everything"
            .. " shows. In a raid, while everyone is an assistant, everyone counts as an assistant.",
        "",
        "<table>",
        "<thead><tr><th align=\"left\" width=\"190\">Tool</th><th align=\"left\" width=\"350\">In a party</th>"
            .. "<th align=\"left\" width=\"350\">In a raid</th></tr></thead>",
        "<tbody>",
        "<tr><td><b>Raid target icons</b></td><td>Everyone</td><td>Leader, assistants</td></tr>",
        "<tr><td><b>Ready check</b>: the result</td><td>Everyone</td><td>Everyone</td></tr>",
        "<tr><td><b>Ready check</b>: start one</td><td>Leader</td><td>Leader, assistants</td></tr>",
        "<tr><td><b>World markers</b></td><td>Everyone</td><td>Leader, assistants</td></tr>",
        "<tr><td><b>Role poll</b></td><td>Leader</td><td>Leader, assistants</td></tr>",
        "<tr><td><b>Everyone an assistant</b></td><td>–</td><td>Leader</td></tr>",
        "<tr><td><b>Party and raid</b></td><td>Leader (to a raid)</td><td>Leader (to a party, up to 5 players)</td></tr>",
        "<tr><td><b>Loot method</b></td><td>Leader</td><td>Leader</td></tr>",
        "</tbody>",
        "</table>",
        "",
        } },
    },
}

local raidPages = {}
local function raidPage(tab)
    local title = RaidSchema.TabTitle(tab.id)
    local lines = { GENERATED, "", "# Raid frames: " .. title, "", RAID_TAB_INTRO[tab.id] or "", "",
        (perCharacter(tab) and PER_CHARACTER or PER_SIZE):format(title), "" }
    if tab.note then
        lines[#lines + 1] = RaidSchema.Note(tab.note)
        lines[#lines + 1] = ""
    end
    local body, names = {}, {}
    if tab.id == "general" then
        -- The size switch sits in the window's header bar.
        raidSection(body, "Header bar", RaidSchema.HEADER_KEYS)
        names[#names + 1] = "[Header bar](#header-bar)"
    end
    for _, sec in ipairs(raidSections(tab)) do
        raidSection(body, sec.title, sec.keys)
        names[#names + 1] = ("[%s](#%s)"):format(sec.title, anchor(sec.title))
    end
    for _, extra in ipairs(RAID_TAB_EXTRA[tab.id] or {}) do
        body[#body + 1] = "## " .. extra[1]
        body[#body + 1] = ""
        for _, l in ipairs(extra[2]) do body[#body + 1] = l end
        names[#names + 1] = ("[%s](#%s)"):format(extra[1], anchor(extra[1]))
    end
    lines[#lines + 1] = "**On this page:** " .. table.concat(names, " · ")
    lines[#lines + 1] = ""
    for _, l in ipairs(body) do lines[#lines + 1] = l end
    local name = "Raid-" .. title:gsub("&", "and"):gsub("%s+", "-")
    write(name .. ".md", lines)
    raidPages[#raidPages + 1] = { name, title, group = perCharacter(tab) and "general" or "size" }
end
-- Every menu tab holds settings, grouped as the window's top bar groups
-- them: General's (the character's) first, then a size's; Profiles (in
-- the top bar) has a page of its own below.
for _, general in ipairs({ true, false }) do
    for _, tab in ipairs(RaidSchema.TABS) do
        if #tab.sections > 0 and perCharacter(tab) == general then raidPage(tab) end
    end
end

-- The Profiles tab (Raid/Options/Profiles.lua, Raid/Profiles.lua): no menu
-- tab, a page before the templates page. Which settings "Without layout
-- and sizes" keeps, per section, from the registry's classes.
do
    local L, T = ns.L, ns.RaidTemplates
    local lines = { GENERATED, "", "# Raid frames: Profiles", "",
        "**Profiles** is the last entry of the top bar of the raid options window (General | 10 | 20 | 40 | Profiles,"
            .. " `/fuf raid`). Picked, the window shows only this page: everything that acts on raid sizes as a"
            .. " whole. At its top the **Templates** section applies a role template or a look and opens the setup"
            .. " wizard (see [[Templates|Raid-Templates]]). Applying a template or a profile, copying between sizes or from a character and importing several sizes are"
            .. " each one change: **Undo** takes the last one back (once; any other change to the raid settings, and"
            .. " logging out, ends it). Nothing here"
            .. " works in combat.", "",
        "**On this page:** [Templates](#templates) · [Own profiles](#own-profiles) · [Copy between sizes](#copy-between-sizes) ·"
            .. " [Copy from another character](#copy-from-another-character) · [Reset](#reset) · [Export](#export)"
            .. " · [Import](#import)", "",
        "## Templates", "",
        ("**%s** picks a role template or a look, **%s** the size you edit or all sizes, **%s** sets it,"
            .. " **%s** takes it back; **%s** opens the setup wizard. What each template sets:"
            .. " [[Templates|Raid-Templates]]."):format(L.RAID_TEMPLATE_PICK, L.RAID_TEMPLATE_TARGET,
            L.RAID_TEMPLATE_APPLY, L.RAID_TEMPLATE_UNDO, L.RAID_WIZARD_TITLE), "",
        "## Own profiles", "",
        ("**Save as** keeps your raid settings under a name, for every character of your account: **All"
            .. " sizes** (the default) or one size, every setting as it shows (positions included; not the"
            .. " character's own settings such as click-casting or the buff watch). A name has at most %d letters;"
            .. " a name in use asks for a second click and then replaces that profile. Up to %d own profiles."
            .. " **Apply** puts a profile of all sizes into each size it holds; a profile of one size goes to the"
            .. " size you pick under **Apply to**, or to all of them. **Delete** takes two clicks. Profiles saved by"
            .. " earlier versions (one size) still load; a profile of all sizes needs this version or newer:"
            .. " going back to an older version loses the profiles of all sizes (they load there empty)."):format(
            T.OWN_NAME_LETTERS, T.OWN_MAX), "",
        "## Copy between sizes", "",
        "Copies one size onto another as it shows. **Everything** copies every setting; **Without layout and"
            .. " sizes** copies how the cells behave and look but keeps the target's layout and sizes: the"
            .. " settings below stay as they are. Click-casting, the buff watch, the name lists and the minimap"
            .. " button belong to the character and are the same at every size: there is nothing to copy.", "" }
    for _, tab in ipairs(RaidSchema.TABS) do
        local sections = tab.alike and { tab.sections[1] } or tab.sections
        for _, sec in ipairs(sections) do
            local names, seen = {}, {}
            for _, key in ipairs(sec.keys) do
                local name = RaidSchema.Label(key)
                if RS.Get(key).class == "layout" and not seen[name] then
                    seen[name] = true
                    names[#names + 1] = name
                end
            end
            if #names > 0 then
                local title = tab.alike and "Each own panel" or RaidSchema.SectionTitle(sec.id)
                lines[#lines + 1] = ("- **%s**: %s"):format(title, table.concat(names, ", "))
            end
        end
    end
    for _, l in ipairs({ "",
        "The rest (grouping, sorting, the class order, colors, textures, fonts, borders, heals, which debuffs,"
            .. " icons and indicators show, the special panels on or off) is copied.", "",
        "On purpose, an own panel counts as layout as a whole: an own panel's borders, grouping and whether it"
            .. " shows are part of how you arranged the raid, so they stay too. The main panel's and the special"
            .. " panels' borders, grouping and on/off are how the cells behave, and are copied.", "",
        "## Copy from another character", "",
        "Takes one size of another of your characters (every character with raid settings is listed) onto the"
            .. " size you pick, after a second click, as one change (**Undo** beside it takes it back). The"
            .. " click-casting bindings of another character are copied on"
            .. " the Click-casting tab.", "",
        "## Reset", "",
        "Puts one size back to its defaults, after a second click.", "",
        "## Export", "",
        "**All sizes** (the default) gives one text with the Party, 10, 20 and 40 player settings; or pick"
            .. " one size. The character's own settings are not in it. Copy the text to share it or keep a backup. A"
            .. " text of all sizes has a format of its own: an older version refuses it (\"made by a newer"
            .. " version\") rather than setting only some sizes. A text of all sizes from 0.78 or older has no Party:"
            .. " importing it leaves the Party profile as it is.", "",
        "## Import", "",
        "Paste a text and click **" .. L.IMPORT .. "**. A text of one size replaces the size picked under **"
            .. L.RAID_PROFILES_IMPORT_TO .. "**. A text of all sizes names them and asks for a second click,"
            .. " then replaces every size it holds as one change (**Undo** takes it back). Texts exported by"
            .. " earlier versions (one size) still import. Entries this version cannot read are left out and"
            .. " counted." }) do
        lines[#lines + 1] = l
    end
    write("Raid-Profiles.md", lines)
    raidPages[#raidPages + 1] = { "Raid-Profiles", "Profiles" }
end

-- Templates and the setup wizard (Raid/Templates.lua, Raid/TemplateData.lua,
-- Raid/Wizard.lua): no tab of their own, a page after the tabs' pages.
do
    local T, Page = ns.RaidTemplates, ns.RaidTemplatesPage
    -- A raid setting's name with its section's ("Main tanks: Show the
    -- panel"): many share their words.
    local sectionOf = {}
    for _, tab in ipairs(RaidSchema.TABS) do
        for _, sec in ipairs(tab.sections) do
            for _, key in ipairs(sec.keys) do sectionOf[key] = sec.id end
        end
    end
    local function settingName(key)
        local name = RaidSchema.Label(key)
        if sectionOf[key] then
            name = RaidSchema.SectionTitle(sectionOf[key]) .. ": " .. name
        end
        return name
    end
    local function sizeName(size) return RaidSchema.EnumText(RS.Get("sizeMode"), tostring(size)) end
    -- A template's value: per size where it differs.
    local function templateValue(key, v)
        local def = RS.Get(key)
        if type(v) == "table" and v[10] ~= nil then
            local parts = {}
            for _, size in ipairs(ns.Raid.SIZES) do
                parts[#parts + 1] = ("%s: %s"):format(sizeName(size), valueText(def, v[size], RaidSchema.EnumText))
            end
            return table.concat(parts, "; ")
        end
        return valueText(def, v, RaidSchema.EnumText)
    end
    local function sortedKeys(values)
        local keys = {}
        for key in pairs(values) do keys[#keys + 1] = key end
        table.sort(keys, function(a, b) return settingName(a) < settingName(b) end)
        return keys
    end
    -- Spells the test client does not know, by their English names.
    local MORE_NAMES = { [1022] = "Blessing of Protection", [633] = "Lay on Hands", [1044] = "Blessing of Freedom",
        [7328] = "Redemption", [2006] = "Resurrection", [2008] = "Ancestral Spirit", [18562] = "Swiftmend",
        [29166] = "Innervate", [20484] = "Rebirth" }
    local function spellName(id) return C_Spell.GetSpellName(id) or MORE_NAMES[id] or ("spell " .. id) end
    local function htmlTable(lines, headings, widths, rows)
        lines[#lines + 1] = "<table>"
        local head = {}
        for i, h in ipairs(headings) do head[i] = ('<th align="left" width="%d">%s</th>'):format(widths[i], h) end
        lines[#lines + 1] = "<thead><tr>" .. table.concat(head) .. "</tr></thead>"
        lines[#lines + 1] = "<tbody>"
        for _, row in ipairs(rows) do lines[#lines + 1] = "<tr><td>" .. table.concat(row, "</td><td>") .. "</td></tr>" end
        lines[#lines + 1] = "</tbody>"
        lines[#lines + 1] = "</table>"
        lines[#lines + 1] = ""
    end
    local ROLE_TEXT = {
        healer = "Wider cells with the missing health, heals, overheal and shields, the debuff row and the dispel"
            .. " icon, range fading. A class with group buffs also gets the buff watch window, and its helpful"
            .. " spells that last on a member, as far as your spell book knows them, show as corner indicators"
            .. " (your own casts): heals over time, and shields such as Power Word: Shield and Earth Shield:",
        tank = "Compact cells, the aggro border, the main tanks panel. No filter for boss debuffs exists: the debuff"
            .. " row stays off and the center icon shows any dispellable debuff. No heal prediction.",
        dps = "Small cells by group, every group in one line, no second line, no heal prediction, only the debuffs"
            .. " you can dispel.",
        dispel = "The DPS template, with the dispel icon large and the cell tinted in the debuff's color. Its"
            .. " click-casting suggestion (in the wizard) puts your dispel on the plain left click.",
    }
    local lines = { GENERATED, "", "# Raid frames: Templates and setup wizard", "",
        "A template sets many raid settings in one go. The **Templates** section at the top of the raid window's"
            .. " **Profiles** page (the last entry of the top bar) applies a role template or a look to the size you edit or to all"
            .. " sizes. A template sets only the settings listed below; everything else stays as it is."
            .. " Applying is one change, and **Undo** takes back the last one (once; any other change to the raid"
            .. " settings, and logging out, ends it). Nothing"
            .. " is applied in combat.", "",
        "**On this page:** [Role templates](#role-templates) · [Looks](#looks) · [Own templates](#own-templates) ·"
            .. " [Setup wizard](#setup-wizard)", "",
        "## Role templates", "" }
    for _, t in ipairs(T.ROLES) do
        lines[#lines + 1] = "### " .. L["RAID_TEMPLATE_" .. t.id]
        lines[#lines + 1] = ""
        lines[#lines + 1] = ROLE_TEXT[t.id]
        lines[#lines + 1] = ""
        if t.id == "healer" then
            for _, class in ipairs(ns.RaidBuffData.CLASSES) do
                local hots = T.HOTS[class]
                if hots then
                    local names = {}
                    for _, hot in ipairs(hots) do
                        names[#names + 1] = ("%s (%s)"):format(spellName(hot.spell),
                            RaidSchema.SectionTitle("indicator" .. hot.indicator))
                    end
                    lines[#lines + 1] = ("- %s: %s"):format(LOCALIZED_CLASS_NAMES_MALE[class] or class,
                        table.concat(names, ", "))
                end
            end
            lines[#lines + 1] = ""
        end
        local rows = {}
        for _, key in ipairs(sortedKeys(t.values)) do
            rows[#rows + 1] = { "<b>" .. cell(settingName(key)) .. "</b>", cell(templateValue(key, t.values[key])) }
        end
        htmlTable(lines, { "Setting", "Value" }, { 300, 596 }, rows)
    end
    lines[#lines + 1] = "## Looks"
    lines[#lines + 1] = ""
    lines[#lines + 1] = "A look sets only how the cells look; a role template never touches these, so a role and a"
        .. " look add up. **Forever** is the default look."
    lines[#lines + 1] = ""
    local heads, widths, rows = { "Setting" }, { 230 }, {}
    for _, look in ipairs(T.LOOKS) do
        heads[#heads + 1] = L["RAID_TEMPLATE_" .. look.id]
        widths[#widths + 1] = 222
    end
    for _, key in ipairs(sortedKeys(T.LOOKS[1].values)) do
        local row = { "<b>" .. cell(settingName(key)) .. "</b>" }
        for _, look in ipairs(T.LOOKS) do row[#row + 1] = cell(templateValue(key, look.values[key])) end
        rows[#rows + 1] = row
    end
    htmlTable(lines, heads, widths, rows)
    for _, l in ipairs({ "## Own templates", "",
        ("Your own templates are your own profiles, on the [[Profiles|Raid-Profiles]] tab: all sizes or"
            .. " one under a name (at most %d letters; a name in use replaces it after a second click), for every"
            .. " character of your account, applied like the shipped ones (with **Undo**), deleted after a second"
            .. " click. Up to %d own templates."):format(T.OWN_NAME_LETTERS, T.OWN_MAX), "",
        "## Setup wizard", "",
        "The wizard opens by itself once: the first time a character whose raid settings nobody has changed opens"
            .. " the raid window, after the login loading screen is gone, out of combat and while the interface is"
            .. " shown (otherwise it waits for the next time). **Setup wizard** (**Open…**), the first row of the"
            .. " General tab and a row on the Profiles page, opens it at any time (not in combat). Its steps: your"
            .. " role template (suggested from your specialization's role, else your assigned role, else your class),"
            .. " the layout (grouping, groups side by side or stacked, cell size), the indicators (your heals over"
            .. " time on empty corners; a corner in use keeps its spells), healing and warnings (the debuff"
            .. " row, your HoTs on the health bar, the low mana warning), click-casting (a preset below: only empty"
            .. " slots are filled, a spell bound already is not bound again, a slot in use shows what it keeps; and"
            .. " the binding card), a look, which raid sizes, and a summary. A class without a preset skips the"
            .. " click-casting step, a class without a heal over time the indicators step.", "",
        "For untouched raid settings the wizard suggests the role and all sizes; with a healer or dispel role"
            .. " also every empty slot of the preset, the corners and the binding card, ticked. Once you have changed"
            .. " anything, every choice starts at **Keep** (with what you have now), nothing is ticked, and the"
            .. " size you edit is picked. **Apply** sets all of it as one change, which **Undo** takes back."
            .. " Nothing is set or bound before Apply.", "",
        "Click-casting presets (also on the [[Click-casting|Raid-Click-casting]] tab), in this order; the"
            .. " first one your spell book knows of each entry:", "" }) do
        lines[#lines + 1] = l
    end
    rows = {}
    local Presets = ns.RaidClickPresets
    for _, class in ipairs(ns.RaidBuffData.CLASSES) do
        local spells = Presets.SPELLS[class]
        if spells then
            local parts = {}
            for _, entry in ipairs(spells) do
                local names = {}
                for _, id in ipairs(type(entry) == "table" and entry or { entry }) do names[#names + 1] = spellName(id) end
                parts[#parts + 1] = table.concat(names, " or ")
            end
            rows[#rows + 1] = { "<b>" .. cell(LOCALIZED_CLASS_NAMES_MALE[class] or class) .. "</b>",
                cell(table.concat(parts, " · ")) }
        end
    end
    htmlTable(lines, { "Class", "Spells" }, { 150, 746 }, rows)
    lines[#lines] = nil
    write("Raid-Templates.md", lines)
    raidPages[#raidPages + 1] = { "Raid-Templates", "Templates" }
end

-- Sidebar ---------------------------------------------------------------------------
do
    local lines = { GENERATED, "", "**[[Home]]**", "", "**[[FAQ]]**", "", "**Settings**", "" }
    for _, page in ipairs(pages) do lines[#lines + 1] = ("- [[%s|%s]]"):format(page[2], page[1]) end
    -- The raid pages as the window's top bar groups them: General's, a
    -- size's, then Profiles and Templates.
    local heads = { general = "**Raid frames: General**", size = "**Raid frames: per size**",
        other = "**Raid frames: Profiles**" }
    local group
    for _, page in ipairs(raidPages) do
        local g = page.group or "other"
        if g ~= group then
            lines[#lines + 1] = ""
            lines[#lines + 1] = heads[g]
            lines[#lines + 1] = ""
            group = g
        end
        lines[#lines + 1] = ("- [[%s|%s]]"):format(page[2], page[1])
    end
    write("_Sidebar.md", lines)
end

local all = {}
for _, page in ipairs(pages) do all[#all + 1] = page end
for _, page in ipairs(raidPages) do all[#all + 1] = page end
WIKI_PAGES = all
if not rawget(_G, "WIKI_OUT") then
    print(("wrote %d settings pages, %d raid pages and the sidebar to docs/wiki/"):format(#pages, #raidPages))
end
