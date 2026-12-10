-- The raid frames' setup wizard (Raid/Wizard.lua): opens once by itself
-- for a character with an untouched raid profile when the raid window
-- opens after the login loading screen; any time from the Profiles page's
-- button and the General tab's first row. Steps: role template, layout,
-- healing, click-casting (a class with presets), look, raid sizes,
-- summary; Apply sets all of it as one change.
local M = H.M
local ns = H.LoadAddon()
M.units.player = { name = "Me", class = "PRIEST", health = 1, healthMax = 1 }
M.known[2061], M.known[139], M.known[527] = true, true, true
_G.ForeverUnitFramesDB = { raid = { ["Other-Testrealm"] = { r10 = { cellWidth = 120 } } } }
M.FireEvent("PLAYER_LOGIN")
M.RunTimers()
local RO, RC, L, T, W = ns.RaidOptions, ns.RaidConfig, ns.L, ns.RaidTemplates, ns.RaidWizard
local key = ns.RaidProfiles.CharKey()

local function click(button) button:GetScript("OnClick")(button) end
local list
local function pick(row, text)
    click(row.button)
    for _, r in ipairs(list.rows) do
        if r:IsShown() and r.text:GetText() == text then return click(r) end
    end
    error("no item " .. text)
end

-- Before the loading screen is gone: not by itself.
RO.Open(20)
list = ns.Widgets.list
H.check("not before the loading screen", W.IsOpen(), false)
H.check("nothing remembered", ForeverUnitFramesDB.raidWizardSeen and ForeverUnitFramesDB.raidWizardSeen[key], nil)
RO.Close()
M.FireEvent("LOADING_SCREEN_DISABLED")

-- Untouched: opens with the raid window, once.
H.checkTrue("untouched", W.Untouched())
RO.Open(20)
H.check("opened by itself", W.IsOpen(), true)
H.check("remembered", ForeverUnitFramesDB.raidWizardSeen[key], true)
H.check("named", W.frame:GetName(), "ForeverUnitFramesRaidWizard")
H.checkTrue("ESC closes it", (function()
    for _, n in ipairs(UISpecialFrames) do if n == "ForeverUnitFramesRaidWizard" then return true end end
end)())
W.Close()
RO.Close()
RO.Open(20, "profiles")
H.check("only once", W.IsOpen(), false)

-- The General tab's first row opens it too.
RO.Open(20, "general")
H.checkTrue("General tab: the wizard row", W.generalButton and W.generalButton:IsShown())
click(W.generalButton)
H.check("the General tab's button opens it", W.IsOpen(), true)
W.Close()
RO.Close()
RO.Open(20, "profiles")

-- Step 1: the suggested role (an untouched profile: suggestions).
click(ns.RaidTemplatesPage.wizardButton)
H.check("the Profiles page's button opens it", W.IsOpen(), true)
H.check("first step", W.step, 1)
H.check("a priest: eight steps", #W.Steps(), 8)
H.check("heading", W.frame.heading:GetText(), L.RAID_WIZARD_STEP:format(1, 8, L.RAID_WIZARD_STEP_role))
H.check("suggested role", W.rolePicker.button.text:GetText(), "Role: Healer")
-- Not a healer: nothing ticked; a healer again: ticked again.
pick(W.rolePicker, "Role: DPS")
H.check("dps: no corner ticked", next(W.Choice().corners), nil)
pick(W.rolePicker, "Role: Healer")
H.check("healer: corner ticked", W.Choice().corners.indicatorTopLeft, true)
H.check("the text names the role alone", W.texts.role:GetText(), L.RAID_WIZARD_TEXT_role:format("Healer"))
H.check("no back on the first step", W.backButton:IsEnabled(), false)
H.check("no apply before the summary", W.applyButton:IsShown(), false)
-- Step 2: layout, kept by default, the keep item naming what is set now.
click(W.nextButton)
H.check("layout step", W.Current(), "layout")
H.check("grouping kept", W.pickRows.layout.groupBy.button.text:GetText(), L.RAID_WIZARD_KEEP_NOW:format("Group"))
H.check("size kept", W.pickRows.layout.cellSize.button.text:GetText(), L.RAID_WIZARD_KEEP_NOW:format("88 × 40"))
pick(W.pickRows.layout.groupBy, "Role")
-- Step 3: the corners, for the HoTs the book knows: Renew, ticked (a
-- healer on an untouched profile).
click(W.nextButton)
H.check("indicators step", W.Current(), "indicators")
H.check("one HoT known", W.cornerRows[1]:IsShown() and not W.cornerRows[2]:IsShown(), true)
H.check("its corner", W.cornerRows[1].label:GetText(), "Top left corner")
H.check("its spell", W.cornerRows[1].spell:GetText(), "Renew")
H.check("ticked", W.cornerRows[1].box:GetChecked(), true)
-- Step 4: healing; every pick starts at keep (the role template decides).
click(W.nextButton)
H.check("healing step", W.Current(), "healing")
H.check("debuffs kept", W.pickRows.healing.debuffs.button.text:GetText(),
    L.RAID_WIZARD_KEEP_NOW:format(L.RAID_WIZARD_VALUE_OFF))
pick(W.pickRows.healing.debuffs, "Boss and crowd control first")
H.check("HoTs kept (on)", W.pickRows.healing.hotPrediction.button.text:GetText(),
    L.RAID_WIZARD_KEEP_NOW:format(L.RAID_WIZARD_VALUE_ON))
pick(W.pickRows.healing.lowManaWarn, L.RAID_WIZARD_VALUE_OFF)
-- Step 4: click-casting, the preset's empty slots, ticked (untouched).
click(W.nextButton)
H.check("clicks step", W.Current(), "clicks")
H.check("three slots to fill", W.clickRows[3]:IsShown() and not W.clickRows[4]:IsShown(), true)
H.check("a slot", W.clickRows[1].label:GetText(), "Left button, Shift-click")
H.check("its spell", W.clickRows[1].spell:GetText(), "Cast a spell: Flash Heal")
for i = 1, 3 do H.check("ticked at first " .. i, W.clickRows[i].box:GetChecked(), true) end
H.check("card suggested", W.cardBox.box:GetChecked(), true)
click(W.clickRows[2].box)
H.check("unticked", W.clickRows[2].box:GetChecked(), false)
-- Back and forth keeps the choices.
click(W.backButton)
click(W.nextButton)
H.check("still unticked", W.clickRows[2].box:GetChecked(), false)
H.check("still ticked", W.clickRows[3].box:GetChecked(), true)
-- Step 5: the look.
click(W.nextButton)
H.check("look: kept by default", W.lookPicker.button.text:GetText(), L.RAID_WIZARD_KEEP)
pick(W.lookPicker, "Look: Flat")
-- Step 6: all sizes on an untouched profile; this size picked here.
click(W.nextButton)
H.check("sizes: all", W.sizePicker.button.text:GetText(), L.RAID_TEMPLATE_ALL)
pick(W.sizePicker, L.RAID_TEMPLATE_THIS_SIZE:format("20 players"))
-- Step 7: the summary; nothing set yet.
click(W.nextButton)
H.check("summary", W.summary:GetText(), table.concat({
    L.RAID_WIZARD_SUMMARY_TEMPLATE:format("Role: Healer", "20 players"),
    L.RAID_WIZARD_SUMMARY_TEMPLATE:format("Look: Flat", "20 players"),
    L.RAID_WIZARD_SUMMARY_SETTINGS:format("20 players"),
    "    " .. L.RAID_WIZARD_SUMMARY_CLICK:format(L.RAID_WIZARD_PICK_groupBy, "Role"),
    "    " .. L.RAID_WIZARD_SUMMARY_CLICK:format(L.RAID_WIZARD_PICK_debuffs, "Boss and crowd control first"),
    "    " .. L.RAID_WIZARD_SUMMARY_CLICK:format(L.RAID_WIZARD_PICK_lowManaWarn, L.RAID_WIZARD_VALUE_OFF),
    L.RAID_WIZARD_SUMMARY_CORNERS:format("20 players"),
    "    " .. L.RAID_WIZARD_SUMMARY_CLICK:format("Top left corner", "Renew"),
    L.RAID_WIZARD_SUMMARY_CLICKS:format(2),
    "    " .. L.RAID_WIZARD_SUMMARY_CLICK:format("Left button, Shift-click", "Cast a spell: Flash Heal"),
    "    " .. L.RAID_WIZARD_SUMMARY_CLICK:format("Right button, Alt-click", "Cast a spell: Dispel Magic"),
    L.RAID_WIZARD_SUMMARY_CARD }, "\n"))
H.check("nothing set before Apply", RC.Get("r20", "cellCornerRadius"), 3)
H.check("no binding before Apply", RC.Get("general", "click1Shift"), "")
-- In combat Apply is off.
M.combat = true
M.FireEvent("PLAYER_REGEN_DISABLED")
H.check("apply off in combat", W.applyButton:IsEnabled(), false)
H.check("and does nothing", W.Apply(), false)
M.combat = false
M.FireEvent("PLAYER_REGEN_ENABLED")
H.check("apply again", W.applyButton:IsEnabled(), true)
click(W.applyButton)
H.check("closed", W.IsOpen(), false)
H.check("role applied", RC.Get("r20", "secondLine"), "DEFICIT")
H.check("role: wider", RC.Get("r20", "cellWidth"), 104)
H.check("look applied", RC.Get("r20", "cellCornerRadius"), 0)
H.check("grouping applied", RC.Get("r20", "groupBy"), "ROLE")
H.check("debuff row on", RC.Get("r20", "debuffRow"), true)
H.check("low mana off", RC.Get("r20", "lowManaWarn"), false)
H.check("other sizes untouched", RC.Get("r10", "cellCornerRadius"), 4)
H.check("other sizes: grouping", RC.Get("r10", "groupBy"), "GROUP")
H.check("ticked binding", RC.Get("general", "click1Shift"), "spell:Flash Heal")
H.check("unticked binding left", RC.Get("general", "click2Shift"), "")
H.check("ticked dispel", RC.Get("general", "click2Alt"), "spell:Dispel Magic")
H.check("left click still targets", RC.Get("general", "click1"), "target")
H.check("card on", RC.Get("general", "clickCard"), true)
H.checkTrue("Renew on its corner", RC.Get("r20", "indicatorTopLeftSpells") ~= "")
-- One change: the Templates section's Undo takes all of it back.
local P = ns.RaidTemplatesPage
H.check("undo offered in the Templates section", P.undoButton:IsEnabled(), true)
click(P.undoButton)
H.check("undone by the button", T.CanUndo(), false)
H.check("role undone", RC.Get("r20", "cellWidth"), 88)
H.check("look undone", RC.Get("r20", "cellCornerRadius"), 3)
H.check("grouping undone", RC.Get("r20", "groupBy"), "GROUP")
H.check("binding undone", RC.Get("general", "click1Shift"), "")
H.check("card undone", RC.Get("general", "clickCard"), false)

-- Changed now: everything starts at keep, nothing ticked; a taken slot
-- shows what it keeps.
RC.Set("general", "click1Shift", "spell:Renew")
RC.Set("r20", "indicatorTopLeftSpells", "17")
click(ns.RaidTemplatesPage.wizardButton)
H.check("touched: role kept", W.rolePicker.button.text:GetText(), L.RAID_WIZARD_KEEP)
click(W.nextButton)
click(W.nextButton)
H.check("corner in use: kept", W.cornerRows[1].spell:GetText(), L.RAID_WIZARD_TAKEN:format("Power Word: Shield"))
H.check("corner in use: no box", W.cornerRows[1].box:IsEnabled(), false)
click(W.nextButton)
H.check("touched: debuffs kept", W.pickRows.healing.debuffs.button.text:GetText(),
    L.RAID_WIZARD_KEEP_NOW:format(L.RAID_WIZARD_VALUE_OFF))
click(W.nextButton)
H.check("touched: unticked", W.clickRows[1].box:GetChecked(), false)
H.check("Renew bound already: not again", W.clickRows[2].spell:GetText(), L.RAID_WIZARD_TAKEN:format("Cast a spell: Renew"))
H.check("taken slot: no box", W.clickRows[2].box:IsEnabled(), false)
H.check("one to fill, one taken", W.clickRows[3]:IsShown(), false)
H.check("touched: card off", W.cardBox.box:GetChecked(), false)
click(W.nextButton)
click(W.nextButton)
H.check("touched: this size", W.sizePicker.button.text:GetText(), L.RAID_TEMPLATE_THIS_SIZE:format("20 players"))
click(W.nextButton)
H.check("nothing to change", W.summary:GetText(), L.RAID_WIZARD_SUMMARY_NOTHING)
-- Applied anyway: no word of an Undo (there is nothing to take back).
local said = #M.chat
click(W.applyButton)
H.check("nothing chosen: closed", W.IsOpen(), false)
H.check("nothing chosen: one line", #M.chat, said + 1)
H.check("nothing chosen: no undo promised", M.chat[#M.chat]:find(L.RAID_WIZARD_DONE, 1, true), nil)
H.checkTrue("nothing chosen: says so", M.chat[#M.chat]:find(L.RAID_WIZARD_SUMMARY_NOTHING, 1, true))
H.check("the own binding stays", RC.Get("general", "click1Shift"), "spell:Renew")
W.Close()
RO.Close()

-- A class without presets: no click step.
M.units.player.class = "WARRIOR"
H.check("warrior: six steps (no corners, no clicks)", #W.Steps(), 6)
M.units.player.class = "PRIEST"

-- A character who changed anything: never by itself.
local ns2 = H.LoadAddon()
M.units.player = { name = "Me", class = "PRIEST", health = 1, healthMax = 1 }
_G.ForeverUnitFramesDB = { raid = { [key] = { r10 = { cellWidth = 120 } } } }
M.FireEvent("PLAYER_LOGIN")
M.FireEvent("LOADING_SCREEN_DISABLED")
M.RunTimers()
ns2.RaidOptions.Open(10)
H.check("changed profile: not by itself", ns2.RaidWizard.IsOpen(), false)
H.check("not remembered either", ForeverUnitFramesDB.raidWizardSeen, nil)
ns2.RaidOptions.Close()

-- The Profiles page's wizard button is locked in combat.
local ns3 = H.LoadAddon()
M.units.player = { name = "Me", class = "PRIEST", health = 1, healthMax = 1 }
_G.ForeverUnitFramesDB = {}
M.FireEvent("PLAYER_LOGIN")
M.FireEvent("LOADING_SCREEN_DISABLED")
M.RunTimers()
local W3, RO3 = ns3.RaidWizard, ns3.RaidOptions
ForeverUnitFramesDB.raidWizardSeen = { [key] = true }
RO3.Open(10, "profiles")
M.combat = true
M.FireEvent("PLAYER_REGEN_DISABLED")
H.check("wizard button locked in combat", ns3.RaidTemplatesPage.wizardButton:IsEnabled(), false)
M.combat = false
M.FireEvent("PLAYER_REGEN_ENABLED")
H.check("wizard button again", ns3.RaidTemplatesPage.wizardButton:IsEnabled(), true)
RO3.Close()
ForeverUnitFramesDB.raidWizardSeen = nil

-- With UIParent hidden (the interface hidden) it does not open, and is
-- not remembered as seen: it opens the next time.
UIParent:Hide()
RO3.Open(10)
H.check("UIParent hidden: not opened", W3.IsOpen(), false)
H.check("UIParent hidden: not remembered", ForeverUnitFramesDB.raidWizardSeen and ForeverUnitFramesDB.raidWizardSeen[key], nil)
RO3.Close()
UIParent:Show()

-- In combat after a /reload (no PLAYER_REGEN_DISABLED seen): not by
-- itself, and Apply is off when opened by hand.
local ns4 = H.LoadAddon()
M.units.player = { name = "Me", class = "PRIEST", health = 1, healthMax = 1 }
_G.ForeverUnitFramesDB = {}
M.FireEvent("PLAYER_LOGIN")
M.FireEvent("LOADING_SCREEN_DISABLED")
M.RunTimers()
local W4 = ns4.RaidWizard
M.combat = true
ns4.RaidOptions.Open(10)
H.check("combat after a reload: not by itself", W4.IsOpen(), false)
H.check("combat after a reload: not remembered", ForeverUnitFramesDB.raidWizardSeen and ForeverUnitFramesDB.raidWizardSeen[key], nil)
W4.Open()
for _ = 2, #W4.STEPS do click(W4.nextButton) end
H.check("combat after a reload: apply off", W4.applyButton:IsEnabled(), false)
W4.Close()
ns4.RaidOptions.Close()
M.combat = false

-- A template the version refuses: Apply says so, sets nothing, stays open.
local ns5 = H.LoadAddon()
M.units.player = { name = "Me", class = "PRIEST", health = 1, healthMax = 1 }
_G.ForeverUnitFramesDB = {}
M.FireEvent("PLAYER_LOGIN")
M.FireEvent("LOADING_SCREEN_DISABLED")
M.RunTimers()
local W5, T5 = ns5.RaidWizard, ns5.RaidTemplates
T5.Get("healer").values.noSuchKey = 1
W5.Open()
for _ = 2, #W5.STEPS do click(W5.nextButton) end
click(W5.applyButton)
H.check("refused: says so", W5.message:GetText(), L.RAID_TEMPLATE_REFUSED)
H.check("refused: still open", W5.IsOpen(), true)
H.check("refused: nothing set", ns5.RaidConfig.Get("r10", "cellWidth"), 96)
H.check("refused: no undo", T5.CanUndo(), false)
T5.Get("healer").values.noSuchKey = nil
W5.Close()
H.check("no error", #M.errors, 0)
