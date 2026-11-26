local addon = {}
assert(loadfile("addons/MiniAddonNest/UI.lua"))("MiniAddonNest", addon)

describe("MiniAddonNest saved medallion position", function()
    it("restores the same relative position at different UI scales", function()
        assert.same({ 250, 450 }, { addon.GetToggleOffset(0.25, 0.75, 1000, 600) })
        assert.same({ 500, 900 }, { addon.GetToggleOffset(0.25, 0.75, 2000, 1200) })
    end)

    it("lets absent or invalid positions fall back to the minimap", function()
        assert.is_nil(addon.GetToggleOffset(nil, nil, 1000, 600))
        assert.is_nil(addon.GetToggleOffset("0.25", 0.75, 1000, 600))
        assert.is_nil(addon.GetToggleOffset(0.25, 1.25, 1000, 600))
    end)
end)

describe("MiniAddonNest grid", function()
    it("fits twenty buttons in five columns and four rows", function()
        assert.same(
            { columns = 5, pageSize = 20, width = 206, height = 168 },
            addon.GetGridLayout(20, 206, 168, 38, 38)
        )
    end)

    it("uses four columns and five rows when width is limited", function()
        assert.same(
            { columns = 4, pageSize = 20, width = 168, height = 206 },
            addon.GetGridLayout(20, 168, 206, 38, 38)
        )
    end)

    it("reserves footer space and keeps both pages the same size", function()
        local layout = addon.GetGridLayout(20, 206, 152, 38, 38)
        assert.same({ columns = 5, pageSize = 15, width = 206, height = 152 }, layout)
        assert.same({ 1, 2, 1, 15 }, { addon.GetPageBounds(20, 1, layout.pageSize) })
        assert.same({ 2, 2, 16, 20 }, { addon.GetPageBounds(20, 2, layout.pageSize) })
    end)

    it("limits a roomy page to twenty buttons", function()
        local layout = addon.GetGridLayout(21, 800, 600, 38, 38)
        assert.same({ columns = 5, pageSize = 20, width = 206, height = 190 }, layout)
        assert.same({ 2, 2, 21, 21 }, { addon.GetPageBounds(21, 2, layout.pageSize) })
    end)

    it("keeps small groups compact and accounts for oversized buttons", function()
        assert.same({ columns = 2, pageSize = 2, width = 120, height = 62 }, addon.GetGridLayout(2, 800, 600, 52, 46))
    end)

    it("allows space for the empty message", function()
        local layout = addon.GetGridLayout(0, 800, 600, 38, 38)
        assert.same({ columns = 1, pageSize = 1, width = 192, height = 54 }, layout)
        assert.same({ 1, 1, 1, 0 }, { addon.GetPageBounds(0, 1, layout.pageSize) })
    end)

    it("clamps the page when the number of buttons drops", function()
        assert.same({ 2, 2, 13, 17 }, { addon.GetPageBounds(17, 3, 12) })
        assert.same({ 1, 1, 1, 3 }, { addon.GetPageBounds(3, 0, 3) })
    end)
end)
