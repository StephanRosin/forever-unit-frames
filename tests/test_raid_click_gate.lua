-- Blizzard's click bindings (SecureTemplates.lua: SecureUnitButton_OnClick)
-- come first on a unit button: a target or menu click only acts when the
-- click is bound to an interaction there, and the default profile binds
-- only the plain left and right clicks. So Target on any other click is
-- written as a macro, and the menu anywhere else goes through the frame's
-- own menu button (Raid/ClickCast.lua, Raid/Settings.lua).
local M = H.M
local ns = H.LoadAddon()
local RC, RS, Header, Cell = ns.RaidConfig, ns.RaidSettings, ns.RaidHeader, ns.RaidCell

-- The mock treats these templates as unit buttons: the XML says so.
for template, file in pairs({ ForeverUnitFramesRaidButtonTemplate = "Raid/Cell.xml",
    ForeverUnitFramesPartyButtonTemplate = "Units/Party.xml",
    ForeverUnitFramesPartyPetButtonTemplate = "Units/PartyPets.xml" }) do
    H.checkTrue(template .. " is a unit button", M.UNIT_BUTTON_TEMPLATES[template]
        and H.ReadFile(file):find('name="' .. template .. '" virtual="true" inherits="SecureUnitButtonTemplate', 1,
            true))
end

ns.Config.Use({})
ns.RaidProfiles.Attach({})
ns.RaidSize.Update()
Header.Create()
ns.ClickCast.ApplyAll()
M.SetRaidRoster({ { name = "A", class = "PRIEST", subgroup = 1, unit = { health = 1, healthMax = 1 } },
    { name = "B", class = "MAGE", subgroup = 1, unit = { health = 1, healthMax = 1 } } })
M.RunTimers()
local cell = Cell.buttons[1]
H.checkTrue("a cell", cell)

local function click(mouseButton, shift)
    M.shiftDown = shift or false
    local ran = M.SecureClick(cell, mouseButton)
    M.shiftDown = false
    return ran
end

-- The client, as modelled: plain left and right act; a modified click
-- that falls back to target or the menu would do nothing, so an empty
-- modified left click targets by the macro (CurseForge 19.11.2026).
H.check("left targets", click("LeftButton"), "target")
H.check("right: the menu", click("RightButton"), "togglemenu")
H.check("shift-left targets by the macro", click("LeftButton", true), "macro")
H.check("shift-right falls back to the menu: blocked", click("RightButton", true), nil)
-- A spell bound in Blizzard's click-binding window wins over ours.
M.clickBindings[#M.clickBindings + 1] = { button = "MiddleButton", modifiers = 1, type = 1 }
RC.Set("general", "click3Shift", "assist")
M.shiftDown = true
H.check("Blizzard's binding wins", M.SecureClick(cell, "MiddleButton"), "clickbinding")
M.shiftDown = false
H.check("it ran once", #M.clickBindingRuns, 1)

-- Target on a modified click: a macro on the unit under the mouse (the
-- cell clicked).
RC.Set("general", "click1Shift", "target")
H.check("shift-left: a macro", cell:GetAttribute("shift-type1"), "macro")
H.check("its text", cell:GetAttribute("shift-macrotext1"), "/target [@mouseover]")
H.check("shift-left now acts", click("LeftButton", true), "macro")
-- On a plain click other than left and right too.
RC.Set("general", "click3", "target")
H.check("middle: a macro", cell:GetAttribute("*type3"), "macro")
H.check("middle's text", cell:GetAttribute("*macrotext3"), "/target [@mouseover]")
-- The plain left and right clicks keep the client's own targeting.
H.check("left: target itself", cell:GetAttribute("*type1"), "target")
H.check("left: no macro", cell:GetAttribute("*macrotext1"), nil)
RC.Set("general", "click2", "target")
H.check("right: target itself", cell:GetAttribute("*type2"), "target")
H.check("right targets", click("RightButton"), "target")
-- Something else again: the macro is gone.
RC.Set("general", "click1Shift", "focus")
H.check("shift-left focuses", cell:GetAttribute("shift-type1"), "focus")
H.check("the macro cleared", cell:GetAttribute("shift-macrotext1"), nil)

-- The menu on any click (CurseForge 10.12.2026: only the plain right
-- click opened it).
H.check("menu on the plain right", RS.Validate(RS.Get("click2"), "menu"), "menu")
H.check("menu on the plain left", RS.Validate(RS.Get("click1"), "menu"), "menu")
H.check("menu on shift-right too", RS.Validate(RS.Get("click2Shift"), "menu"), "menu")
H.check("menu on shift-left", RS.Validate(RS.Get("click1Shift"), "menu"), "menu")
H.check("menu on the middle", RS.Validate(RS.Get("click3"), "menu"), "menu")
H.check("target anywhere", RS.Validate(RS.Get("click4CtrlAlt"), "target"), "target")
local function kinds(key)
    return table.concat(ns.Raid.SlotKinds(ns.Raid.CLICK_SLOT_BY_KEY[key]), ",")
end
H.check("plain left's kinds", kinds("click1"), ",target,focus,assist,menu,spell,item,macro")
H.check("shift-left's kinds", kinds("click1Shift"), ",target,focus,assist,menu,spell,item,macro")
H.check("ctrl-alt-right's kinds", kinds("click2CtrlAlt"), ",target,focus,assist,menu,spell,item,macro")

-- The menu on Ctrl-Alt-right (a CurseForge request), the plain right
-- click free for a cast: a click on the cell's menu button, which opens
-- the menu for the cell's unit without Blizzard's check.
RC.Set("general", "click2CtrlAlt", "menu")
RC.Set("general", "click2", "assist")
H.check("ctrl-alt-right: a click", cell:GetAttribute("alt-ctrl-type2"), "click")
local delegate = cell:GetAttribute("alt-ctrl-clickbutton2")
H.check("on the cell's menu button", delegate, cell.fufMenuButton)
H.check("the button belongs to the cell", delegate and delegate:GetParent(), cell)
H.check("it opens the menu", delegate and delegate:GetAttribute("type"), "togglemenu")
H.check("for its parent's unit", delegate and delegate:GetAttribute("useparent-unit"), true)
H.check("on the release", delegate and delegate:GetAttribute("useOnKeyDown"), false)
H.check("never under the mouse", delegate and delegate._mouse, false)
local function ctrlAlt(mouseButton)
    M.ctrlDown, M.altDown = true, true
    local ran = M.SecureClick(cell, mouseButton)
    M.ctrlDown, M.altDown = false, false
    return ran
end
M.menu = nil
H.check("ctrl-alt-right opens the menu", ctrlAlt("RightButton"), "click")
H.check("the cell's unit", M.menu and M.menu.contextData.unit, cell:GetAttribute("unit"))
H.check("the menu's frame is the cell", ns.FrameMenu.Owner(M.menu and M.menu.contextData), cell)
M.clickBindings[2] = { button = "RightButton", modifiers = 6, type = 3, interaction = 2 }
M.menu = nil
H.check("Blizzard's binding moved there: still the menu", ctrlAlt("RightButton"), "click")
H.checkTrue("opened", M.menu)
-- One menu button per frame, however often the bindings are written.
ns.ClickCast.ApplyAll()
H.check("the same menu button", cell:GetAttribute("alt-ctrl-clickbutton2"), delegate)
-- Gone with the binding.
RC.Set("general", "click2CtrlAlt", "")
H.check("cleared: type", cell:GetAttribute("alt-ctrl-type2"), nil)
H.check("cleared: button", cell:GetAttribute("alt-ctrl-clickbutton2"), nil)
H.check("the plain right casts", click("RightButton"), "assist")
H.check("nothing blocked", #M.blocked, 0)
