local function noop() end

local function newClient(saved)
    local c = { calls = 0, forbidden = 0, widgets = {}, authenticated = true }
    local env = setmetatable({
        UIParent = {}, SlashCmdList = {}, TankServiceDB = saved,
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
        SetSize SetPoint ClearAllPoints SetFrameStrata SetClampedToScreen SetMovable EnableMouse
        RegisterForDrag StartMoving StopMovingOrSizing SetBackdrop SetBackdropColor SetBackdropBorderColor
        SetWidth SetJustifyH SetColorTexture SetMaxLines SetCursorPosition SetTextColor
    ]], "%S+") do frame[method] = noop end
    function env.CreateFrame(kind, name, _, template)
        local f = setmetatable({ scripts = {}, visible = true, kind = kind }, { __index = frame })
        c.widgets[#c.widgets + 1] = f
        if name then env[name] = f end
        if template == "UIPanelInputScrollFrameTemplate" then
            f.EditBox = env.CreateFrame("EditBox")
            if name == "TankServiceTemplate" then c.note = f.EditBox end
            if name == "TankServiceParty" then c.party = f.EditBox end
        end
        return f
    end
    function frame:SetScript(name, fn) self.scripts[name] = fn end
    frame.HookScript = frame.SetScript
    function frame:fire(script, ...)
        if self.scripts[script] then self.scripts[script](self, ...) end
    end
    function frame:GetText() return self.text end
    function frame:SetText(text, user)
        self.text = text
        self:fire("OnTextChanged", user or false)
    end
    function frame:Show() self.visible = true end
    function frame:Hide() self.visible = false self:fire("OnHide") end
    function frame:IsVisible() return self.visible end
    frame.IsShown = frame.IsVisible
    function frame:SetShown(value) self.visible = value end
    function frame.CreateFontString() return env.CreateFrame("FontString") end
    function frame.CreateTexture() return env.CreateFrame("Texture") end
    function frame:SetFocus() self.focus = true end
    function frame:ClearFocus() self.focus = false self.selection = nil end
    function frame:ClearHighlightText() self.selection = nil end
    function frame:HighlightText()
        assert(self.focus, "Editor was not focused before selecting text")
        self.selection = self.text
    end
    function env.UIPanelInputScrollFrame_OnLoad(box)
        assert(box.maxLetters == 255)
    end
    local names = { [21] = "Scholomance", [22] = "Stratholme", [23] = "BRD", [24] = "Zul'Farrak" }
    env.C_LFGList = {
        HasActiveEntryInfo = function() return c.active end,
        GetActivityInfoTable = function(id)
            if names[id] then return { fullName = names[id] } end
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
            if w.kind == "Button" and w.text and w.text:find(label, 1, true) then
                w:fire("OnClick")
                return
            end
        end
        error("Missing button " .. label)
    end
    function c.sees(text)
        for _, w in ipairs(c.widgets) do
            if w.kind == "FontString" and w.text:find(text, 1, true) then return true end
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
    c.command = env.SlashCmdList.TANKSERVICE
    return c
end

local function savedClient()
    local c = newClient()
    c.command("")
    c.form.activities[21], c.form.activities[23] = true, true
    c.form.ActivityView.generalPlaystyle = 3
    c.click("Save selection")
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
    c.click("Save selection")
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
    c.click("Save selection")
    assert(c.sees("at least one"))
    c.form:SetAllActivities(true, true)
    c.click("Save selection")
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

print(count .. " TankService tests passed")
