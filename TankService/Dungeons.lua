local _, TS = ...
local LIMIT = Constants.LFGConstsExposed.GROUP_FINDER_MAX_ACTIVITY_CAPACITY
local ROW_WIDTH, ROW_HEIGHT, LIST_HEIGHT = 302, 32, 288

local function createRow(parent, index, toggle)
    local row = CreateFrame("Button", nil, parent)
    TS.place(row, parent, 0, (index - 1) * ROW_HEIGHT, ROW_WIDTH, ROW_HEIGHT)
    row.fill = TS.rect(row, 0, 0, ROW_WIDTH, ROW_HEIGHT - 1, 0.1, 0.14, 0.18)
    TS.rect(row, 9, 9, 14, 14, 0.035, 0.053, 0.073)
    row.check = row:CreateTexture(nil, "ARTWORK")
    TS.place(row.check, row, 5, 3, 25, 25)
    row.check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
    row.title = TS.label(row, "GameFontHighlight", "", 32, 0, 205, ROW_HEIGHT)
    row.title:SetMaxLines(1)
    row.level = TS.label(row, "GameFontNormalSmall", "", 238, 0, 54, ROW_HEIGHT, "RIGHT")
    row:SetHighlightTexture("Interface\\Buttons\\UI-Listbox-Highlight2", "ADD")
    row:GetHighlightTexture():SetAlpha(0.25)
    row:SetScript("OnClick", function(self) toggle(self.id) end)
    row:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(self.title:GetText())
        if self.missing then
            GameTooltip:AddLine("Unavailable in Group Finder. Click to remove.", 1, 0.65, 0.34)
        elseif self.filtered then
            GameTooltip:AddLine("Hidden by the Group Finder level filter.", 1, 0.65, 0.34)
        elseif self.level:GetText() ~= "" then
            GameTooltip:AddLine("Suggested level " .. self.level:GetText(), 1, 1, 1)
        end
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function(self)
        if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    return row
end

local function matches(dungeon, query)
    return dungeon.name:lower():find(query, 1, true)
        or (dungeon.short or ""):lower():find(query, 1, true)
end

function TS.createBrowser(parent, profile, message, import)
    local panel = TS.panel(parent, 18, 72, 354, 426)
    TS.label(panel, "GameFontNormalLarge", "Dungeons", 14, 8, 150, 28)
    local count = TS.label(panel, "GameFontHighlight", "", 165, 8, 175, 28, "RIGHT")
    local search = TS.input(panel, "TankServiceSearch", 14, 44, 192, 60, "Search dungeons")
    panel.search = search
    local scroll = CreateFrame("ScrollFrame", "TankServiceDungeonList", panel, "UIPanelScrollFrameTemplate")
    TS.place(scroll, panel, 14, 84, ROW_WIDTH, LIST_HEIGHT)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(ROW_WIDTH, LIST_HEIGHT)
    scroll:SetScrollChild(content)
    scroll.ScrollBar.scrollStep = ROW_HEIGHT * 3
    local empty = TS.label(content, "GameFontHighlight", "", 16, 86, ROW_WIDTH - 32, 84, "CENTER")
    local catalog, rows, selectedOnly = {}, {}, false

    local function toggle(id)
        local ids = profile().ids
        for i, current in ipairs(ids) do
            if id == current then
                table.remove(ids, i)
                message("Dungeon removed from this profile.")
                panel:Refresh()
                return
            end
        end
        if #ids >= LIMIT then
            message("Group Finder allows up to " .. LIMIT .. " dungeons per listing.", true)
            return
        end
        ids[#ids + 1] = id
        if catalog[id].filtered then
            message("Saved. Ignore suggested levels in Group Finder to list this dungeon.", true)
        else
            message("Dungeon saved. Prepare as tank opens Group Finder for review.")
        end
        panel:Refresh()
    end

    local filter = TS.button(panel, "Selected", 242, 44, 98, 28, function(self)
        selectedOnly = not selectedOnly
        self:SetActive(selectedOnly)
        panel:Refresh(true)
    end)
    TS.button(panel, "X", 208, 44, 26, 28, function()
        search:SetText("")
        search:ClearFocus()
    end)
    TS.button(panel, "Import from Group Finder", 14, 384, 190, 28, import)
    TS.button(panel, "Clear selection", 212, 384, 128, 28, function()
        profile().ids = {}
        panel:Reset()
        message("Dungeon selection cleared. Your messages are unchanged.")
    end)

    function panel.Refresh(_, resetScroll)
        local ids, chosen, visible = profile().ids, {}, {}
        local query = (search:GetText() or ""):lower():match("^%s*(.-)%s*$")
        count:SetText(#ids .. " / " .. LIMIT .. " selected")
        for _, id in ipairs(ids) do
            chosen[id] = true
            -- Saved selections must remain removable even after an activity disappears.
            if not catalog[id] then
                local stale = { id = id, name = TS.dungeonName(id), missing = true, level = "Missing" }
                if matches(stale, query) then visible[#visible + 1] = stale end
            end
        end
        for id, dungeon in pairs(catalog) do
            if (not selectedOnly or chosen[id]) and matches(dungeon, query) then
                visible[#visible + 1] = dungeon
            end
        end
        table.sort(visible, function(a, b) return a.name < b.name end)
        for i, dungeon in ipairs(visible) do
            local row = rows[i] or createRow(content, i, toggle)
            rows[i] = row
            row.id, row.missing, row.filtered = dungeon.id, dungeon.missing, dungeon.filtered
            row.title:SetText(dungeon.name)
            if row.missing or row.filtered then row.title:SetTextColor(1, 0.65, 0.34)
            else row.title:SetTextColor(1, 1, 1) end
            row.level:SetText(dungeon.level)
            row.check:SetShown(chosen[row.id] or false)
            if chosen[row.id] then row.fill:SetColorTexture(0.07, 0.24, 0.26, 1)
            else row.fill:SetColorTexture(0.085, 0.12, 0.155, 1) end
            row:Show()
        end
        for i = #visible + 1, #rows do rows[i]:Hide() end
        empty:SetShown(#visible == 0)
        if selectedOnly and #ids == 0 then
            empty:SetText("No dungeons selected. Click Selected to see all dungeons.")
        elseif not next(catalog) then
            empty:SetText("Waiting for the dungeon list. If it stays empty, open Group Finder.")
        else
            empty:SetText("No matches. Try another name or clear the search.")
        end
        local height = math.max(LIST_HEIGHT, #visible * ROW_HEIGHT)
        content:SetHeight(height)
        if resetScroll then scroll.ScrollBar:SetValue(0) end
    end

    function panel:LoadCatalog(request)
        local ok, data = pcall(TS.catalog)
        catalog = ok and data or {}
        self:Refresh()
        -- Blizzard resets open drafts on an availability update.
        if request and not next(catalog) and not InCombatLockdown()
            and not (LFGListingFrame and LFGListingFrame:GetCategorySelection()) then
            pcall(C_LFGList.RequestAvailableActivities)
        end
    end

    function panel:Reset()
        selectedOnly = false
        filter:SetActive(false)
        search:SetText("")
        self:Refresh(true)
    end

    search:HookScript("OnTextChanged", function() panel:Refresh(true) end)
    panel:RegisterEvent("LFG_LIST_AVAILABILITY_UPDATE")
    panel:RegisterEvent("CVAR_UPDATE")
    panel:SetScript("OnEvent", function(self, event, name)
        if event == "CVAR_UPDATE" and name ~= "disableSuggestedLevelActivityFilter" then return end
        if self:IsVisible() then self:LoadCatalog(false) end
    end)
    return panel
end
