local function noop() end

local function newClient(saved)
    local c = { calls = 0, forbidden = 0, widgets = {}, authenticated = true }
    local env = setmetatable({
        UISpecialFrames = {}, SlashCmdList = {}, TankServiceDB = saved,
        GameFontHighlight = {}, GameFontHighlightLarge = {}, GameFontNormal = {},
        Enum = { LFGEntryGeneralPlaystyle = { Learning = 1, FunRelaxed = 2, FunSerious = 3, Expert = 4 } },
        GetCursorPosition = function() return 145, 100 end,
        UnitLevel = function() return c.level or 60 end,
        GetCVarBool = function(name)
            assert(name == "disableSuggestedLevelActivityFilter")
            return c.ignoreLevel
        end,
        GameTooltip = { Hide = noop, SetOwner = noop, SetText = noop, AddLine = noop, Show = noop },
        Constants = { LFGConstsExposed = { GROUP_FINDER_MAX_ACTIVITY_CAPACITY = 3 } },
        InCombatLockdown = function() return c.combat end,
        IsInGroup = function() return c.grouped end,
        C_LFGInfo = { CanPlayerUsePremadeGroup = function() return not c.blocked end },
        LFGUtil_GetFilteredActivities = function() return { 21, 22, 23, 24 } end,
    }, { __index = _G })
    c.env = env
    local function forbidden()
        c.forbidden = c.forbidden + 1
        error("Touched the protected comment or tried to publish a listing")
    end

    env.SendChatMessage = forbidden
    env.C_ChatInfo = { SendChatMessage = forbidden }
    local frame = {}
    for method in string.gmatch([[
        ClearAllPoints SetFrameStrata SetClampedToScreen SetMovable EnableMouse
        RegisterForDrag StartMoving StopMovingOrSizing SetBackdrop SetBackdropColor SetBackdropBorderColor
        SetJustifyH SetColorTexture SetMaxLines SetCursorPosition SetTextColor SetFontObject
        SetAutoFocus SetTexture SetAlpha SetHighlightFontObject SetNormalFontObject SetFrameLevel
        RegisterForClicks SetHighlightTexture
    ]], "%S+") do frame[method] = noop end
    function env.CreateFrame(kind, name, parent, template)
        local f = setmetatable({
            scripts = {}, events = {}, visible = true, kind = kind, parent = parent, text = "",
        }, { __index = frame })
        c.widgets[#c.widgets + 1] = f
        if name then env[name] = f end
        if template == "UIPanelInputScrollFrameTemplate" then
            f.EditBox = env.CreateFrame("EditBox", nil, f)
            if name == "TankServiceTemplate" then c.note = f.EditBox end
            if name == "TankServiceParty" then c.party = f.EditBox end
        elseif template == "UIPanelScrollFrameTemplate" then
            f.ScrollBar = env.CreateFrame("Slider", nil, f)
        end
        return f
    end
    function frame:SetScript(name, fn) self.scripts[name] = fn end
    function frame:HookScript(name, fn)
        local previous = self.scripts[name]
        self.scripts[name] = function(...)
            if previous then previous(...) end
            fn(...)
        end
    end
    function frame:fire(script, ...)
        if self.scripts[script] then self.scripts[script](self, ...) end
    end
    function frame:RegisterEvent(event) self.events[event] = true end
    function c.event(event, ...)
        for _, widget in ipairs(c.widgets) do
            if widget.events[event] then widget:fire("OnEvent", event, ...) end
        end
    end
    function frame:GetText() return self.text end
    function frame:GetNumLetters() return #self.text end
    function frame:SetMaxLetters(max) self.limit = max end
    function frame:SetText(text, user)
        self.text = self.limit and text:sub(1, self.limit) or text
        if self.caption then self.caption:SetText(self.text) end
        self:fire("OnTextChanged", user or false)
    end
    function frame:SetFontString(caption) self.caption = caption end
    function frame:SetPoint(point, anchor, relative, x, y)
        assert(anchor and relative and point)
        self.anchor, self.x, self.y = anchor, x, y
    end
    function frame:SetSize(width, height) self.width, self.height = width, height end
    function frame:GetWidth() return self.width end
    function frame:GetHeight() return self.height end
    function frame:SetHeight(h) self.height = h end
    function frame:SetWidth(w) self.width = w end
    function frame:SetScale(scale) self.scale = scale end
    function frame.GetFrameLevel() return 1 end
    function frame.GetEffectiveScale() return 1 end
    function frame.GetCenter() return 100, 100 end
    function frame:SetScrollChild(child) self.scrollChild = child end
    function frame:SetValue(value) self.value = value end
    function frame:GetHighlightTexture() return self end
    function frame:Show() self.visible = true end
    function frame:Hide() self.visible = false self:fire("OnHide") end
    function frame:IsVisible() return self.visible and (not self.parent or self.parent:IsVisible()) end
    function frame:IsShown() return self.visible end
    function frame:SetShown(value) self.visible = value end
    function frame:CreateFontString() return env.CreateFrame("FontString", nil, self) end
    function frame:CreateTexture() return env.CreateFrame("Texture", nil, self) end
    env.UIParent = env.CreateFrame("Frame")
    env.UIParent:SetSize(1366, 768)
    env.Minimap = env.CreateFrame("Frame", nil, env.UIParent)
    env.Minimap:SetSize(140, 140)
    function frame:SetFocus() self.focus = true end
    function frame:ClearFocus() self.focus = false self.selection = nil end
    function frame:ClearHighlightText() self.selection = nil end
    function frame:HighlightText()
        assert(self.focus, "Editor was not focused before selecting text")
        self.selection = self.text
    end
    function env.UIPanelInputScrollFrame_OnLoad(box)
        assert(box.maxLetters == 255)
        box.EditBox:SetMaxLetters(box.maxLetters)
    end
    local names = { [21] = "Scholomance", [22] = "Stratholme", [23] = "BRD", [24] = "Zul'Farrak" }
    c.names = names
    env.C_LFGList = {
        GetAvailableActivities = function(category)
            assert(category == 2)
            if c.cold then return {} end
            local ids = {}
            for id in pairs(names) do ids[#ids + 1] = id end
            return ids
        end,
        RequestAvailableActivities = function() c.requests = (c.requests or 0) + 1 end,
        HasActiveEntryInfo = function() return c.active end,
        GetActivityInfoTable = function(id)
            if names[id] then
                return { fullName = names[id], shortName = id == 22 and "Strat" or "",
                    minLevelSuggestion = 55, maxLevelSuggestion = 60 }
            end
        end,
        IsPlayerAuthenticatedForLFG = function(category) assert(category == 2) return c.authenticated end,
        CreateListing = forbidden, UpdateListing = forbidden, RemoveListing = forbidden,
        ClearCreationTextFields = forbidden,
    }
    env.C_LFGListRoles = {
        SetRoles = function(roles)
            c.calls = c.calls + 1
            if c.rejectRole then return false end
            c.roles = roles
            return true
        end,
    }
    local form = {
        IsVisible = function() return c.open end,
        ActivityView = {
            IsVisible = function() return c.open end,
            Comment = { EditBox = { SetText = forbidden, GetText = forbidden, Insert = forbidden } },
            PlayStyleDropdown = { GenerateMenu = noop },
        },
        LoadSoloRoles = noop, UpdatePostButtonEnableState = noop,
        CreateOrUpdateListing = forbidden,
    }
    c.form = form
    function form:GetCategorySelection() return self.category end
    function form:SetCategorySelection(category)
        assert(category == 2)
        self.category = category
        self.activities = { [21] = false, [22] = false, [23] = false, [24] = false }
    end
    function form:SetActivity(id, selected, allowCreate, userInput)
        if allowCreate or self.activities[id] ~= nil then self.activities[id] = selected end
        if userInput then self.dirty = true end
    end
    function form:SetAllActivities(selected, userInput)
        for id in pairs(self.activities) do self:SetActivity(id, selected, false, userInput) end
    end
    function env.GroupFinderVanillaStyle_LoadUI()
        env.LFGListingFrame = form
        env.LFGParentFrame = form
    end
    function env.LFGVanilla_ShowFrame(tab) assert(tab == 1) c.open = true end
    function env.LFGListingActivityView_UpdateActivities(view) assert(view == form.ActivityView) end
    function env.LFGListingActivityView_OnPlayStyleSelectedInternal(view, style)
        view.generalPlaystyle = style
    end
    function c.click(label)
        for _, w in ipairs(c.widgets) do
            if w.kind == "Button" and w:IsVisible() and
                (w.text == label or (w.title and w.title:GetText() == label)) then
                w:fire("OnClick")
                return
            end
        end
        error("Missing button " .. label)
    end
    function c.sees(text)
        for _, w in ipairs(c.widgets) do
            if w.kind == "FontString" and w:IsVisible() and w.text:find(text, 1, true) then return true end
        end
        return false
    end
    local addon = {}
    for file in io.lines("TankService/TankService.toc") do
        if file:match("%.lua$") then
            local chunk = assert(loadfile("TankService/" .. file))
            setfenv(chunk, env)("TankService", addon)
        end
    end
    c.event("PLAYER_LOGIN")
    c.command = env.SlashCmdList.TANKSERVICE
    function c.openFinder()
        env.GroupFinderVanillaStyle_LoadUI()
        env.LFGVanilla_ShowFrame(1)
        form:SetCategorySelection(2)
    end
    return c
end

local function savedClient()
    local c = newClient()
    c.command("")
    c.openFinder()
    c.form.activities[21], c.form.activities[23] = true, true
    c.form.ActivityView.generalPlaystyle = 3
    c.click("Import from Group Finder")
    assert(c.sees("Scholomance") and c.sees("BRD"))
    return c
end

local count = 0
local function test(name, fn)
    local c = fn()
    assert(c.forbidden == 0, "A protected action was attempted")
    count = count + 1
    print("ok  " .. name)
end

test("Copy selects the complete current template without opening the finder", function()
    local c = newClient()
    c.command("text")
    assert(not c.open and c.note.selection:find("unneeded blues"))
    local message = "Tank for Stratholme, full run"
    c.note:SetText(message, true)
    c.click("Select note")
    assert(c.note.selection == message)
    c.click("Profile 2")
    assert(c.note.text == "" and not c.note.focus)
    c.note:SetText("Other profile", true)
    local fresh = newClient(c.env.TankServiceDB)
    fresh.command("text")
    assert(fresh.note.selection == "Other profile")
    fresh.click("Profile 1")
    fresh.click("Select note")
    assert(fresh.note.selection == message and not fresh.open)
    return fresh
end)

test("Party shortcut selects the default in a group without touching Group Finder", function()
    local c = newClient()
    c.grouped = true
    c.command("party")
    assert(c.party and c.party.focus and c.party.selection, "Party shortcut did not select the message")
    assert(c.party.selection == "Is everyone okay with me taking greens and unneeded blues for tanking? "
        .. "I'll pass if anyone rolls Need.", "Party message does not explain the loot agreement")
    assert(not c.open and c.calls == 0 and not c.note.focus)
    c.command("")
    assert(not c.party.focus)
    return c
end)

test("The two editable messages stay independent across profiles and reloads", function()
    local c = newClient()
    c.command("")
    c.note:SetText("Tank LFG", true)
    c.party:SetText("Is everyone okay with the loot rules?", true)
    c.click("Select note")
    assert(c.note.selection == "Tank LFG" and not c.party.focus)
    c.click("Select message")
    assert(c.party.selection == "Is everyone okay with the loot rules?" and not c.note.focus)
    c.click("Profile 3")
    assert(c.party.text:find("rolls Need") and not c.party.focus)
    c.party:SetText("Other party", true)
    c.note:SetText("Other note", true)
    local fresh = newClient(c.env.TankServiceDB)
    fresh.command("party")
    assert(fresh.party.selection == "Other party" and fresh.note.text == "Other note")
    fresh.click("Profile 1")
    fresh.click("Select message")
    assert(fresh.party.selection == "Is everyone okay with the loot rules?")
    assert(fresh.note.text == "Tank LFG")
    return fresh
end)

test("An existing character keeps old notes and deliberately empty messages", function()
    local c = newClient({ selected = 2, profiles = {
        { ids = {}, text = "", partyText = "" },
        { ids = {21, 22}, text = "My old note", playstyle = 3 },
    } })
    c.command("party")
    assert(c.party.selection:find("rolls Need") and c.note.text == "My old note")
    c.command("2")
    assert(c.form.activities[21] and c.form.activities[22] and c.form.ActivityView.generalPlaystyle == 3)
    c.click("Edit profiles")
    c.click("Profile 1")
    assert(c.party.text == "" and c.note.text == "")
    c.click("Select message")
    assert(c.sees("Enter a message"))
    return c
end)

test("A missing dungeon catalog does not block copying", function()
    local c = newClient(savedClient().env.TankServiceDB)
    c.env.C_LFGList.GetActivityInfoTable = function() error("Catalog unavailable") end
    c.command("text")
    assert(c.note.selection == c.env.TankServiceDB.profiles[1].text and not c.open)
    return c
end)

test("Preparing a saved profile replaces the old selection and restores tank and playstyle", function()
    local c = newClient(savedClient().env.TankServiceDB)
    c.command("")
    c.openFinder()
    c.form.activities[22] = true
    c.click("Prepare as tank")
    local a = c.form.activities
    assert(c.form.dirty and a[21] and not a[22] and a[23] and not a[24])
    assert(c.roles.tank and c.roles.dps == false and c.roles.healer == false)
    assert(c.form.ActivityView.generalPlaystyle == 3 and c.sees("Tank role and dungeons ready"))
    return c
end)

test("The numbered shortcut opens a fresh listing and applies just that profile", function()
    local c = savedClient()
    c.click("Profile 2")
    c.form:SetAllActivities(false, true)
    c.form.activities[24] = true
    c.click("Import from Group Finder")
    local fresh = newClient(c.env.TankServiceDB)
    fresh.command("2")
    assert(fresh.form.activities[24] and not fresh.form.activities[23])
    fresh.command("1")
    assert(fresh.form.activities[23] and not fresh.form.activities[24])
    return fresh
end)

test("A hidden dungeon prevents partial changes, including role changes", function()
    local c = savedClient()
    c.form:SetAllActivities(false, true)
    c.form.activities[21] = nil
    c.form.activities[22] = true
    c.click("Prepare as tank")
    assert(c.calls == 0 and c.form.activities[22] and not c.form.activities[23])
    assert(c.sees("Scholomance is unavailable"))
    return c
end)

test("An empty or oversized selection does not erase the saved one", function()
    local c = savedClient()
    c.form:SetAllActivities(false, true)
    c.click("Import from Group Finder")
    assert(c.sees("at least one"))
    c.form:SetAllActivities(true, true)
    c.click("Import from Group Finder")
    assert(c.sees("Too many"))
    c.click("Prepare as tank")
    assert(c.form.activities[21] and not c.form.activities[22] and c.form.activities[23])
    return c
end)

test("An existing non-dungeon draft stays intact", function()
    local c = savedClient()
    c.form.category = 114
    c.form.activities = { [80] = true }
    c.command("1")
    assert(c.form.category == 114 and c.form.activities[80] and c.calls == 0)
    return c
end)

test("Unavailable comments still allow preparation and copying", function()
    local c = savedClient()
    c.authenticated = false
    c.click("Prepare as tank")
    assert(c.roles.tank and c.sees("disabled listing comments"))
    c.click("Select note")
    assert(c.note.selection ~= nil)
    return c
end)

test("A failed role change preserves the current selection", function()
    local c = savedClient()
    c.form:SetAllActivities(false, true)
    c.form.activities[24] = true
    c.rejectRole = true
    c.click("Prepare as tank")
    assert(c.sees("declined the tank role") and c.form.activities[24] and not c.form.activities[21])
    return c
end)

for _, state in ipairs({ "active", "grouped", "combat", "blocked" }) do
    test("No form changes when " .. state, function()
        local c = newClient(savedClient().env.TankServiceDB)
        c[state] = true
        c.command("1")
        assert(not c.open and c.calls == 0)
        c.command("text")
        assert(c.note.selection and not c.open)
        return c
    end)
end

test("Minimap clicks open a standalone editor and select party text during combat", function()
    local c = newClient()
    local button = c.env.TankServiceMinimapButton
    assert(button and button:IsVisible() and not c.env.TankServiceFrame)
    button:fire("OnClick", "LeftButton")
    assert(c.env.TankServiceFrame:IsVisible() and not c.open and c.calls == 0)
    assert(c.sees("Dungeons") and c.sees("55-60") and c.sees("0 / 3 selected"))
    assert(c.env.UISpecialFrames[1] == "TankServiceFrame")
    c.party:SetText("Loot rules", true)
    button:fire("OnClick", "LeftButton")
    assert(not c.env.TankServiceFrame:IsVisible())
    c.grouped, c.combat = true, true
    button:fire("OnClick", "RightButton")
    assert(c.party.selection == "Loot rules" and not c.open and c.calls == 0)
    return c
end)

test("Dragging the minimap button remembers its position across logins", function()
    local c = newClient()
    local b = c.env.TankServiceMinimapButton
    local x = b.x
    b:fire("OnDragStart")
    b:fire("OnUpdate")
    b:fire("OnDragStop")
    assert(x ~= b.x and not b.scripts.OnUpdate)
    local fresh = newClient(c.env.TankServiceDB)
    assert(fresh.env.TankServiceMinimapButton.x == b.x and fresh.env.TankServiceMinimapButton.y == b.y)
    return fresh
end)

test("Search, choose, rename and prepare a profile without a pre-existing Blizzard draft", function()
    local c = newClient()
    c.command("")
    c.env.TankServiceProfileName:SetText("Full runs", true)
    c.env.TankServiceSearch:SetText("  sCHo  ", true)
    assert(c.sees("Scholomance") and not c.sees("BRD"))
    c.click("Scholomance")
    c.click("X")
    c.click("BRD")
    c.click("Relaxed")
    c.click("Selected")
    assert(c.sees("2 / 3 selected") and not c.sees("Stratholme") and c.sees("BRD"))
    c.click("Profile 2")
    assert(c.sees("0 / 3 selected") and c.sees("Stratholme"))
    c.click("Expert")
    c.click("Stratholme")
    c.click("Full runs")
    assert(not c.open and c.calls == 0 and c.sees("2 / 3 selected"))
    local fresh = newClient(c.env.TankServiceDB)
    fresh.command("")
    assert(fresh.env.TankServiceProfileName.text == "Full runs" and not fresh.open)
    fresh.click("Prepare as tank")
    assert(fresh.open and fresh.roles.tank and fresh.form.ActivityView.generalPlaystyle == 2)
    assert(fresh.form.activities[21] and fresh.form.activities[23] and not fresh.form.activities[22])
    assert(fresh.env.TankServiceFrame.anchor == fresh.form and not fresh.env.TankServiceSearch:IsVisible())
    assert(fresh.sees("BRD") and fresh.note:IsVisible() and fresh.sees("Edit profiles"))
    fresh.click("Edit profiles")
    assert(fresh.env.TankServiceFrame.anchor == fresh.env.UIParent and fresh.env.TankServiceSearch:IsVisible())
    fresh.click("Profile 2")
    fresh.click("Prepare as tank")
    assert(fresh.form.ActivityView.generalPlaystyle == 4 and fresh.form.activities[22])
    return fresh
end)

test("Selection limits, deselection and clear apply to the active profile only", function()
    local c = newClient()
    c.command("")
    c.click("Prepare as tank")
    assert(not c.open and c.calls == 0 and c.sees("at least one dungeon"))
    c.click("Scholomance")
    c.click("Stratholme")
    c.click("BRD")
    c.click("Zul'Farrak")
    assert(c.sees("allows up to 3") and #c.env.TankServiceDB.profiles[1].ids == 3)
    c.click("Selected")
    c.click("BRD")
    assert(c.sees("2 / 3 selected") and not c.sees("BRD") and not c.sees("Zul'Farrak"))
    c.click("Profile 2")
    c.click("Zul'Farrak")
    c.click("Profile 1")
    c.click("Clear selection")
    assert(c.sees("0 / 3 selected") and c.party.text:find("rolls Need") and c.note.text:find("blues"))
    c.click("Profile 2")
    assert(c.sees("1 / 3 selected") and not c.open)
    return c
end)

test("Catalog events refresh once without losing search, text or saved selections", function()
    local c = newClient({ profiles = { { ids = { 21, 500 }, text = "Tank" } } })
    c.cold = true
    c.command("text")
    assert(c.note.selection == "Tank" and c.requests == 1 and c.sees("Dungeon 500"))
    c.env.TankServiceSearch:SetText("[", true)
    c.event("LFG_LIST_AVAILABILITY_UPDATE")
    assert(c.requests == 1 and c.sees("Waiting for the dungeon list"))
    c.cold = false
    c.event("LFG_LIST_AVAILABILITY_UPDATE")
    assert(c.requests == 1 and c.sees("No matches") and not c.sees("BRD"))
    c.click("X")
    assert(c.sees("BRD") and c.sees("Missing"))
    c.click("Dungeon 500")
    assert(c.sees("1 / 3 selected") and not c.sees("Missing") and c.note.text == "Tank")
    return c
end)

test("A long list scrolls and reuses rows while a smaller screen scales the frame", function()
    local c = newClient()
    c.env.UIParent:SetSize(720, 520)
    for i = 30, 70 do c.names[i] = "Dungeon " .. i end
    c.command("")
    local frame = c.env.TankServiceFrame
    local scroll = c.env.TankServiceDungeonList
    assert(frame.scale * frame.width <= 720 and frame.scale * frame.height <= 520)
    assert(scroll.scrollChild.height > scroll.height)
    local n = #c.widgets
    scroll.ScrollBar:SetValue(50)
    c.env.TankServiceSearch:SetText("Dungeon 70", true)
    assert(scroll.ScrollBar.value == 0 and scroll.scrollChild.height == scroll.height)
    c.click("Dungeon 70")
    c.click("X")
    assert(#c.widgets == n and c.env.TankServiceDB.profiles[1].ids[1] == 70)
    return c
end)

test("The browser warns about level filters and follows changes without editing the player setting", function()
    local c = newClient()
    c.level = 40
    c.command("")
    c.click("Scholomance")
    assert(c.sees("Ignore suggested levels") and not c.open)
    c.ignoreLevel = true
    c.event("CVAR_UPDATE", "disableSuggestedLevelActivityFilter")
    c.click("BRD")
    assert(c.sees("Dungeon saved") and c.sees("2 / 3 selected"))
    return c
end)

test("Copying with an empty catalog does not request a reset of an existing draft", function()
    local c = newClient()
    c.openFinder()
    c.form.activities[21] = true
    c.cold = true
    c.command("party")
    assert(c.party.selection and c.form.activities[21] and not c.requests)
    return c
end)

test("An unset playstyle prompts for a choice instead of reusing the previous profile's style", function()
    local c = savedClient()
    c.click("Profile 3")
    c.click("BRD")
    c.click("Prepare as tank")
    assert(c.form.activities[23] and not c.form.ActivityView.generalPlaystyle)
    assert(c.sees("Choose a playstyle"))
    return c
end)

print(count .. " TankService tests passed")
