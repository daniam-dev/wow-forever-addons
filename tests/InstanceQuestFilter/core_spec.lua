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

    local function fire(event, ...)
        assert.is_true(events[event])
        frame.handler(frame, event, ...)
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
        IsQuestDisabledForSession = function(questID)
            return questID == client.disabledQuest
        end,
        GetHeaderIndexForQuest = function(questID)
            return (client.headers or {})[questID]
        end,
        AddQuestWatch = function(questID)
            for _, watched in ipairs(client.watches) do
                if watched == questID then
                    return
                end
            end
            if questID ~= client.rejectAdd and #client.watches < env.Constants.QuestWatchConsts.MAX_QUEST_WATCHES then
                assert.is_true(client.accepted[questID])
                client.watches[#client.watches + 1] = questID
                fire("QUEST_WATCH_LIST_CHANGED", questID, true)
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
                    fire("QUEST_WATCH_LIST_CHANGED", questID, false)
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

    function env.QuestMapQuestOptions_TrackQuest(questID)
        for _, watched in ipairs(client.watches) do
            if watched == questID then
                env.C_QuestLog.RemoveQuestWatch(questID)
                return
            end
        end
        env.C_QuestLog.AddQuestWatch(questID)
    end

    env.QuestMapFrame = {}
    function env.QuestMapFrame:SetHeaderQuestsTracked(headerIndex, tracked)
        for questID, index in pairs(client.headers) do
            if index == headerIndex then
                if tracked then
                    env.C_QuestLog.AddQuestWatch(questID)
                else
                    env.C_QuestLog.RemoveQuestWatch(questID)
                end
            end
        end
    end

    function env.hooksecurefunc(target, method, callback)
        if type(target) == "string" then
            target, method, callback = env, target, method
        end
        local original = target[method]
        target[method] = function(...)
            original(...)
            callback(...)
        end
    end

    local addon = {}
    for _, file in ipairs({ "Dungeons.lua", "Core.lua" }) do
        local chunk = assert(loadfile("addons/InstanceQuestFilter/" .. file))
        setfenv(chunk, env)("InstanceQuestFilter", addon)
    end

    local function dispatch(...)
        for _, event in ipairs({ ... }) do
            if type(event) == "table" then
                fire(unpack(event))
            else
                fire(event)
            end
        end
        assert.is_true(#timers <= 1)
        local callback = table.remove(timers, 1)
        if callback then
            callback()
        end
        assert.equals(0, #timers)
        return env.InstanceQuestFilterVisit
    end

    return dispatch, env
end

describe("Instance Quest Filter", function()
    it("covers each live dungeon map with unique, ordered quest IDs", function()
        local addon = {}
        assert(loadfile("addons/InstanceQuestFilter/Dungeons.lua"))("InstanceQuestFilter", addon)

        local mapIDs = {}
        for mapID, quests in pairs(addon.dungeons) do
            mapIDs[#mapIDs + 1] = mapID
            assert.is_true(#quests > 0)
            local previous = 0
            for _, questID in ipairs(quests) do
                assert.is_true(questID > previous)
                previous = questID
            end
        end
        table.sort(mapIDs)
        assert.same({
            33,
            34,
            36,
            43,
            47,
            48,
            70,
            90,
            109,
            129,
            189,
            209,
            229,
            230,
            289,
            329,
            349,
            389,
            429,
            2959,
            2970,
            2974,
            2994,
            2998,
            2999,
            3001,
            3039,
            3065,
        }, mapIDs)
    end)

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

    it("empties the quest tracker until leaving when none belong to the dungeon", function()
        local client = { accepted = { [5723] = true }, watches = { 5723 }, instanceType = "party", mapID = 36 }
        local dispatch = start(client)
        dispatch("PLAYER_ENTERING_WORLD")
        assert.same({}, client.watches)
        client.instanceType = "none"
        dispatch("ZONE_CHANGED_NEW_AREA")
        assert.same({ 5723 }, client.watches)
    end)

    it("updates from QUEST_ACCEPTED without a native watch and clears a turned-in quest", function()
        local client = { accepted = { [11] = true }, watches = { 11 }, instanceType = "party", mapID = 36 }
        local dispatch = start(client)
        dispatch("PLAYER_ENTERING_WORLD")

        client.accepted[214] = true
        dispatch({ "QUEST_ACCEPTED", 214 })
        assert.same({ 214 }, client.watches)

        client.accepted[214] = nil
        client.watches = {}
        dispatch({ "QUEST_REMOVED", 214 })
        assert.same({}, client.watches)

        client.instanceType = "none"
        dispatch("PLAYER_ENTERING_WORLD")
        assert.same({ 11 }, client.watches)
    end)

    it("tracks Lordaeron quests started from items and leaves outdoor follow-ups off the tracker", function()
        local client = {
            accepted = { [92415] = true, [95189] = true, [97288] = true, [97289] = true },
            watches = { 97289 },
            instanceType = "party",
            mapID = 2999,
        }
        start(client)("PLAYER_ENTERING_WORLD")
        assert.same({ 92415, 95189, 97288 }, client.watches)
    end)

    it("tracks both Alcaz faction variants and leaves the outdoor follow-up off the tracker", function()
        for _, questID in ipairs({ 95262, 95454 }) do
            local client = {
                accepted = { [questID] = true, [96377] = true },
                watches = { 96377 },
                instanceType = "party",
                mapID = 2994,
            }
            local dispatch = start(client)
            dispatch("PLAYER_ENTERING_WORLD")
            assert.same({ questID }, client.watches)

            client.instanceType = "none"
            dispatch("ZONE_CHANGED_NEW_AREA")
            assert.same({ 96377 }, client.watches)
        end
    end)

    it("tracks the Horde paladin quest in both objective maps and its gem quest in Blackfathom Deeps", function()
        local client = {
            accepted = { [168] = true, [95036] = true, [95042] = true },
            watches = { 168 },
            instanceType = "party",
            mapID = 36,
        }
        local dispatch = start(client)
        dispatch("PLAYER_ENTERING_WORLD")
        assert.same({ 95036 }, client.watches)

        client.mapID = 33
        dispatch("ZONE_CHANGED_NEW_AREA")
        assert.same({ 95036 }, client.watches)

        client.mapID = 48
        dispatch("ZONE_CHANGED_NEW_AREA")
        assert.same({ 95042 }, client.watches)

        client.instanceType = "none"
        dispatch("ZONE_CHANGED_NEW_AREA")
        assert.same({ 168 }, client.watches)
    end)

    it("tracks weekly quests in each of their objective maps", function()
        local client = {
            accepted = { [96075] = true, [96076] = true, [96087] = true, [96088] = true },
            watches = {},
            instanceType = "party",
            mapID = 109,
        }
        local dispatch = start(client)
        dispatch("PLAYER_ENTERING_WORLD")
        assert.same({ 96088 }, client.watches)

        for _, mapID in ipairs({ 2974, 3001 }) do
            client.mapID = mapID
            dispatch("ZONE_CHANGED_NEW_AREA")
            assert.same({ 96088 }, client.watches)
        end
        for _, mapID in ipairs({ 229, 230 }) do
            client.mapID = mapID
            dispatch("ZONE_CHANGED_NEW_AREA")
            assert.same({ 96075 }, client.watches)
        end
        for _, mapID in ipairs({ 289, 329 }) do
            client.mapID = mapID
            dispatch("ZONE_CHANGED_NEW_AREA")
            assert.same({ 96087 }, client.watches)
        end
        client.mapID = 429
        dispatch("ZONE_CHANGED_NEW_AREA")
        assert.same({ 96076 }, client.watches)

        client.mapID = 2999
        dispatch("ZONE_CHANGED_NEW_AREA")
        assert.same({}, client.watches)
    end)

    it("tracks uncatalogued quests accepted inside after the log catches up, scoped to the visit", function()
        local client = { accepted = { [11] = true, [54321] = true }, watches = { 11 } }
        local dispatch = start(client)
        dispatch("PLAYER_ENTERING_WORLD", { "QUEST_ACCEPTED", 54321 })
        client.instanceType, client.mapID = "party", 2999
        dispatch("ZONE_CHANGED_NEW_AREA", { "QUEST_ACCEPTED", 98765 })
        client.accepted[98765], client.accepted[5723] = true, true
        local saved = dispatch({ "QUEST_ACCEPTED", 5723 }, "QUEST_LOG_UPDATE")
        assert.same({ 98765 }, client.watches)

        dispatch = start(client, saved)
        dispatch("PLAYER_ENTERING_WORLD")
        assert.same({ 98765 }, client.watches)

        client.instanceType = "none"
        dispatch("PLAYER_ENTERING_WORLD")
        assert.same({ 11 }, client.watches)
        client.instanceType = "party"
        dispatch("PLAYER_ENTERING_WORLD")
        assert.same({}, client.watches)
    end)

    it("honors manual watch and unwatch without keeping Blizzard's automatic outdoor watches", function()
        local client = {
            accepted = { [11] = true, [22] = true, [33] = true, [214] = true },
            watches = { 11 },
            instanceType = "party",
            mapID = 36,
        }
        local dispatch, env = start(client)
        dispatch("PLAYER_ENTERING_WORLD")

        env.C_QuestLog.AddQuestWatch(22)
        env.QuestMapQuestOptions_TrackQuest(33)
        local saved = dispatch("QUEST_LOG_UPDATE")
        assert.same({ 214, 33 }, client.watches)

        dispatch, env = start(client, saved)
        dispatch("PLAYER_ENTERING_WORLD")
        assert.same({ 214, 33 }, client.watches)

        env.QuestMapQuestOptions_TrackQuest(33)
        env.C_QuestLog.RemoveQuestWatch(214)
        dispatch("QUEST_LOG_UPDATE")
        assert.same({}, client.watches)
        env.QuestMapQuestOptions_TrackQuest(214)
        dispatch()
        assert.same({ 214 }, client.watches)

        client.instanceType = "none"
        dispatch("PLAYER_ENTERING_WORLD")
        assert.same({ 11 }, client.watches)
    end)

    it("honors the native track-all action for an explicitly selected quest-log category", function()
        local client = {
            accepted = { [22] = true, [33] = true, [214] = true },
            watches = {},
            headers = { [22] = 1, [33] = 2 },
            instanceType = "party",
            mapID = 36,
        }
        local dispatch, env = start(client)
        dispatch("PLAYER_ENTERING_WORLD")

        env.C_QuestLog.AddQuestWatch(33)
        env.QuestMapFrame:SetHeaderQuestsTracked(1, true)
        dispatch()
        assert.same({ 214, 22 }, client.watches)

        env.QuestMapFrame:SetHeaderQuestsTracked(1, false)
        dispatch()
        assert.same({ 214 }, client.watches)
    end)

    it("prioritizes manual choices and newly accepted quests when automatic tracking fills the watch list", function()
        local client = {
            accepted = { [11] = true, [22] = true, [166] = true, [214] = true, [33] = true },
            watches = { 11, 22 },
            instanceType = "party",
            mapID = 36,
            limit = 2,
        }
        local dispatch, env = start(client)
        dispatch("PLAYER_ENTERING_WORLD")
        assert.same({ 166, 214 }, client.watches)

        client.accepted[92753] = true
        dispatch({ "QUEST_ACCEPTED", 92753 })
        assert.same({ 166, 92753 }, client.watches)

        env.QuestMapQuestOptions_TrackQuest(33)
        dispatch()
        assert.same({ 92753, 33 }, client.watches)

        client.accepted[54321], client.accepted[5723] = true, true
        dispatch({ "QUEST_ACCEPTED", 54321 }, { "QUEST_ACCEPTED", 5723 })
        assert.same({ 33, 54321 }, client.watches)

        client.instanceType = "none"
        dispatch("ZONE_CHANGED_NEW_AREA")
        assert.same({ 11, 22 }, client.watches)
    end)

    it("restores the lack of quest focus if the player focused a quest after entering", function()
        local client = {
            accepted = { [11] = true, [214] = true },
            watches = { 11, 214 },
            instanceType = "party",
            mapID = 36,
            focused = 0,
        }
        local dispatch = start(client)
        dispatch("PLAYER_ENTERING_WORLD")
        client.focused = 214

        client.instanceType = "none"
        dispatch("ZONE_CHANGED_NEW_AREA")
        assert.equals(0, client.focused)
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

    it("remembers a quest accepted in combat and applies the watch as soon as combat ends", function()
        local client = { accepted = {}, watches = {}, instanceType = "party", mapID = 2999 }
        local dispatch = start(client)
        dispatch("PLAYER_ENTERING_WORLD")

        client.combat, client.accepted[98765] = true, true
        dispatch({ "QUEST_ACCEPTED", 98765 })
        assert.same({}, client.watches)

        client.combat = false
        dispatch("PLAYER_REGEN_ENABLED")
        assert.same({ 98765 }, client.watches)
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

    it("keeps successful dungeon watches and retries rejected changes on a later update", function()
        local client = {
            accepted = { [11] = true, [166] = true, [214] = true },
            watches = { 11 },
            instanceType = "party",
            mapID = 36,
            rejectAdd = 214,
        }
        local dispatch = start(client)
        dispatch("PLAYER_ENTERING_WORLD")
        assert.same({ 166 }, client.watches)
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
