local _, addon = ...
local panel, refresh, queueRefresh

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(_, event)
    if event == "ADDON_LOADED" then
        if queueRefresh then
            queueRefresh()
        end
        return
    end

    if InCombatLockdown() then
        return
    end

    if not panel then
        panel, refresh, queueRefresh = addon.CreatePanel()
    end
    refresh()
end)
