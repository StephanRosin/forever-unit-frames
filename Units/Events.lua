local _, ns = ...

-- Unit events reach a frame through its own listener, registered with
-- RegisterUnitEvent for exactly the frame's unit. With party frames the
-- number of frames grows, and one shared handler looping over every frame
-- for every UNIT_* event (nameplates included) would not scale.
local UnitEvents = {}
ns.UnitEvents = UnitEvents

-- event -> elements that listen to it. Built on first use: every element
-- file has registered by then.
local byEvent

local function index()
    if byEvent then return byEvent end
    byEvent = {}
    for _, el in ipairs(ns.Elements) do
        for _, event in ipairs(el.unitEvents or {}) do
            byEvent[event] = byEvent[event] or {}
            table.insert(byEvent[event], el)
        end
    end
    return byEvent
end

local function onEvent(listener, event, ...)
    local frame = listener.owner
    -- A hidden frame (switched off, a party header hidden in a raid, pets
    -- beside in list mode) catches up when it shows (Bind).
    if not frame:IsVisible() or not frame.unit or not UnitExists(frame.unit) then return end
    local skip = frame.skipElements
    for _, el in ipairs(byEvent[event]) do
        if not (skip and skip[el.name]) then el.Update(frame, event, ...) end
    end
end

-- Whether any of els is one frame does not skip (frame.skipElements: element
-- names that never show on it, e.g. a raid cell's castbar).
local function wanted(frame, els)
    local skip = frame.skipElements
    if not skip then return true end
    for _, el in ipairs(els) do
        if not skip[el.name] then return true end
    end
    return false
end

-- (Re)registers all element events for frame.unit. Runs again whenever the
-- frame's unit changes (party slots, test mode). The listener is a plain
-- frame, so this is allowed in combat.
function UnitEvents.Bind(frame)
    local listener = frame.eventListener
    if not listener then
        listener = CreateFrame("Frame")
        listener.owner = frame
        listener:SetScript("OnEvent", onEvent)
        frame.eventListener = listener
        frame:HookScript("OnShow", function(f) ns.Single.UpdateAll(f) end)
    end
    listener:UnregisterAllEvents()
    if not frame.unit then return end
    for event, els in pairs(index()) do
        if wanted(frame, els) then listener:RegisterUnitEvent(event, frame.unit) end
    end
end
