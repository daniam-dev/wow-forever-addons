local _, addon = ...

local visit
local pendingVisit
local ready
local scheduled
local updating

local cataloguedQuests = {}
for _, quests in pairs(addon.dungeons) do
    for _, questID in ipairs(quests) do
        cataloguedQuests[questID] = true
    end
end

local function getDungeon()
    local _, instanceType, _, _, _, _, _, instanceID = GetInstanceInfo()
    if not instanceType or (instanceType == "party" and (not instanceID or instanceID == 0)) then
        return
    end
    return instanceType, instanceID, instanceType == "party" and addon.dungeons[instanceID]
end

local function getVisitChanges()
    local _, instanceID, dungeon = getDungeon()
    if not dungeon then
        return
    end
    if visit and visit.instanceID == instanceID then
        return visit, dungeon
    end
    if not pendingVisit or pendingVisit.instanceID ~= instanceID then
        pendingVisit = { instanceID = instanceID }
    end
    return pendingVisit, dungeon
end

local function readWatches()
    local watches = {}
    for index = 1, C_QuestLog.GetNumQuestWatches() do
        local questID = C_QuestLog.GetQuestIDForQuestWatchIndex(index)
        if not questID then
            return
        end
        watches[#watches + 1] = questID
    end
    return watches
end

local function replaceWatches(current, desired)
    local wanted, watched = {}, {}
    local changed = false
    for _, questID in ipairs(desired) do
        wanted[questID] = true
    end
    for _, questID in ipairs(current) do
        if wanted[questID] then
            watched[questID] = true
        else
            changed = true
            pcall(C_QuestLog.RemoveQuestWatch, questID)
        end
    end
    for _, questID in ipairs(desired) do
        if not watched[questID] then
            changed = true
            pcall(C_QuestLog.AddQuestWatch, questID)
        end
    end
    if changed then
        current = readWatches()
        if not current or #current ~= #desired then
            return false, current
        end
        for _, questID in ipairs(current) do
            if not wanted[questID] then
                return false, current
            end
        end
    end
    return true, current
end

local function restoreWatches(current)
    local desired = {}
    for _, questID in ipairs(visit.watches) do
        if C_QuestLog.IsOnQuest(questID) then
            desired[#desired + 1] = questID
        end
    end
    local restored, actual = replaceWatches(current, desired)
    if not restored then
        return
    end

    local focused = visit.focused
    if
        focused
        and (focused == 0 or C_QuestLog.IsOnQuest(focused))
        and C_SuperTrack.GetSuperTrackedQuestID() ~= focused
    then
        pcall(C_SuperTrack.SetSuperTrackedQuestID, focused)
    end
    visit.filtered = false
    return actual
end

local function update()
    local instanceType, instanceID, dungeon = getDungeon()
    if not instanceType then
        return
    end
    if pendingVisit and (not dungeon or pendingVisit.instanceID ~= instanceID) then
        pendingVisit = nil
    end
    if not visit and not dungeon then
        return
    end

    local inCombat = InCombatLockdown()
    local leaving = visit and (not dungeon or instanceID ~= visit.instanceID)
    if leaving and inCombat then
        return
    end

    local current = readWatches()
    if not current then
        return
    end
    if leaving then
        if visit.filtered then
            current = restoreWatches(current)
            if not current then
                return
            end
        end
        visit = nil
        InstanceQuestFilterVisit = nil
    end
    if not dungeon then
        return
    end

    if not visit then
        visit = pendingVisit or { instanceID = instanceID }
        pendingVisit = nil
        visit.watches = current
        visit.focused = C_SuperTrack.GetSuperTrackedQuestID()
        InstanceQuestFilterVisit = visit
    end
    if inCombat then
        return
    end

    local desired = {}
    local limit = Constants.QuestWatchConsts.MAX_QUEST_WATCHES
    local manual = visit.manual or {}
    for questID, tracked in pairs(manual) do
        if tracked and #desired < limit and C_QuestLog.IsOnQuest(questID) then
            desired[#desired + 1] = questID
        end
    end
    local recent = visit.lastAccepted
    if recent and #desired < limit and manual[recent] == nil and C_QuestLog.IsOnQuest(recent) then
        desired[#desired + 1] = recent
    end
    for _, questID in ipairs(dungeon) do
        if #desired < limit and questID ~= recent and manual[questID] == nil and C_QuestLog.IsOnQuest(questID) then
            desired[#desired + 1] = questID
        end
    end
    for questID in pairs(visit.acceptedHere or {}) do
        if #desired < limit and questID ~= recent and manual[questID] == nil and C_QuestLog.IsOnQuest(questID) then
            desired[#desired + 1] = questID
        end
    end

    visit.filtered = true
    replaceWatches(current, desired)
end

local frame = CreateFrame("Frame")
local function scheduleUpdate()
    if updating or scheduled then
        return
    end
    scheduled = true
    C_Timer.After(0, function()
        scheduled = false
        updating = true
        update()
        updating = false
    end)
end

local function hookManualTracking()
    -- Blizzard uses AddQuestWatch for both the quest log buttons and its automatic watches.
    if type(QuestMapQuestOptions_TrackQuest) == "function" then
        hooksecurefunc("QuestMapQuestOptions_TrackQuest", function(questID)
            local changes = getVisitChanges()
            if not changes or not C_QuestLog.IsOnQuest(questID) or C_QuestLog.IsQuestDisabledForSession(questID) then
                return
            end
            local current = readWatches() or {}
            local manual = changes.manual or {}
            local automaticSlot = false
            for _, watched in ipairs(current) do
                if watched == questID then
                    manual[questID] = true
                    changes.manual = manual
                    scheduleUpdate()
                    return
                end
                automaticSlot = automaticSlot or manual[watched] ~= true
            end
            if automaticSlot and #current >= Constants.QuestWatchConsts.MAX_QUEST_WATCHES then
                manual[questID] = true
                changes.manual = manual
                scheduleUpdate()
            end
        end)
    end
    if QuestMapFrame and type(QuestMapFrame.SetHeaderQuestsTracked) == "function" then
        hooksecurefunc(QuestMapFrame, "SetHeaderQuestsTracked", function(_, headerIndex, tracked)
            local changes = tracked and getVisitChanges()
            if not changes then
                return
            end
            changes.manual = changes.manual or {}
            for _, questID in ipairs(readWatches() or {}) do
                if C_QuestLog.GetHeaderIndexForQuest(questID) == headerIndex then
                    changes.manual[questID] = true
                end
            end
            scheduleUpdate()
        end)
    end
end

frame:RegisterEvent("PLAYER_ENTERING_WORLD")
frame:RegisterEvent("ZONE_CHANGED_NEW_AREA")
frame:RegisterEvent("QUEST_ACCEPTED")
frame:RegisterEvent("QUEST_LOG_UPDATE")
frame:RegisterEvent("QUEST_REMOVED")
frame:RegisterEvent("QUEST_WATCH_LIST_CHANGED")
frame:RegisterEvent("PLAYER_REGEN_ENABLED")
frame:SetScript("OnEvent", function(_, event, questID, added)
    if event == "PLAYER_ENTERING_WORLD" and not ready then
        visit = InstanceQuestFilterVisit
        hookManualTracking()
        ready = true
    end
    if not ready or updating then
        return
    end
    if event == "QUEST_ACCEPTED" and questID then
        local changes, dungeon = getVisitChanges()
        if changes then
            if not cataloguedQuests[questID] then
                changes.acceptedHere = changes.acceptedHere or {}
                changes.acceptedHere[questID] = true
                changes.lastAccepted = questID
            else
                for _, dungeonQuest in ipairs(dungeon) do
                    if dungeonQuest == questID then
                        changes.lastAccepted = questID
                        break
                    end
                end
            end
        end
    elseif event == "QUEST_REMOVED" and questID then
        local changes = getVisitChanges()
        if changes and changes.manual then
            changes.manual[questID] = nil
        end
        if changes and changes.acceptedHere then
            changes.acceptedHere[questID] = nil
        end
        if changes and changes.lastAccepted == questID then
            changes.lastAccepted = nil
        end
    elseif event == "QUEST_WATCH_LIST_CHANGED" and questID and added == false and C_QuestLog.IsOnQuest(questID) then
        local changes = getVisitChanges()
        if changes then
            changes.manual = changes.manual or {}
            changes.manual[questID] = false
        end
    end
    scheduleUpdate()
end)
