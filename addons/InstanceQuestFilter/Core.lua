local _, addon = ...

local visit
local ready
local scheduled
local updating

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
        and focused > 0
        and C_QuestLog.IsOnQuest(focused)
        and C_SuperTrack.GetSuperTrackedQuestID() ~= focused
    then
        pcall(C_SuperTrack.SetSuperTrackedQuestID, focused)
    end
    visit.filtered = false
    return actual
end

local function update()
    local _, instanceType, _, _, _, _, _, instanceID = GetInstanceInfo()
    if not instanceType or (instanceType == "party" and (not instanceID or instanceID == 0)) then
        return
    end
    local dungeon = instanceType == "party" and addon.dungeons[instanceID]
    if not visit and not dungeon then
        return
    end

    local current = readWatches()
    if not current then
        return
    end
    if visit and (not dungeon or instanceID ~= visit.instanceID) then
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
        visit = {
            instanceID = instanceID,
            watches = current,
            focused = C_SuperTrack.GetSuperTrackedQuestID(),
        }
        InstanceQuestFilterVisit = visit
    end

    local desired = {}
    local limit = Constants.QuestWatchConsts.MAX_QUEST_WATCHES
    for _, questID in ipairs(dungeon) do
        if C_QuestLog.IsOnQuest(questID) then
            desired[#desired + 1] = questID
            if #desired == limit then
                break
            end
        end
    end

    if #desired == 0 then
        if visit.filtered then
            restoreWatches(current)
        end
        return
    end

    visit.filtered = true
    local applied, actual = replaceWatches(current, desired)
    if not applied and actual then
        restoreWatches(actual)
    end
end

local frame = CreateFrame("Frame")
local function scheduleUpdate()
    if updating or scheduled then
        return
    end
    scheduled = true
    C_Timer.After(0, function()
        scheduled = false
        if not InCombatLockdown() then
            updating = true
            update()
            updating = false
        end
    end)
end

frame:RegisterEvent("PLAYER_ENTERING_WORLD")
frame:RegisterEvent("ZONE_CHANGED_NEW_AREA")
frame:RegisterEvent("QUEST_LOG_UPDATE")
frame:RegisterEvent("QUEST_WATCH_LIST_CHANGED")
frame:RegisterEvent("PLAYER_REGEN_ENABLED")
frame:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_ENTERING_WORLD" and not ready then
        visit = InstanceQuestFilterVisit
        ready = true
    end
    if ready then
        scheduleUpdate()
    end
end)
