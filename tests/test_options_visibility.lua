-- Both menus share the controls but not their preferences. The mock
-- doesn't resolve anchors, so supply actual bounds for the edge cases.
local M, ns = H.M, H.LoadAddon()
M.units.player = { name = "Me", class = "MAGE", health = 1, healthMax = 1 }
M.FireEvent("PLAYER_LOGIN")
M.RunTimers()
local O, R = ns.Options, ns.RaidOptions
local function click(button) button:GetScript("OnClick")(button) end
local function mouse(s, event, button) s:GetScript(event)(s, button or "LeftButton") end
local function find(menu, key)
    for _, row in ipairs(menu.rows) do if row.key == key then return row end end
    error("missing " .. key)
end

O.Open("player", "layout")
R.Open(20, "cell")
local unit, raid = O.frame, R.frame
local function testFade(frame, row, prefs)
    local slider, bar = row.slider, frame.titleBar
    mouse(slider, "OnMouseDown", "RightButton")
    H.check("right button stays opaque", frame:GetAlpha(), 1)
    mouse(slider, "OnMouseDown")
    H.check("default drag opacity", frame:GetAlpha(), 0.3)
    H.checkTrue("legible row", row._ignoreAlpha and row.dragBackground:IsShown())
    H.checkTrue("legible title", bar._ignoreAlpha)
    M.FireEvent("GLOBAL_MOUSE_UP", "RightButton")
    H.check("other button does not interrupt", frame:GetAlpha(), 0.3)
    M.FireEvent("GLOBAL_MOUSE_UP", "LeftButton")
    H.check("release outside", frame:GetAlpha(), 1)
    H.checkTrue("normal inheritance", not row._ignoreAlpha and not bar._ignoreAlpha and not row.dragBackground:IsShown())
    local opacity = frame.opacity
    mouse(opacity, "OnMouseDown")
    opacity:SetValue(45)
    opacity:GetScript("OnValueChanged")(opacity, 45, true)
    H.check("live preview of opacity", frame:GetAlpha(), 0.45)
    mouse(opacity, "OnMouseUp")
    H.check("window preference", prefs.dragOpacity, 45)
    mouse(slider, "OnMouseDown")
    H.check("chosen opacity", frame:GetAlpha(), 0.45)
    mouse(slider, "OnMouseUp")
    H.check("local release", frame:GetAlpha(), 1)
    mouse(slider, "OnMouseDown")
    slider:GetScript("OnHide")(slider)
    H.check("hidden slider", frame:GetAlpha(), 1)
end
local db = ForeverUnitFramesDB
testFade(unit, find(O, "width"), db.windowOptions)
testFade(raid, find(R, "cellWidth"), db.raidWindowOptions)

local widthRow = find(O, "width")
mouse(widthRow.slider, "OnMouseDown")
widthRow.slider:GetScript("OnValueChanged")(widthRow.slider, 310, true)
H.check("width updates before release", ns.Config.Get("player", "width"), 310)
H.check("refresh keeps fading", unit:GetAlpha(), 0.45)
mouse(widthRow.slider, "OnMouseUp")

local function checkWindow(menu, compact, normal)
    local f, page = menu.frame, menu.page
    local sc = f.scroll
    sc._vrange = 200
    sc:SetVerticalScroll(120)
    menu.searchBox:SetText("health")
    click(f.foldButton)
    H.checkTrue("still open", menu.IsOpen())
    H.checkTrue("only title and rim", f:GetHeight() == 60 and not f.body:IsVisible() and f.plus:IsVisible())
    H.checkTrue("search closed", not menu.searchBox:IsVisible() and not menu.searchBox.list:IsShown())
    H.checkTrue("footer out of the way", not menu.unlockButton:IsVisible())
    H.checkTrue("test mode stays on", ns.RaidTestMode.IsOn())
    H.check("still editing twenty", ns.RaidTestMode.PreviewSize(), 20)
    click(f.foldButton)
    H.check("unfold restores page", menu.page, page)
    H.check("unfold restores scroll", sc:GetVerticalScroll(), 120)
    H.checkTrue("search and footer back", menu.searchBox:IsVisible() and menu.unlockButton:IsVisible())
    click(f.compactButton)
    H.check("smallest width", f:GetWidth(), compact)
    H.check("smallest height", f:GetHeight(), 590)
    H.check("compact without zoom", f:GetScale(), 1)
    H.check("same offset", sc:GetVerticalScroll(), 120)
    H.check("test mode after resize", ns.RaidTestMode.PreviewSize(), 20)
    local small = menu.page
    click(f.compactButton)
    H.check("automatic width", f:GetWidth(), normal)
    H.check("reuse automatic page", menu.page, page)
    click(f.compactButton)
    H.check("reuse compact page", menu.page, small)
end
click(R.testButton)
checkWindow(O, 820, 1120)
H.check("unit compact is independent", raid:GetWidth(), 1160)
checkWindow(R, 900, 1160)
H.check("keep scope", O.currentScope, "player")
H.check("keep tab", R.currentTab, "cell")
click(raid.foldButton)
UIParent:SetSize(1365, 768)
M.FireEvent("UI_SCALE_CHANGED")
H.checkTrue("still folded", raid.folded)
click(raid.foldButton)
H.check("compact survives resolution change", raid:GetWidth(), 900)
click(raid.compactButton)
H.check("auto uses new size", raid:GetWidth(), 1020)
click(raid.foldButton)
click(raid.titleBar.close)
H.check("real close ends preview", ns.RaidTestMode.IsOn(), false)
R.Open(20, "cell")
H.checkTrue("reopened expanded", raid.body:IsVisible() and not raid.folded)

local s = find(O, "width").slider
mouse(s, "OnMouseDown")
M.combat = true
M.FireEvent("PLAYER_REGEN_DISABLED")
H.check("combat restores opacity", unit:GetAlpha(), 1)
mouse(s, "OnMouseDown")
H.check("disabled slider stays opaque", unit:GetAlpha(), 1)
M.SetCombat(false)
mouse(s, "OnMouseDown")
O.Close()
H.check("closing cancels drag", unit:GetAlpha(), 1)
O.Open("profiles")
O.importArea:SetText("unfinished")
click(unit.compactButton)
H.check("unsubmitted input retained", O.importArea:GetText(), "unfinished")
R.ShowProfiles()
ns.RaidProfilesPage.importArea:SetText("draft")
click(raid.compactButton)
H.check("raid import retained", ns.RaidProfilesPage.importArea:GetText(), "draft")
H.check("profiles has no tab", R.view, "profiles")

local function checkEdge(f, x, y, expectedX, expectedY)
    function f:GetLeft() return x end
    function f:GetTop() return y end
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, y)
    f.titleBar:GetScript("OnDragStop")(f.titleBar)
    H.check("horizontal grip", select(4, f:GetPoint()), expectedX)
    H.check("title reachable", select(5, f:GetPoint()), expectedY)
end
checkEdge(unit, -1500, -500, 160 - 980, 60)
checkEdge(raid, 2000, 1300, 1365 - 160, 768)
checkEdge(unit, -420, 340, -420, 340)
H.check("save partial position", db.window.x, -420)
click(unit.foldButton)
checkEdge(unit, 1500, 10, 1365 - 320, 60)
H.check("do not save folded size as position", db.window.x, -420)
unit.GetLeft = function() return 1365 - 320 end
unit.GetTop = function() return 60 end
click(unit.foldButton)
H.check("moved title carries window", db.window.x, 1365 - 320)
H.check("no Lua errors", #M.errors, 0, M.errors[1])

-- Build the windows again using only the saved preferences.
local reload = H.LoadAddon()
_G.ForeverUnitFramesDB = { windowOptions = { compact = true, dragOpacity = 55 },
    raidWindowOptions = { dragOpacity = -4 } }
M.FireEvent("PLAYER_LOGIN")
M.RunTimers()
reload.Options.Open()
H.check("reload compact", reload.Options.frame:GetWidth(), 820)
H.check("reload opacity", reload.Options.frame.opacity:GetValue(), 55)
UIParent:SetSize(960, 720)
reload.RaidOptions.Open()
H.check("corrupt opacity", reload.RaidOptions.frame.opacity:GetValue(), 30)
H.check("small screen starts on screen", select(4, reload.RaidOptions.frame:GetPoint()), 60)
H.check("reload Lua errors", #M.errors, 0, M.errors[1])
