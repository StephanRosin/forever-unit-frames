local M = H.M
local ns = H.LoadAddon()
M.FireEvent("PLAYER_LOGIN")
M.RunTimers()

SlashCmdList.FOREVERUNITFRAMES("")
H.checkTrue("slash opens window", ns.Options.IsOpen())
local found = false
for _, name in ipairs(UISpecialFrames) do if name == "ForeverUnitFramesOptions" then found = true end end
H.checkTrue("ESC closes window", found)

-- General page: the Frames tab first, the theme at its top, its font
-- beyond the frames, then the master switch;
-- Appearance starts with the scale, then the font.
ns.Options.Select("general")
H.check("general opens on Frames", ns.Options.currentTab, "frames")
local keys = {}
for _, row in ipairs(ns.Options.rows) do if row.key then keys[#keys + 1] = row.key end end
H.check("first general row: the theme", keys[1], "theme")
H.check("then its colour", keys[2], "themeColor")
H.check("then the theme's fonts", keys[3] .. " " .. keys[4], "themeBlizzardFonts themePlatynatorFont")
H.check("then the master switch", keys[5], "unitFrames")
H.check("then a frame's own switch", keys[6], "enabled")
ns.Options.SelectTab("appearance")
keys = {}
for _, row in ipairs(ns.Options.rows) do if row.key then keys[#keys + 1] = row.key end end
H.check("appearance: the scale first", keys[1], "globalScale")
H.check("then the font", keys[2], "fontFace")

-- Frame page, Layout tab; slider edits config
ns.Options.Select("player")
ns.Options.SelectTab("layout")
local widthRow
for _, row in ipairs(ns.Options.rows) do if row.key == "width" then widthRow = row end end
H.checkTrue("width row exists", widthRow)
M.Type(widthRow.edit, "310")
M.PressEnter(widthRow.edit)
H.check("width set through window", ns.Config.Get("player", "width"), 310)

-- Inherited font on frame page
ns.Options.SelectTab("text")
local sizeRow
for _, row in ipairs(ns.Options.rows) do if row.key == "fontSize" then sizeRow = row end end
H.checkTrue("font size inherited marker", sizeRow.inherited:IsShown())

-- Tab kept when switching frames
ns.Options.Select("target")
H.check("tab kept", ns.Options.currentTab, "text")

-- Live refresh from outside
ns.Options.SelectTab("layout")
SlashCmdList.FOREVERUNITFRAMES("set target width 280")
for _, row in ipairs(ns.Options.rows) do
    if row.key == "width" then H.check("row refreshed", row.edit:GetText(), "280") end
end

-- Combat lock
M.combat = true
M.FireEvent("PLAYER_REGEN_DISABLED")
local wr
for _, row in ipairs(ns.Options.rows) do if row.key == "width" then wr = row end end
H.check("slider disabled in combat", wr.slider._enabled, false)
H.check("edit box disabled in combat", wr.edit._enabled, false)
H.checkTrue("combat notice shown", ns.Options.combatNotice:IsShown())
M.SetCombat(false)
H.check("slider enabled after combat", wr.slider._enabled, true)
H.check("combat notice hidden", ns.Options.combatNotice:IsShown(), false)

-- General > Frames: one switch per frame, the frame's own "enabled".
ns.Options.Select("general")
ns.Options.SelectTab("frames")
local switches = {}
for _, row in ipairs(ns.Options.rows) do if row.key == "enabled" then switches[#switches + 1] = row end end
local frameCount = 0
for _, def in ipairs(ns.Units.List) do if not def.available or def.available() then frameCount = frameCount + 1 end end
H.check("frames tab: a switch per frame", #switches, frameCount)
H.check("frames tab: first of the general tabs", ns.Schema.Tabs("general")[1].id, "frames")
local targetSwitch
for i, def in ipairs(ns.Units.List) do if def.key == "target" then targetSwitch = switches[i] end end
targetSwitch.box:GetScript("OnClick")(targetSwitch.box)
H.check("switch off: target disabled", ns.Config.Get("target", "enabled"), false)
targetSwitch.box:GetScript("OnClick")(targetSwitch.box)
H.check("switch on again", ns.Config.Get("target", "enabled"), true)

-- Export / import (Import: two clicks, like Reset)
local function importNow()
    for _ = 1, 2 do ns.Options.importButton:GetScript("OnClick")(ns.Options.importButton) end
end
ns.Options.Select("profiles")
H.checkTrue("export filled", ns.Options.exportArea:GetText():match("^1;"))
ns.Options.importArea:SetText("1;pW222")
ns.Options.importButton:GetScript("OnClick")(ns.Options.importButton)
H.check("import asks to confirm", ns.Options.importButton.text:GetText(), ns.L.CONFIRM)
H.check("first click does not import", ns.Config.Get("player", "width") == 222, false)
ns.Options.importButton:GetScript("OnClick")(ns.Options.importButton)
H.check("import applied", ns.Config.Get("player", "width"), 222)
ns.Options.importArea:SetText("9;xx")
importNow()
H.check("bad import keeps settings", ns.Config.Get("player", "width"), 222)
-- Nothing readable: refused, not an all-defaults profile.
ns.Options.importArea:SetText("1;garbage")
importNow()
H.check("unreadable import keeps settings", ns.Config.Get("player", "width"), 222)
H.check("unreadable import: refused", ns.Options.importMessage:GetText(), ns.L.IMPORT_CODEC_FORMAT)
-- Partly readable: imported, the rest named.
ns.Options.importArea:SetText("1;pW224;garbage")
importNow()
H.check("partial import applied", ns.Config.Get("player", "width"), 224)
H.check("partial import: skipped named", ns.Options.importMessage:GetText(), ns.L.IMPORT_SKIPPED:format(1))
-- A raid size's export (Raid/Profiles.lua) is refused: one of 20 or 40
-- reads as nothing, one of 10 as the pet's target ("a").
ns.RaidConfig.Set("r20", "cellWidth", 120)
ns.RaidConfig.Set("r10", "cellWidth", 120)
ns.RaidConfig.Set("r10", "cellHeight", 40)
for _, size in ipairs({ 20, 10 }) do
    ns.Options.importArea:SetText(ns.RaidProfiles.Export(size))
    importNow()
    H.check("raid " .. size .. " export: settings kept", ns.Config.Get("player", "width"), 224)
    H.check("raid " .. size .. " export: pet's target untouched", next(ns.Config.Profile().pettarget or {}), nil)
    H.check("raid " .. size .. " export: refused", ns.Options.importMessage:GetText(), ns.L.IMPORT_RAID_STRING)
end

-- A unit text with only General ("g", a letter the raid registry has too)
-- is a unit profile: a raid export never holds general (GitHub #7).
do
    ns.Options.importArea:SetText("1;gFS14")
    importNow()
    H.check("general-only import applied", ns.Config.Get("general", "fontSize"), 14)
    H.check("general-only import: done", ns.Options.importMessage:GetText(), ns.L.IMPORT_DONE)
end

-- A unit text with only the boss frames' (or the pet's target's) letter
-- is a unit profile when the raid window cannot read it. (One the raid
-- could read too stays ambiguous and is refused.)
do
    ns.Options.importArea:SetText("1;b" .. ns.Settings.Get("bossSpacing").code .. "20")
    importNow()
    H.check("boss-only import applied", ns.Config.Get("boss", "bossSpacing"), 20)
    H.check("boss-only import: done", ns.Options.importMessage:GetText(), ns.L.IMPORT_DONE)
end

-- Position saved
local f = ns.Options.frame
f._points = { { "TOPLEFT", UIParent, "TOPLEFT", 100, -200 } }
f.titleBar:GetScript("OnDragStop")(f.titleBar)
H.check("window x saved", ForeverUnitFramesDB.window.x, 100)

SlashCmdList.FOREVERUNITFRAMES("")
H.check("slash toggles closed", ns.Options.IsOpen(), false)
SlashCmdList.FOREVERUNITFRAMES("help")
H.checkTrue("help printed", M.chat[#M.chat]:find("/fuf"))

-- Additional behaviour ------------------------------------------------------

local O, L = ns.Options, ns.L
local function click(button) button:GetScript("OnClick")(button) end
local function rowFor(key)
    for _, row in ipairs(O.rows) do if row.key == key then return row end end
end
local function hasAccentBorder(button)
    return button.borderColor == "accent"
end

-- Messages under the import button
O.Open("profiles")
O.importArea:SetText("1;pW230")
click(O.importButton); click(O.importButton)
H.check("import success message", O.importMessage:GetText(), L.IMPORT_DONE)
O.importArea:SetText("9;xx")
click(O.importButton); click(O.importButton)
H.check("import error message", O.importMessage:GetText(), L.IMPORT_CODEC_VERSION)
H.check("import error in red", O.importMessage._color[1], ns.Style.COLORS.error[1])
O.importArea:SetText("")
click(O.importButton)
H.check("empty import message", O.importMessage:GetText(), L.IMPORT_CODEC_EMPTY)

-- Open(scope, tab) and navigation highlight
O.Open("target", "bars")
H.check("open selects scope", O.currentScope, "target")
H.check("open selects tab", O.currentTab, "bars")
H.check("nav entry in accent", O.navButtons.target.text._color[1], ns.Style.COLORS.accent[1])
local function plate(b) return b.selectedArt.pieces[1].t:IsShown() end
H.checkTrue("nav plate shown on selected", plate(O.navButtons.target))
H.check("nav plate hidden on others", plate(O.navButtons.general), false)
H.checkTrue("arrow under the selected tab", O.tabButtons[2].arrow:IsShown())
H.check("no arrow under the others", O.tabButtons[1].arrow:IsShown(), false)
H.check("selected tab lit", O.tabButtons[2].activeArt.pieces[1].t:IsShown(), true)

-- Tab kept where the new scope has it (General has Bars too), else falls
-- back to the first one.
O.Select("general")
H.check("tab kept: General has Bars", O.currentTab, "bars")
O.Open("target", "text")
O.Select("general")
H.check("tab falls back", O.currentTab, "frames")

-- Frame-only footer buttons
H.check("copy hidden on general", O.copyRow:IsShown(), false)
H.check("reset frame hidden on general", O.resetFrameButton:IsShown(), false)

-- Copy from
O.Select("target")
H.checkTrue("copy shown on frame page", O.copyRow:IsShown())
ns.Config.Set("player", "height", 60)
click(O.copyRow.button)
local list = ns.Widgets.list
H.checkTrue("copy list open", list:IsShown())
H.check("copy list offers other frames only", #list.items, #ns.Units.List - 1)
H.check("copy item is player", list.items[1].value, "player")
H.check("copy button keeps its label", O.copyRow.button.text:GetText(), L.COPY_FROM)
click(list.rows[1])
H.check("copy applied", ns.Config.Get("target", "height"), 60)
H.check("copy keeps position", ns.Config.Get("target", "x"), 300)
H.check("copy label after select", O.copyRow.button.text:GetText(), L.COPY_FROM)
-- The copy can be undone from the same list, on that frame's page.
click(O.copyRow.button)
H.check("undo offered first", ns.Widgets.list.items[1].value, "__undo")
click(ns.Widgets.list.rows[1])
H.check("undo: height back", ns.Config.Get("target", "height") == 60, false)
click(O.copyRow.button)
H.check("undo used up", ns.Widgets.list.items[1].value, "player")
click(O.copyRow.button)

-- Reset frame: two clicks
ns.Config.Set("target", "width", 333)
click(O.resetFrameButton)
H.check("reset frame asks to confirm", O.resetFrameButton.text:GetText(), L.CONFIRM)
H.check("first click does not reset", ns.Config.Get("target", "width"), 333)
click(O.resetFrameButton)
H.check("second click resets frame", ns.Config.Get("target", "width"), 220)
H.check("reset frame label restored", O.resetFrameButton.text:GetText(), L.RESET_FRAME)
ns.Config.Set("target", "width", 333)
click(O.resetFrameButton)
M.RunTimers()
H.check("confirm expires", O.resetFrameButton.text:GetText(), L.RESET_FRAME)
click(O.resetFrameButton)
H.check("click after expiry only arms", ns.Config.Get("target", "width"), 333)
O.Select("player")
H.check("switching frames disarms", O.resetFrameButton.text:GetText(), L.RESET_FRAME)
click(O.resetFrameButton)
H.check("player reset only armed", ns.Config.Get("target", "width"), 333)
M.RunTimers()

-- Reset all: two clicks
O.Open("profiles")
click(O.resetAllButton)
H.check("reset all asks to confirm", O.resetAllButton.text:GetText(), L.CONFIRM)
H.check("reset all waits", ns.Config.Get("target", "width"), 333)
-- Another setting changed meanwhile (a slider on the same page): the
-- armed button keeps saying so.
ns.Config.Set("player", "height", 47)
H.check("still armed: still says so", O.resetAllButton.text:GetText(), L.CONFIRM)
H.check("still armed: still red", O.resetAllButton.text._color[2], ns.Style.COLORS.error[2])
click(O.resetAllButton)
H.check("reset all applied", ns.Config.Get("target", "width"), 220)
H.check("reset all label restored", O.resetAllButton.text:GetText(), L.RESET_ALL)

-- Test mode button
click(O.testButton)
H.checkTrue("test mode on from button", ns.TestMode.IsOn())
H.checkTrue("test button accent border", hasAccentBorder(O.testButton))
O.testButton:GetScript("OnLeave")(O.testButton)
H.checkTrue("accent border survives hover leave", hasAccentBorder(O.testButton))
click(O.testButton)
H.check("test mode off from button", ns.TestMode.IsOn(), false)
H.check("test button normal border", hasAccentBorder(O.testButton), false)

-- Unlock / lock button
H.check("unlock label", O.unlockButton.text:GetText(), L.UNLOCK_FRAMES)
click(O.unlockButton)
H.checkTrue("frames unlocked", ns.Movers.IsUnlocked())
H.check("lock label", O.unlockButton.text:GetText(), L.LOCK_FRAMES)
SlashCmdList.FOREVERUNITFRAMES("lock")
H.check("label follows /fuf lock", O.unlockButton.text:GetText(), L.UNLOCK_FRAMES)
click(O.unlockButton)
click(O.unlockButton)
H.check("button locks again", ns.Movers.IsUnlocked(), false)

-- Frame highlight
O.Select("player")
local hl = ns.Frames.player.optionsHighlight
H.checkTrue("highlight created", hl)
H.check("highlight visible", hl[1]:GetAlpha(), 1)
H.check("highlight accent", hl[1]._color[3], ns.Style.COLORS.accent[3])
M.RunTimers()
H.check("highlight faded out", hl[1]:GetAlpha(), 0)

-- List closes when the window hides
O.Open("general", "appearance")
local fontRow = rowFor("fontFace")
click(fontRow.button)
H.checkTrue("font list open", list:IsShown())
O.Close()
H.check("list closed with window", list:IsShown(), false)

-- Unknown subcommand prints help
SlashCmdList.FOREVERUNITFRAMES("bogus")
H.check("unknown prints help", M.chat[#M.chat]:find(L.HELP, 1, true) ~= nil, true)

-- Opening in combat shows the window locked; footer buttons too
M.combat = true
M.FireEvent("PLAYER_REGEN_DISABLED")
O.Open("player", "layout")
H.checkTrue("notice when opened in combat", O.combatNotice:IsShown())
H.check("row locked when opened in combat", rowFor("width").slider._enabled, false)
H.check("footer locked in combat", O.testButton:IsEnabled(), false)
O.SelectTab("text")
H.check("new page locked in combat", rowFor("classIconSize").slider._enabled, false)
M.SetCombat(false)
H.checkTrue("footer unlocked after combat", O.testButton:IsEnabled())
O.Close()

-- Position: first open uses the default, a saved one is restored
ns = H.LoadAddon()
M.FireEvent("PLAYER_LOGIN")
ns.Options.Open()
local p, rel, relP, x, y = ns.Options.frame:GetPoint(1)
H.check("default point", p, "TOPLEFT")
H.check("default x", x, 60)
H.check("default y", y, -120)
H.check("default relative", rel, UIParent)

ns = H.LoadAddon()
M.FireEvent("PLAYER_LOGIN")
ForeverUnitFramesDB.window = { point = "BOTTOMLEFT", relativePoint = "BOTTOMLEFT", x = 10, y = 20 }
ns.Options.Open()
p, rel, relP, x, y = ns.Options.frame:GetPoint(1)
H.check("restored point", p, "BOTTOMLEFT")
H.check("restored relative point", relP, "BOTTOMLEFT")
H.check("restored x", x, 10)
H.check("restored y", y, 20)
H.check("window strata", ns.Options.frame:GetFrameStrata(), "HIGH")

-- Every header on the profile page is translated.
O = ns.Options
O.Open("profiles")
local headers = {}
for _, f in ipairs(M.frames) do
    if f.label and f.line and f.label:GetText() then headers[f.label:GetText()] = true end
end
H.checkTrue("profile reset header translated", headers[ns.L.RESET] and ns.L.RESET == "Reset")
H.check("no raw RESET key shown", headers.RESET, nil)

-- Reported: scrolling the page with the wheel changed whatever slider came
-- under the cursor. Over a slider the wheel scrolls the page; only with
-- Shift held it moves the slider.
do
    O.Open("player", "layout")
    local row = rowFor("width")
    local scroll = row.slider
    while scroll and scroll:GetObjectType() ~= "ScrollFrame" do scroll = scroll:GetParent() end
    H.checkTrue("the page is a scroll frame", scroll)
    scroll:SetVerticalScroll(0)
    scroll._vrange = 500
    local before = ns.Config.Get("player", "width")
    M.shiftDown = false
    row.slider:GetScript("OnMouseWheel")(row.slider, -1)
    H.check("wheel over a slider: value unchanged", ns.Config.Get("player", "width"), before)
    H.checkTrue("wheel over a slider: the page scrolled", scroll:GetVerticalScroll() > 0)
    M.shiftDown = true
    row.slider:GetScript("OnMouseWheel")(row.slider, 1)
    H.checkTrue("Shift + wheel: the slider moves", ns.Config.Get("player", "width") ~= before)
    M.shiftDown = false
    O.Close()
end
