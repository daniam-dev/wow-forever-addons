local function start(client, saved)
    local frame, timers = {}, {}
    local env = setmetatable({
        InstanceQuestFilterVisit = saved,
        Constants = { QuestWatchConsts = { MAX_QUEST_WATCHES = client.limit or 25 } },
        GetInstanceInfo = function()
            return "Localized name", client.instanceType or "none", nil, nil, nil, nil, nil, client.mapID
        end,
        InCombatLockdown = function()
            return client.combat
        end,
        CreateFrame = function()
            return frame
        end,
        C_Timer = {
            After = function(_, callback)
                timers[#timers + 1] = callback
            end,
        },
    }, { __index = _G })

    local events = {}
    function frame:RegisterEvent(event)
        events[event] = true
    end

    function frame:SetScript(script, handler)
        assert.are.equal("OnEvent", script)
        self.handler = handler
    end

    local function fire(event)
        assert.is_true(events[event])
        frame.handler(frame, event)
    end

    env.C_QuestLog = {
        GetNumQuestWatches = function()
            return #client.watches
        end,
        GetQuestIDForQuestWatchIndex = function(index)
            return client.watches[index]
        end,
        IsOnQuest = function(questID)
            return client.accepted[questID] == true
        end,
        AddQuestWatch = function(questID)
            if questID ~= client.rejectAdd and #client.watches < env.Constants.QuestWatchConsts.MAX_QUEST_WATCHES then
                assert.is_true(client.accepted[questID])
                client.watches[#client.watches + 1] = questID
                fire("QUEST_WATCH_LIST_CHANGED")
            end
        end,
        RemoveQuestWatch = function(questID)
            if questID == client.rejectRemove then
                return
            end
            for index, watched in ipairs(client.watches) do
                if watched == questID then
                    table.remove(client.watches, index)
                    if client.focused == questID then
                        client.focused = 0
                    end
                    fire("QUEST_WATCH_LIST_CHANGED")
                    return
                end
            end
        end,
    }
    env.C_SuperTrack = {
        GetSuperTrackedQuestID = function()
            return client.focused
        end,
        SetSuperTrackedQuestID = function(questID)
            client.focused = questID
        end,
    }

    local addon = {}
    for _, file in ipairs({ "Dungeons.lua", "Core.lua" }) do
        local chunk = assert(loadfile("addons/InstanceQuestFilter/" .. file))
        setfenv(chunk, env)("InstanceQuestFilter", addon)
    end

    local function dispatch(...)
        for _, event in ipairs({ ... }) do
            fire(event)
        end
        assert.is_true(#timers <= 1)
        local callback = table.remove(timers, 1)
        if callback then
            callback()
        end
        assert.equals(0, #timers)
        return env.InstanceQuestFilterVisit
    end

    return dispatch
end

describe("Instance Quest Filter", function()
    it("tracks accepted quests for the current map and restores previous watches and focus", function()
        local client = {
            accepted = { [11] = true, [22] = true, [166] = true, [92753] = true, [5723] = true },
            watches = { 11, 22, 5723 },
            focused = 11,
        }
        local dispatch = start(client)
        dispatch("PLAYER_ENTERING_WORLD")
        client.instanceType, client.mapID = "party", 36
        dispatch("PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA")
        assert.same({ 166, 92753 }, client.watches)
        assert.equals(0, client.focused)

        client.instanceType, client.mapID = "none", 0
        assert.is_nil(dispatch("PLAYER_ENTERING_WORLD"))
        assert.same({ 11, 22, 5723 }, client.watches)
        assert.equals(11, client.focused)
    end)

    it("keeps existing watches when none belong to the dungeon", function()
        local client = { accepted = { [5723] = true }, watches = { 5723 }, instanceType = "party", mapID = 36 }
        local dispatch = start(client)
        dispatch("PLAYER_ENTERING_WORLD")
        assert.same({ 5723 }, client.watches)
        client.instanceType = "none"
        dispatch("ZONE_CHANGED_NEW_AREA")
        assert.same({ 5723 }, client.watches)
    end)

    it("tracks a quest accepted inside and restores the entry selection when the quest is removed", function()
        local client = { accepted = { [11] = true }, watches = { 11 }, instanceType = "party", mapID = 36 }
        local dispatch = start(client)
        dispatch("PLAYER_ENTERING_WORLD")

        client.accepted[214] = true
        client.watches[#client.watches + 1] = 214
        dispatch("QUEST_LOG_UPDATE", "QUEST_WATCH_LIST_CHANGED")
        assert.same({ 214 }, client.watches)

        client.accepted[214] = nil
        client.watches = {}
        dispatch("QUEST_LOG_UPDATE")
        assert.same({ 11 }, client.watches)
    end)

    it("keeps the original selection through reload and skips quests no longer in the log", function()
        local client = {
            accepted = { [11] = true, [22] = true, [5723] = true },
            watches = { 11, 22 },
            instanceType = "party",
            mapID = 389,
        }
        local saved = start(client)("PLAYER_ENTERING_WORLD")
        assert.same({ 5723 }, client.watches)
        local dispatch = start(client, saved)
        dispatch("PLAYER_ENTERING_WORLD")

        client.accepted[22] = nil
        client.instanceType = "none"
        assert.is_nil(dispatch("PLAYER_ENTERING_WORLD"))
        assert.same({ 11 }, client.watches)
    end)

    it("defers entering and leaving during combat", function()
        local client = {
            accepted = { [11] = true, [214] = true },
            watches = { 11 },
            instanceType = "party",
            mapID = 36,
            combat = true,
        }
        local dispatch = start(client)
        dispatch("PLAYER_ENTERING_WORLD")
        assert.same({ 11 }, client.watches)
        client.combat = false
        dispatch("PLAYER_REGEN_ENABLED")
        assert.same({ 214 }, client.watches)

        client.combat = true
        client.instanceType = "none"
        dispatch("PLAYER_ENTERING_WORLD")
        assert.same({ 214 }, client.watches)
        client.combat = false
        dispatch("PLAYER_REGEN_ENABLED")
        assert.same({ 11 }, client.watches)
    end)

    it("does not replace watches in raids or unknown dungeons", function()
        local client = {
            accepted = { [11] = true, [214] = true },
            watches = { 11 },
            instanceType = "raid",
            mapID = 36,
        }
        local dispatch = start(client)
        assert.is_nil(dispatch("PLAYER_ENTERING_WORLD"))
        client.instanceType, client.mapID = "party", 12345
        assert.is_nil(dispatch("PLAYER_ENTERING_WORLD"))
        assert.same({ 11 }, client.watches)
    end)

    it("restores before applying a different dungeon and uses the native watch limit", function()
        local client = {
            accepted = { [11] = true, [214] = true, [166] = true, [5723] = true },
            watches = { 11 },
            instanceType = "party",
            mapID = 36,
            limit = 1,
        }
        local dispatch = start(client)
        dispatch("PLAYER_ENTERING_WORLD")
        assert.same({ 166 }, client.watches)
        client.mapID = 389
        dispatch("PLAYER_ENTERING_WORLD")
        assert.same({ 5723 }, client.watches)
        client.instanceType = "none"
        dispatch("PLAYER_ENTERING_WORLD")
        assert.same({ 11 }, client.watches)
    end)

    it("rolls back a partial application and retains a failed restoration for retry", function()
        local client = {
            accepted = { [11] = true, [166] = true, [214] = true },
            watches = { 11 },
            instanceType = "party",
            mapID = 36,
            rejectAdd = 214,
        }
        local dispatch = start(client)
        dispatch("PLAYER_ENTERING_WORLD")
        assert.same({ 11 }, client.watches)
        client.rejectAdd = nil
        dispatch("QUEST_LOG_UPDATE")
        assert.same({ 166, 214 }, client.watches)

        client.instanceType = "none"
        client.rejectRemove = 166
        assert.is_table(dispatch("PLAYER_ENTERING_WORLD"))
        client.rejectRemove = nil
        assert.is_nil(dispatch("QUEST_LOG_UPDATE"))
        assert.same({ 11 }, client.watches)
    end)
end)
