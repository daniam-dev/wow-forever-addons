local _, addon = ...
local MAX_COLUMNS, MAX_ROWS, MAX_PAGE_SIZE = 5, 5, 20
local PADDING, FOOTER_HEIGHT, EMPTY_WIDTH, PAGED_WIDTH = 8, 22, 192, 88
local GAP, SCREEN_MARGIN, CORNER = 10, 4, 10
local TOGGLE_SIZE = 34
local TEXTURE = "Interface\\AddOns\\MiniAddonNest\\Media\\Medallion.tga"

function addon.GetPageBounds(count, page, pageSize)
    local total = math.max(1, math.ceil(count / pageSize))
    page = math.max(1, math.min(page, total))
    return page, total, (page - 1) * pageSize + 1, math.min(page * pageSize, count)
end

function addon.GetGridLayout(count, width, height, cellWidth, cellHeight)
    if count == 0 then
        return { columns = 1, pageSize = 1, width = EMPTY_WIDTH, height = PADDING * 2 + cellHeight }
    end

    local maxColumns = math.min(MAX_COLUMNS, count, math.max(1, math.floor((width - PADDING * 2) / cellWidth)))
    local function rowLimit(columns, footer)
        local available = math.floor((height - PADDING * 2 - footer) / cellHeight)
        return math.max(1, math.min(MAX_ROWS, math.floor(MAX_PAGE_SIZE / columns), available))
    end

    for columns = maxColumns, 1, -1 do
        local rows = math.ceil(count / columns)
        if rows <= rowLimit(columns, 0) then
            return {
                columns = columns,
                pageSize = count,
                width = PADDING * 2 + columns * cellWidth,
                height = PADDING * 2 + rows * cellHeight,
            }
        end
    end

    local columns, rows, pageSize = 1, 1, 0
    for candidate = maxColumns, 1, -1 do
        local candidateRows = rowLimit(candidate, FOOTER_HEIGHT)
        if candidate * candidateRows > pageSize then
            columns, rows, pageSize = candidate, candidateRows, candidate * candidateRows
        end
    end
    return {
        columns = columns,
        pageSize = pageSize,
        width = math.max(PAGED_WIDTH, PADDING * 2 + columns * cellWidth),
        height = PADDING * 2 + rows * cellHeight + FOOTER_HEIGHT,
    }
end

local function setSprite(texture, left, top, right, bottom)
    texture:SetTexCoord(left / 256, right / 256, top / 128, bottom / 128)
end

local function paintPanel(panel)
    -- Slice a rounded rectangle so its corners stay the same size at every grid width.
    local cuts = { 2, 22, 78, 98 }
    local offsets = { 0, CORNER, -CORNER, 0 }
    local horizontal = { "LEFT", "LEFT", "RIGHT", "RIGHT" }
    local vertical = { "TOP", "TOP", "BOTTOM", "BOTTOM" }
    for row = 1, 3 do
        for column = 1, 3 do
            local tile = panel:CreateTexture(nil, "BACKGROUND")
            tile:SetTexture(TEXTURE)
            setSprite(tile, cuts[column], cuts[row], cuts[column + 1], cuts[row + 1])
            tile:SetPoint("TOPLEFT", panel, vertical[row] .. horizontal[column], offsets[column], -offsets[row])
            tile:SetPoint(
                "BOTTOMRIGHT",
                panel,
                vertical[row + 1] .. horizontal[column + 1],
                offsets[column + 1],
                -offsets[row + 1]
            )
        end
    end
end

local function clamp(value, low, high)
    return math.max(low, math.min(value, high))
end

function addon.GetToggleOffset(x, y, width, height)
    if type(x) == "number" and type(y) == "number" and x >= 0 and x <= 1 and y >= 0 and y <= 1 then
        return x * width, y * height
    end
end

local function placeToggle(toggle, settings)
    local x, y = addon.GetToggleOffset(settings.x, settings.y, UIParent:GetSize())
    toggle:ClearAllPoints()
    if x then
        toggle:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x, y)
    else
        toggle:SetPoint("CENTER", Minimap, "BOTTOMLEFT", 9, 9)
    end
end

local function registerToggleDrag(toggle, unlocked)
    if unlocked then
        toggle:RegisterForDrag("LeftButton")
    else
        toggle:RegisterForDrag()
    end
end

local function placePanel(panel, toggle, pointer, count, cellWidth, cellHeight)
    local screenWidth, screenHeight = UIParent:GetSize()
    local rootLeft, rootBottom = UIParent:GetRect()
    local left, bottom, width, height = toggle:GetRect()
    local maxHeight = screenHeight - SCREEN_MARGIN * 2
    local opensLeft = true

    panel:ClearAllPoints()
    pointer:ClearAllPoints()
    if not left or not rootLeft then
        local layout = addon.GetGridLayout(count, screenWidth - SCREEN_MARGIN * 2, maxHeight, cellWidth, cellHeight)
        panel:SetPoint("RIGHT", toggle, "LEFT", -GAP, 0)
        panel:SetSize(layout.width, layout.height)
        pointer:Hide()
        return layout
    end

    local scale = toggle:GetEffectiveScale() / UIParent:GetEffectiveScale()
    local right = (left + width) * scale - rootLeft
    left = left * scale - rootLeft
    local centerY = (bottom + height / 2) * scale - rootBottom
    local leftWidth = left - GAP - SCREEN_MARGIN
    local rightWidth = screenWidth - right - GAP - SCREEN_MARGIN
    local layout = addon.GetGridLayout(count, leftWidth, maxHeight, cellWidth, cellHeight)
    if rightWidth > leftWidth and (layout.width > leftWidth or layout.pageSize < count) then
        local opposite = addon.GetGridLayout(count, rightWidth, maxHeight, cellWidth, cellHeight)
        if opposite.width <= rightWidth and (layout.width > leftWidth or opposite.pageSize > layout.pageSize) then
            layout, opensLeft = opposite, false
        end
    end
    local fitsBesideToggle = layout.width <= (opensLeft and leftWidth or rightWidth)
    if not fitsBesideToggle then
        layout = addon.GetGridLayout(count, screenWidth - SCREEN_MARGIN * 2, maxHeight, cellWidth, cellHeight)
    end
    local x = opensLeft and left - GAP - layout.width or right + GAP
    x = clamp(x, SCREEN_MARGIN, screenWidth - SCREEN_MARGIN - layout.width)
    local y = clamp(centerY - layout.height / 2, SCREEN_MARGIN, screenHeight - SCREEN_MARGIN - layout.height)
    panel:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x, y)
    panel:SetSize(layout.width, layout.height)

    local pointerY = clamp(centerY - y, CORNER + 6, layout.height - CORNER - 6)
    if opensLeft then
        setSprite(pointer, 174, 2, 190, 26)
        pointer:SetPoint("LEFT", panel, "BOTTOMRIGHT", -1, pointerY)
    else
        setSprite(pointer, 190, 2, 174, 26)
        pointer:SetPoint("RIGHT", panel, "BOTTOMLEFT", 1, pointerY)
    end
    pointer:SetShown(fitsBesideToggle)
    return layout
end

local function createPageButton(panel, point, x, glyph)
    local button = CreateFrame("Button", nil, panel)
    button:SetSize(20, 20)
    button:RegisterForClicks("LeftButtonUp")
    button:SetPoint(point, x, PADDING)
    local label = button:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    label:SetPoint("CENTER")
    label:SetText(glyph)
    return button
end

function addon.CreatePanel()
    if type(_G.MiniAddonNestDB) ~= "table" then
        _G.MiniAddonNestDB = {}
    end
    local settings = _G.MiniAddonNestDB
    settings.unlocked = settings.unlocked == true

    local toggle = CreateFrame("Button", "MiniAddonNestToggle", UIParent)
    toggle:SetSize(TOGGLE_SIZE, TOGGLE_SIZE)
    toggle:SetClampedToScreen(true)
    toggle:SetFrameStrata("MEDIUM")
    toggle:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    placeToggle(toggle, settings)
    registerToggleDrag(toggle, settings.unlocked)
    local medallion = toggle:CreateTexture(nil, "ARTWORK")
    medallion:SetAllPoints()
    medallion:SetTexture(TEXTURE)
    setSprite(medallion, 104, 2, 168, 66)
    medallion:SetVertexColor(0.86, 0.86, 0.86)

    local panel = CreateFrame("Frame", nil, UIParent)
    panel:SetSize(44, 40)
    panel:SetClampedToScreen(true)
    panel:SetFrameStrata("MEDIUM")
    panel:SetFrameLevel(2)
    panel:Hide()
    paintPanel(panel)

    local pointer = panel:CreateTexture(nil, "BORDER")
    pointer:SetTexture(TEXTURE)
    pointer:SetSize(8, 12)

    local empty = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    empty:SetPoint("CENTER")
    empty:SetText("No minimap buttons to collect")

    local previous = createPageButton(panel, "BOTTOMLEFT", PADDING, "<")
    local nextPage = createPageButton(panel, "BOTTOMRIGHT", -PADDING, ">")
    local pageLabel = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    pageLabel:SetPoint("BOTTOM", 0, PADDING + 5)

    local page, queued = 1, false
    local entries, pageSize
    local visibleSlots = {}
    local refresh
    local function queueRefresh()
        if queued or InCombatLockdown() then
            return
        end
        queued = true
        C_Timer.After(0, function()
            queued = false
            refresh()
        end)
    end

    local function showPage(requestedPage)
        if not entries or panel:IsProtected() then
            return
        end
        local total, first, last
        page, total, first, last = addon.GetPageBounds(#entries, requestedPage, pageSize)

        local onPage = {}
        for index = first, last do
            local slot = entries[index].slot
            if not slot:IsProtected() then
                slot:Show()
            end
            onPage[slot] = true
        end
        for slot in pairs(visibleSlots) do
            if not onPage[slot] and not slot:IsProtected() then
                slot:Hide()
            end
        end
        visibleSlots = onPage

        local paging = total > 1
        previous:SetShown(paging)
        previous:SetEnabled(page > 1)
        previous:SetAlpha(page > 1 and 1 or 0.35)
        nextPage:SetShown(paging)
        nextPage:SetEnabled(page < total)
        nextPage:SetAlpha(page < total and 1 or 0.35)
        pageLabel:SetShown(paging)
        pageLabel:SetFormattedText("%d / %d", page, total)
        empty:SetShown(#entries == 0)
    end

    refresh = function()
        local collected = addon.CollectButtons(panel, queueRefresh)
        if not collected then
            return
        end
        local cellWidth, cellHeight = 38, 38
        for _, entry in ipairs(collected) do
            local width, height = entry.button:GetSize()
            local scale = entry.button:GetScale()
            cellWidth = math.max(cellWidth, width * scale + 6)
            cellHeight = math.max(cellHeight, height * scale + 6)
        end

        local layout = placePanel(panel, toggle, pointer, #collected, cellWidth, cellHeight)
        local gridLeft = (layout.width - layout.columns * cellWidth) / 2
        -- Position every page out of combat so paging only changes visibility.
        for index, entry in ipairs(collected) do
            local slot = entry.slot
            local offset = (index - 1) % layout.pageSize
            slot:SetSize(cellWidth, cellHeight)
            slot:ClearAllPoints()
            slot:SetPoint(
                "TOPLEFT",
                panel,
                "TOPLEFT",
                gridLeft + offset % layout.columns * cellWidth,
                -PADDING - math.floor(offset / layout.columns) * cellHeight
            )
        end
        entries, pageSize = collected, layout.pageSize
        showPage(page)
    end

    previous:SetScript("OnClick", function()
        showPage(page - 1)
    end)
    nextPage:SetScript("OnClick", function()
        showPage(page + 1)
    end)

    local function showToggleTooltip(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText("MiniAddonNest Forever")
        if settings.unlocked then
            GameTooltip:AddLine("Left-drag to move. Right-click to lock.", 1, 1, 1)
        else
            GameTooltip:AddLine("Right-click to unlock.", 1, 1, 1)
        end
        GameTooltip:Show()
    end

    local dragged = false
    local function stopDragging(self)
        self:SetScript("OnUpdate", nil)
    end
    toggle:SetScript("OnMouseDown", function(_, button)
        if button == "LeftButton" then
            dragged = false
        end
    end)
    toggle:SetScript("OnDragStart", function(self)
        if not settings.unlocked or InCombatLockdown() or self:IsProtected() or panel:IsProtected() then
            return
        end
        local x, y = self:GetCenter()
        local left, bottom = UIParent:GetRect()
        if not x or not left then
            return
        end
        local cursorX, cursorY = GetCursorPosition()
        local scale = UIParent:GetEffectiveScale()
        local grabX, grabY = cursorX / scale - x, cursorY / scale - y
        local buttonWidth, buttonHeight = self:GetSize()
        local halfWidth, halfHeight = buttonWidth / 2, buttonHeight / 2
        dragged = true
        panel:Hide()
        if GameTooltip:IsOwned(self) then
            GameTooltip:Hide()
        end
        self:ClearAllPoints()
        self:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x - left, y - bottom)
        -- Only track the pointer during a drag. The toggle belongs to UIParent and uses its scale.
        self:SetScript("OnUpdate", function(frame)
            if InCombatLockdown() or frame:IsProtected() then
                stopDragging(frame)
                return
            end
            local rootLeft, rootBottom, width, height = UIParent:GetRect()
            if not rootLeft or width <= 0 or height <= 0 then
                return
            end
            local mouseX, mouseY = GetCursorPosition()
            local parentScale = UIParent:GetEffectiveScale()
            local offsetX = clamp(mouseX / parentScale - rootLeft - grabX, halfWidth, width - halfWidth)
            local offsetY = clamp(mouseY / parentScale - rootBottom - grabY, halfHeight, height - halfHeight)
            frame:SetPoint("CENTER", UIParent, "BOTTOMLEFT", offsetX, offsetY)
            settings.x, settings.y = offsetX / width, offsetY / height
        end)
    end)
    toggle:SetScript("OnDragStop", function(self)
        local update = self:GetScript("OnUpdate")
        if update then
            update(self)
            stopDragging(self)
            queueRefresh()
        end
    end)
    toggle:SetScript("OnHide", stopDragging)

    toggle:SetScript("OnEnter", function(self)
        medallion:SetVertexColor(1, 1, 1)
        showToggleTooltip(self)
    end)
    toggle:SetScript("OnLeave", function(self)
        medallion:SetVertexColor(0.86, 0.86, 0.86)
        if GameTooltip:IsOwned(self) then
            GameTooltip:Hide()
        end
    end)
    toggle:SetScript("OnClick", function(self, button)
        if self:IsProtected() then
            return
        end
        if button == "RightButton" then
            if InCombatLockdown() then
                return
            end
            stopDragging(self)
            settings.unlocked = not settings.unlocked
            registerToggleDrag(self, settings.unlocked)
            showToggleTooltip(self)
            return
        end
        if dragged or panel:IsProtected() then
            return
        end
        if panel:IsShown() then
            panel:Hide()
            return
        end

        if not InCombatLockdown() then
            refresh()
        end
        panel:Show()
    end)

    panel:RegisterEvent("DISPLAY_SIZE_CHANGED")
    panel:RegisterEvent("UI_SCALE_CHANGED")
    panel:RegisterEvent("PLAYER_REGEN_DISABLED")
    panel:RegisterEvent("PLAYER_REGEN_ENABLED")
    panel:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_REGEN_DISABLED" then
            stopDragging(toggle)
            return
        end
        if InCombatLockdown() or toggle:IsProtected() then
            return
        end
        if settings.x and settings.y then
            placeToggle(toggle, settings)
        end
        if panel:IsShown() then
            queueRefresh()
        end
    end)

    return panel, refresh, queueRefresh
end
