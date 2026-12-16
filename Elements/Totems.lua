local _, ns = ...

-- Totem icons of the player frame: one per totem slot (MAX_TOTEMS), in a
-- row (or a column, totemsDirection) that hangs from the player's block
-- like an aura group.
--
-- Our own icons, not Blizzard's totem frame: that frame is a managed frame
-- of the concealed PlayerFrame, and every time it shows (a totem dropped
-- in combat included) Blizzard's frame manager re-parents it into the
-- PlayerFrame's container and clears its anchors. Keeping it elsewhere
-- would take an addon-written field in Blizzard's code path, which taints
-- that path.
--
-- Each slot has two parts at the same place:
-- * art: a plain aura-style icon (Elements/AuraButton.lua) with the swipe
--   and the client's countdown numbers. Plain, so it follows the totems
--   at any time, combat included.
-- * click: an invisible SecureActionButtonTemplate button whose right
--   click runs the secure "destroytotem" action for its "totem-slot"
--   (SecureTemplates.lua); DestroyTotem is protected. Secure buttons can
--   only be shown, hidden, moved or sized out of combat: out of combat a
--   click area shows while its slot holds a totem. A shaman drops totems
--   in combat, so as combat begins (before lockdown) all four slots become
--   clickable; after combat they follow the totems again.
--
-- Totem data may be secret (SecretWhenTotemSlotSecret: combat, encounter,
-- challenge mode or PvP restrictions). Secrets are only handed to widgets:
-- the icon to SetTexture; the time left, through the slot's duration
-- object (GetTotemDuration), to a curve and SetAlpha. Slots are shown
-- in a fixed order (Blizzard's priorities), so nothing moves in combat.
local Totems = { name = "Totems" }
ns.Totems = Totems

local Config, Secrets, Pixel, AuraButton = ns.Config, ns.Secrets, ns.Pixel, ns.AuraButton

Totems.SCOPE = "player"

-- Test mode samples, one per slot: totem icons Blizzard's own files have.
Totems.SAMPLES = {
    { icon = "Interface\\Icons\\Spell_Nature_StoneSkinTotem", duration = 120 },
    { icon = "Interface\\Icons\\Spell_Fire_SearingTotem", duration = 60 },
    { icon = "Interface\\Icons\\INV_Spear_04", duration = 300 },
    { icon = "Interface\\Icons\\Spell_Nature_Windfury", duration = 180 },
}

-- Out of combat or in combat (between PLAYER_REGEN_DISABLED and
-- PLAYER_REGEN_ENABLED): click areas are only changed out of it.
local fighting = false

local function playerClass()
    local _, class = UnitClass("player")
    if Secrets.IsSecret(class) then return nil end
    return class
end

-- The slots in the order Blizzard's totem frame shows them: a shaman's
-- earth, fire, water, air; everyone else's by number.
function Totems.Order(class)
    local count = MAX_TOTEMS or 4
    local priorities = (class == "SHAMAN" and SHAMAN_TOTEM_PRIORITIES) or STANDARD_TOTEM_PRIORITIES or {}
    local order = {}
    for i = 1, count do order[i] = priorities[i] or i end
    return order
end

-- A slot known to be empty (active == false) gets no tooltip; an unknown
-- (secret) one gets the client's.
local function showTooltip(self)
    if self.sample or self.totemInfo.active == false then return end
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
    if not pcall(GameTooltip.SetTotem, GameTooltip, self.totemSlot) then GameTooltip:Hide() end
end

local function hideTooltip(self)
    if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
end

-- Every mouse button but the right one goes through a click area to the
-- world below. Allowed for addons out of combat (IsProtectedFunction and
-- HasRestrictions in SimpleScriptRegionAPIDocumentation.lua, like Show);
-- a client that refuses leaves the area catching every button.
Totems.PASS_THROUGH = { "LeftButton", "MiddleButton", "Button4", "Button5" }

local function newSlot(holder, slot)
    local info = { slot = slot }
    local art = AuraButton.Create(holder, false)
    art.totemSlot, art.totemInfo = slot, info
    art:SetScript("OnEnter", showTooltip)
    art:SetScript("OnLeave", hideTooltip)
    local click = CreateFrame("Button", nil, holder, "SecureActionButtonTemplate")
    click.totemSlot, click.totemInfo = slot, info
    pcall(click.SetPassThroughButtons, click, unpack(Totems.PASS_THROUGH))
    -- Both strokes: an addon's button never gets isSecureAction, so
    -- SecureActionButton_OnClick acts on the down stroke when the player
    -- casts on key down (CVar ActionButtonUseKeyDown), else on the up
    -- stroke, and ignores the other one. Up only did nothing on key down.
    click:RegisterForClicks("RightButtonUp", "RightButtonDown")
    click:SetAttribute("*type2", "destroytotem")
    click:SetAttribute("*totem-slot*", slot)
    click:HookScript("OnEnter", showTooltip)
    click:HookScript("OnLeave", hideTooltip)
    click:Hide()
    info.art, info.click = art, click
    return info
end

-- Built with the frame, out of combat. Other frames get nothing.
function Totems.Build(frame)
    if frame.key ~= Totems.SCOPE then return end
    local class = playerClass()
    local holder = CreateFrame("Frame", nil, frame)
    -- Only a shaman's class uses totems: unknown (secret) slots are armed
    -- for it alone.
    local t = { holder = holder, slots = {}, shaman = class == "SHAMAN" }
    for i, slot in ipairs(Totems.Order(class)) do t.slots[i] = newSlot(holder, slot) end
    frame.totems = t
end

local function enabled() return Config.Get(Totems.SCOPE, "totemsEnabled") end

-- Out of combat only: the click areas follow the slots. A slot whose state
-- is unknown (secret) stays clickable for a shaman. In test mode none is:
-- a real totem's area would sit over a sample icon.
local function syncClicks(t)
    if fighting or InCombatLockdown() then return end
    local on = enabled() and not t.preview
    for _, s in ipairs(t.slots) do
        s.click:SetShown(on and (s.active == true or (s.active == nil and t.shaman)))
    end
end

-- Secure parts: size, anchors and visibility of the row and the click
-- areas. Out of combat only.
local function layout(frame)
    local t, scope = frame.totems, frame.key
    local size = Pixel.Snap(Config.Get(scope, "totemsSize"))
    local spacing = Pixel.Snap(Config.Get(scope, "totemsSpacing"))
    local holder, n = t.holder, #t.slots
    local column = Config.Get(scope, "totemsDirection") == "VERTICAL"
    local length = n * size + (n - 1) * spacing
    if column then holder:SetSize(size, length) else holder:SetSize(length, size) end
    holder:SetFrameLevel(frame:GetFrameLevel() + ns.Auras.LEVELS)
    local region = frame.unitBox or frame
    local x, y = ns.Auras.AnchorOffset(frame, "totems", region)
    holder:ClearAllPoints()
    holder:SetPoint(Config.Get(scope, "totemsPoint"), region, Config.Get(scope, "totemsFramePoint"), x, y)
    for i, s in ipairs(t.slots) do
        local offset = (i - 1) * (size + spacing)
        local dx, dy = offset, 0
        if column then dx, dy = 0, -offset end
        AuraButton.Style(s.art, scope, size, true)
        s.art:ClearAllPoints()
        s.art:SetPoint("TOPLEFT", holder, "TOPLEFT", dx, dy)
        s.click:ClearAllPoints()
        s.click:SetPoint("TOPLEFT", holder, "TOPLEFT", dx, dy)
        s.click:SetSize(size, size)
        -- Above the icon, its swipe and its count cover.
        s.click:SetFrameLevel(s.art:GetFrameLevel() + 3)
    end
    holder:SetShown(enabled())
    syncClicks(t)
end

-- The swipe: readable times, else the slot's duration object (guarded),
-- else none.
local function durationObject(art, slot)
    local object = GetTotemDuration(slot)
    if type(object) == "nil" then
        art.cooldown:Clear()
        return
    end
    art.cooldown:SetCooldownFromDurationObject(object, true)
end

local function showDuration(art, slot, start, duration)
    local s, d = Secrets.Number(start), Secrets.Number(duration)
    if s and d then
        art.cooldown:SetCooldown(s, d)
    elseif not pcall(durationObject, art, slot) then
        art.cooldown:Clear()
    end
end

-- Opacity from the time a slot has left: 0 at none, else 1. A slot can
-- report a totem with nothing left (just removed or run out: Blizzard's
-- totem frame also wants a duration above 0); with secret data only the
-- slot's duration object tells, and it is no secret itself.
local leftCurve
local function curve()
    if leftCurve then return leftCurve end
    leftCurve = C_CurveUtil.CreateCurve()
    leftCurve:SetType(Enum.LuaCurveType.Step)
    leftCurve:AddPoint(0, 0)
    leftCurve:AddPoint(0.05, 1)
    return leftCurve
end

-- An empty slot has no duration object in combat (measured in game
-- 16.12.2026, against the API docs). Indexing it raised, and the refusal
-- below showed the slot: the black boxes of every version up to 0.94.0.
local function timeLeftAlpha(slot)
    local object = GetTotemDuration(slot)
    if type(object) == "nil" then return 0 end
    return object:EvaluateRemainingDuration(curve())
end

-- With secret data a slot is seen by the time it has left alone, read
-- again every RECHECK seconds while it shows (a totem ends or goes without
-- a moment's notice). Not by "has a totem": for a shaman it is true for
-- every element with a totem learned, empty or not (Blizzard's totem frame
-- also wants a duration, its multicast bar shows a slot by it). Gating by
-- it left empty slots as black boxes (their border) until combat ended
-- (CurseForge, 0.53.1 and 0.54.1). A refused time left shows the slot.
-- plain = true: visible, no rechecks.
Totems.RECHECK = 0.1

local function fadeByTimeLeft(art)
    local ok, alpha = pcall(timeLeftAlpha, art.totemSlot)
    if not (ok and pcall(art.SetAlpha, art, alpha)) then art:SetAlpha(1) end
end

local function recheck(art, elapsed)
    art.sinceCheck = (art.sinceCheck or 0) + elapsed
    if art.sinceCheck < Totems.RECHECK then return end
    art.sinceCheck = 0
    fadeByTimeLeft(art)
end

local function seenBy(art, plain)
    for _, part in ipairs({ art.icon, art.border, art.cooldown }) do part:SetAlpha(1) end
    if plain then
        art:SetAlpha(1)
        art:SetScript("OnUpdate", nil)
        return
    end
    fadeByTimeLeft(art)
    art:SetScript("OnUpdate", recheck)
end

-- One slot from the client's data. Returns true (a totem), false (none)
-- or nil (unknown: the values are secret).
-- For everyone but a shaman an unknown slot shows only once it may hold
-- something (s.touched: it held a totem when last readable, or a totem
-- event named it): the time left did not hide the empty slots, four
-- black boxes stood until combat ended (Stephan's priest, 09.12.2026);
-- showing none hid a hunter's Summon Hawk (CurseForge 10.12.2026).
local function showSlot(s, shaman)
    local art, slot = s.art, s.slot
    art.sample = nil
    local ok, have, _, start, duration, icon = pcall(GetTotemInfo, slot)
    if ok and Secrets.IsSecret(have) and not shaman and not s.touched then
        AuraButton.Clear(art)
        return nil
    end
    if ok and Secrets.IsSecret(have) then
        art.icon:SetTexture(icon)
        showDuration(art, slot, start, duration)
        art:Show()
        seenBy(art)
        return nil
    end
    -- Blizzard's totem frame shows no totem without a duration.
    local d = Secrets.Number(duration)
    if not ok or have ~= true or (d ~= nil and d <= 0) then
        AuraButton.Clear(art)
        s.touched = nil
        return false
    end
    s.touched = true
    art.icon:SetTexture(icon)
    showDuration(art, slot, start, duration)
    seenBy(art, true)
    art:Show()
    return true
end

-- When the samples of this test mode session started.
local sampleStart

local function showSample(s, i)
    AuraButton.ShowSample(s.art, Totems.SAMPLES[(i - 1) % #Totems.SAMPLES + 1], sampleStart)
    seenBy(s.art, true)
    s.art.sample = true
end

-- Any time, combat included: the icons follow the totems (or the samples).
function Totems.Refresh(frame)
    local t = frame.totems
    if not t then return end
    for i, s in ipairs(t.slots) do
        if t.preview then
            showSample(s, i)
        else
            s.active = showSlot(s, t.shaman)
        end
    end
    syncClicks(t)
end

function Totems.Style(frame)
    if not frame.totems then return end
    ns.AfterCombat("totemsLayout", function() layout(frame) end)
    Totems.Refresh(frame)
end

function Totems.Update(frame)
    Totems.Refresh(frame)
end

-- Test mode: sample totems for every class (so anyone can set the row
-- up; turning totems off hides them), released when it ends.
function Totems.Preview(frame, on)
    local t = frame.totems
    if not t then return end
    if on then sampleStart = sampleStart or GetTime() else sampleStart = nil end
    t.preview = on or nil
    Totems.Refresh(frame)
end

local function playerTotems()
    local frame = ns.Frames.player
    return frame, frame and frame.totems
end

ns.On("PLAYER_TOTEM_UPDATE", function(_, slot)
    local frame, t = playerTotems()
    if not frame then return end
    slot = Secrets.Number(slot)
    for _, s in ipairs(t and t.slots or {}) do
        if s.slot == slot then s.touched = true end
    end
    Totems.Refresh(frame)
end)

-- Usually fires before lockdown takes effect (Options/TestMode.lua relies
-- on the same): the last moment a shaman's empty slots can be made
-- clickable for the fight.
ns.On("PLAYER_REGEN_DISABLED", function()
    fighting = true
    local _, t = playerTotems()
    if not t or not t.shaman or not enabled() or InCombatLockdown() then return end
    for _, s in ipairs(t.slots) do s.click:Show() end
end)

-- Combat is over: the totems are read again (data that was secret may be
-- readable now, without a totem event), and once more a frame later in
-- case the client still hands out secrets at this moment.
local function afterCombat()
    local frame = playerTotems()
    if frame then Totems.Refresh(frame) end
end

ns.On("PLAYER_REGEN_ENABLED", function()
    fighting = false
    afterCombat()
    C_Timer.After(0, afterCombat)
end)

ns.RegisterElement(Totems)
