local function newButton(parent, options)
    options = options or {}
    local button = { parent = parent, moves = 0, anchors = 0 }
    function button.IsForbidden()
        return options.forbidden
    end
    function button.IsObjectType(_, objectType)
        return objectType == "Button" and not options.notButton
    end
    function button.IsProtected()
        return options.protected
    end
    function button:IsShown()
        return not self.hidden
    end
    function button:GetParent()
        return self.parent
    end
    function button:SetParent(newParent)
        self.parent = newParent
        self.moves = self.moves + 1
    end
    function button:RegisterForDrag(...)
        assert.equals(0, select("#", ...))
        self.dragDisabled = true
    end
    function button:GetNumPoints()
        return self.point and 1 or 0
    end
    function button:GetPoint(index)
        assert.equals(1, index)
        return unpack(self.point or {})
    end
    function button:ClearAllPoints()
        self.point = nil
    end
    function button:SetPoint(...)
        self.point = { ... }
        self.anchors = self.anchors + 1
    end
    function button:Show()
        self.hidden = false
    end
    function button:Hide()
        self.hidden = true
    end
    function button:SetShown(shown)
        self.hidden = not shown
    end
    return button
end

local function fixture()
    local state = { minimap = {}, globals = {}, installed = {}, buttons = {}, refreshes = 0 }
    local addon = {}
    local panel = {
        IsProtected = function()
            return state.protectedPanel
        end,
    }
    local library = {
        GetButtonList = function()
            local names = {}
            for name in pairs(state.buttons) do
                names[#names + 1] = name
            end
            return names
        end,
        GetMinimapButton = function(_, name)
            return state.buttons[name]
        end,
        RegisterCallback = function(_, event, callback)
            assert.equals("LibDBIcon_IconCreated", event)
            assert.is_nil(state.iconCreated)
            state.iconCreated = callback
        end,
    }
    local environment = setmetatable({
        _G = state.globals,
        Minimap = state.minimap,
        InCombatLockdown = function()
            return state.combat
        end,
        LibStub = function(name, silent)
            assert.equals("LibDBIcon-1.0", name)
            assert.is_true(silent)
            return not state.noLibrary and library or nil
        end,
        C_AddOns = {
            GetNumAddOns = function()
                return #state.installed
            end,
            IsAddOnLoaded = function(index)
                local info = state.installed[index]
                return not info.unloaded, not info.unloaded and not info.loading
            end,
            GetAddOnInfo = function(index)
                local info = state.installed[index]
                return info.name, nil, nil, nil, nil, info.security
            end,
        },
        CreateFrame = function(kind, _, parent)
            assert.equals("Frame", kind)
            assert.equals(panel, parent)
            return {
                Hide = function() end,
                IsProtected = function(self)
                    return self.protected
                end,
            }
        end,
        hooksecurefunc = function(button, method, hook)
            local original = button[method]
            button[method] = function(...)
                original(...)
                hook(...)
            end
        end,
    }, { __index = _G })
    setfenv(assert(loadfile("addons/MiniAddonNest/Collector.lua")), environment)("MiniAddonNest", addon)
    local function queueRefresh()
        state.refreshes = state.refreshes + 1
    end
    return state, function()
        return addon.CollectButtons(panel, queueRefresh)
    end
end

describe("MiniAddonNest collector", function()
    it("collects sorted LibDBIcon buttons and deduplicates aliases and custom matches", function()
        local state, collect = fixture()
        local a, b = newButton(state.minimap), newButton(state.minimap)
        state.buttons = { Zulu = b, Atlas = a, AtlasAlias = a }
        state.installed = { { name = "Atlas" } }
        state.globals.AtlasMinimapButton = a
        local entries = collect()
        assert.equals(2, #entries)
        assert.equals(a, entries[1].button)
        assert.equals(b, entries[2].button)
        assert.equals(entries[1].slot, a.parent)
        assert.is_true(a.dragDisabled)
        assert.equals(1, a.moves)
        assert.equals(0, state.refreshes)
    end)

    it("collects conventional custom shortcuts with no LibDBIcon installation", function()
        local state, collect = fixture()
        state.noLibrary = true
        local button = newButton(state.minimap)
        state.installed = { { name = "WorldDetailForever" } }
        state.globals.WorldDetailForeverMinimapButton = button
        assert.equals(button, collect()[1].button)
    end)

    it("leaves stock controls, disabled addons, and map pins in place", function()
        local state, collect = fixture()
        state.installed = {
            { name = "Blizzard_Minimap" },
            { name = "Stock", security = "SECURE" },
            { name = "Dormant", unloaded = true },
            { name = "Loading", loading = true },
            { name = "HandyNotes" },
            { name = "MiniAddonNest" },
        }
        for _, name in ipairs({ "Blizzard_Minimap", "Stock", "Dormant", "Loading", "MiniAddonNest" }) do
            state.globals[name .. "MinimapButton"] = newButton(state.minimap)
        end
        state.globals.HandyNotesPin1 = newButton(state.minimap)
        assert.same({}, collect())
        for _, button in pairs(state.globals) do
            assert.equals(state.minimap, button.parent)
        end
    end)

    it("keeps hidden, protected, forbidden and foreign-parent buttons untouched", function()
        local state, collect = fixture()
        local hidden = newButton(state.minimap)
        hidden:Hide()
        state.buttons = {
            Hidden = hidden,
            Protected = newButton(state.minimap, { protected = true }),
            Forbidden = newButton(state.minimap, { forbidden = true }),
            Pin = newButton(state.minimap, { notButton = true }),
            Other = newButton({}),
        }
        assert.same({}, collect())
        for _, button in pairs(state.buttons) do
            assert.equals(0, button.moves)
            assert.equals(0, button.anchors)
        end
    end)

    it("queues updates for anchors, visibility, and registrations from another addon", function()
        local state, collect = fixture()
        local button = newButton(state.minimap)
        state.buttons.Atlas = button
        local slot = collect()[1].slot
        button:SetPoint("CENTER", state.minimap, "CENTER", 15, 9)
        assert.equals(1, state.refreshes)
        assert.equals(slot, collect()[1].slot)
        assert.same({ "CENTER", slot, "CENTER", 0, 0 }, button.point)
        assert.equals(3, button.anchors)
        collect()
        assert.equals(3, button.anchors)
        button:Hide()
        assert.same({}, collect())
        button:SetShown(true)
        state.buttons.Late = newButton(state.minimap)
        state.iconCreated()
        assert.equals(4, state.refreshes)
        assert.equals(2, #collect())
    end)

    it("keeps an initially hidden icon in place until its owner shows it", function()
        local state, collect = fixture()
        local button = newButton(state.minimap)
        button:Hide()
        state.buttons.Atlas = button
        assert.same({}, collect())
        assert.equals(state.minimap, button.parent)
        button:Show()
        assert.equals(1, state.refreshes)
        assert.equals(button, collect()[1].button)
    end)

    it("defers discovery and mutations while in combat or if the panel is protected", function()
        local state, collect = fixture()
        state.buttons.Atlas = newButton(state.minimap)
        state.combat = true
        assert.is_nil(collect())
        state.combat, state.protectedPanel = false, true
        assert.is_nil(collect())
        assert.is_nil(state.iconCreated)
        assert.equals(0, state.buttons.Atlas.moves)
        state.protectedPanel = false
        assert.equals(1, #collect())
    end)

    it("restores the anchor of an already collected shortcut during combat", function()
        local state, collect = fixture()
        local button = newButton(state.minimap)
        state.buttons.Atlas = button
        local slot = collect()[1].slot

        state.combat = true
        for offset = 1, 3 do
            button:ClearAllPoints()
            button:SetPoint("CENTER", state.minimap, "CENTER", offset, 9)
            assert.same({ "CENTER", slot, "CENTER", 0, 0 }, button.point)
        end
        assert.equals(1, button.moves)
        assert.equals(0, state.refreshes)
    end)

    it("leaves combat anchor changes alone when a shortcut is unsafe to move", function()
        local state, collect = fixture()
        local options = {}
        local button = newButton(state.minimap, options)
        state.buttons.Atlas = button
        local slot = collect()[1].slot
        state.combat = true

        for _, protection in ipairs({
            { options, "protected" },
            { options, "forbidden" },
            { slot, "protected" },
            { state, "protectedPanel" },
        }) do
            local owner, key = unpack(protection)
            owner[key] = true
            button:SetPoint("CENTER", state.minimap, "CENTER", 15, 9)
            assert.equals(state.minimap, button.point[2])
            owner[key] = nil
        end
        button:SetParent(state.minimap)
        button:SetPoint("CENTER", state.minimap, "CENTER", 15, 9)
        assert.equals(state.minimap, button.point[2])
        assert.equals(state.minimap, button:GetParent())
        assert.equals(0, state.refreshes)
    end)
end)
