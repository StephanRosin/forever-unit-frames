local _, ns = ...

-- The binding card (clickCard): hovering a frame that takes click-casting
-- adds what each click and key casts to its tooltip, below the unit's
-- lines (or alone, when the frame shows none). Only bound slots, in the
-- tab's order. Text only: it may show in combat.
local ClickCast, Raid, L = ns.ClickCast, ns.Raid, ns.L

local function get(key) return ns.RaidConfig.Get("general", key) end

-- { left, right } lines for every bound slot and key.
function ClickCast.CardLines()
    local Schema, lines = ns.RaidSchema, {}
    local buttonName = {}
    for _, b in ipairs(Raid.CLICK_BUTTONS) do buttonName[b.button] = Schema.SectionTitle("click" .. b.name) end
    for _, slot in ipairs(Raid.CLICK_SLOTS) do
        local text = Schema.BindingText(get(slot.key), slot.key)
        local kind = Raid.ParseBinding(get(slot.key))
        if text and kind and kind ~= "" then
            lines[#lines + 1] = { L.RAID_CLICK_CARD_SLOT:format(buttonName[slot.button], Schema.Label(slot.key)), text }
        end
    end
    for _, slot in ipairs(Raid.CLICK_KEYS) do
        local key, kind = get(slot.key), Raid.ParseBinding(get(slot.bind))
        if key ~= "" and kind and kind ~= "" then
            lines[#lines + 1] = { key, ns.RaidSchema.BindingText(get(slot.bind), slot.bind) }
        end
    end
    return lines
end

local function wanted(frame)
    return ns.RaidConfig.Profile() ~= nil and get("clickCard") == true and ClickCast.On() and ClickCast.Takes(frame)
end

-- Blizzard's unit tooltip builds itself again every moment while the mouse
-- stays (UnitFrame_UpdateTooltip sets frame.UpdateTooltip, GameTooltip's
-- OnUpdate calls it): the card goes on again each time, through our own
-- function in that field. OnLeave (UnitFrame_OnLeave) clears it.
local function refresh(frame)
    UnitFrame_UpdateTooltip(frame)
    if frame.UpdateTooltip then frame.UpdateTooltip = refresh end
    if wanted(frame) then ClickCast.AddCard(frame) end
end

function ClickCast.ShowCard(frame)
    if not wanted(frame) then return end
    if rawget(_G, "UnitFrame_UpdateTooltip") and frame.UpdateTooltip == UnitFrame_UpdateTooltip then
        frame.UpdateTooltip = refresh
    end
    ClickCast.AddCard(frame)
end

-- The card's lines into the tooltip (owned by frame, or made so).
function ClickCast.AddCard(frame)
    local lines = ClickCast.CardLines()
    if #lines == 0 then return end
    if not GameTooltip:IsOwned(frame) then
        GameTooltip:SetOwner(frame, "ANCHOR_BOTTOMRIGHT")
    else
        GameTooltip:AddLine(" ")
    end
    GameTooltip:AddLine(L.RAID_CLICK_CARD_TITLE, 1, 0.82, 0)
    for _, line in ipairs(lines) do GameTooltip:AddDoubleLine(line[1], line[2], 0.8, 0.8, 0.8, 1, 1, 1) end
    GameTooltip:Show()
end
