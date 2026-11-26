local addonName, addon = ...
local slots = {}
local watchedButtons = {}
local watchedLibrary

local function centerButton(button, slot)
    local point, anchor, target, x, y
    if button:GetNumPoints() == 1 then
        point, anchor, target, x, y = button:GetPoint(1)
    end
    if point ~= "CENTER" or anchor ~= slot or target ~= "CENTER" or x ~= 0 or y ~= 0 then
        button:ClearAllPoints()
        button:SetPoint("CENTER", slot, "CENTER", 0, 0)
    end
end

local function collectButton(panel, button, entries, seen, queueRefresh)
    local kind = type(button)
    if (kind ~= "table" and kind ~= "userdata") or seen[button] or type(button.IsForbidden) ~= "function" then
        return
    end
    if button:IsForbidden() or not button:IsObjectType("Button") or button:IsProtected() then
        return
    end

    local slot = slots[button]
    local parent = button:GetParent()
    if parent ~= Minimap and (not slot or parent ~= slot) then
        return
    end
    if not watchedButtons[button] then
        hooksecurefunc(button, "SetPoint", function(_, _, anchor)
            local ownedSlot = slots[button]
            if not ownedSlot or anchor == ownedSlot then
                return
            end
            if not InCombatLockdown() then
                queueRefresh()
                return
            end
            -- Repair only the anchor of a button that is still in our unprotected slot.
            if
                not button:IsForbidden()
                and not button:IsProtected()
                and not ownedSlot:IsProtected()
                and not panel:IsProtected()
                and button:GetParent() == ownedSlot
            then
                centerButton(button, ownedSlot)
            end
        end)
        hooksecurefunc(button, "Show", queueRefresh)
        hooksecurefunc(button, "Hide", queueRefresh)
        hooksecurefunc(button, "SetShown", queueRefresh)
        watchedButtons[button] = true
    end
    if not button:IsShown() then
        return
    end
    if not slot then
        slot = CreateFrame("Frame", nil, panel)
        slot:Hide()
        slots[button] = slot
    end
    if parent ~= slot then
        button:SetParent(slot)
        -- Drag handlers position the button back on the minimap.
        button:RegisterForDrag()
    end

    centerButton(button, slot)
    seen[button] = true
    entries[#entries + 1] = { button = button, slot = slot }
end

function addon.CollectButtons(panel, queueRefresh)
    if InCombatLockdown() or panel:IsProtected() then
        return nil
    end
    local entries, seen = {}, {}
    local icons = LibStub and LibStub("LibDBIcon-1.0", true)
    if icons and icons.GetButtonList and icons.GetMinimapButton then
        if watchedLibrary ~= icons and icons.RegisterCallback then
            if watchedLibrary and watchedLibrary.UnregisterCallback then
                watchedLibrary.UnregisterCallback(addon, "LibDBIcon_IconCreated")
            end
            icons.RegisterCallback(addon, "LibDBIcon_IconCreated", queueRefresh)
            watchedLibrary = icons
        end
        local names = icons:GetButtonList()
        table.sort(names)
        for _, name in ipairs(names) do
            collectButton(panel, icons:GetMinimapButton(name), entries, seen, queueRefresh)
        end
    end

    -- A name tied to a loaded addon and a direct minimap parent identify shortcuts without scanning map pins.
    for index = 1, C_AddOns.GetNumAddOns() do
        local _, loaded = C_AddOns.IsAddOnLoaded(index)
        if loaded then
            local name, _, _, _, _, security = C_AddOns.GetAddOnInfo(index)
            if name and name ~= addonName and security ~= "SECURE" and not name:lower():match("^blizzard[_%s]") then
                collectButton(panel, _G[name .. "MinimapButton"], entries, seen, queueRefresh)
            end
        end
    end
    return entries
end
