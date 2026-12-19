local _, TS = ...
local PROFILE_COUNT = 3
local WIDTH, COMPACT, HEIGHT = 782, 416, 572
local DEFAULT_PARTY = "Is everyone okay with me taking greens and unneeded blues for tanking? "
    .. "I'll pass if anyone rolls Need."
local window, status, browser, details, nameField, prepare, back, settings, summary
local editors, tabs, styles = {}, {}, {}

local function init()
    if type(TankServiceDB) ~= "table" then TankServiceDB = {} end
    local db = TankServiceDB
    if type(db.profiles) ~= "table" then db.profiles = {} end
    for i = 1, PROFILE_COUNT do
        local p = db.profiles[i]
        if type(p) ~= "table" then p = {} end
        if type(p.name) ~= "string" then p.name = "" end
        if type(p.ids) ~= "table" then p.ids = {} end
        if type(p.text) ~= "string" then
            p.text = i == 1 and "Tank LFG - greens & unneeded blues reserved." or ""
        end
        if type(p.partyText) ~= "string" then p.partyText = DEFAULT_PARTY end
        db.profiles[i] = p
    end
    if type(db.selected) ~= "number" or db.selected < 1 or db.selected > PROFILE_COUNT
        or db.selected % 1 ~= 0 then db.selected = 1 end
end

local function profile()
    return TankServiceDB.profiles[TankServiceDB.selected]
end

local function profileName(index)
    local name = TankServiceDB.profiles[index].name
    return name:find("%S") and name or ("Profile " .. index)
end

local function message(text, isError)
    if isError then status:SetTextColor(1, 0.65, 0.34)
    else status:SetTextColor(0.7, 0.85, 0.9) end
    status:SetText(text)
end

local function clearSelection()
    nameField:ClearFocus()
    browser.search:ClearFocus()
    for _, editor in pairs(editors) do
        editor:ClearFocus()
        editor:ClearHighlightText()
    end
end

local function highlight(key)
    clearSelection()
    local editor = editors[key]
    editor:SetFocus()
    editor:HighlightText()
    if editor:GetText() == "" then
        message("Enter a message in the selected field first.", true)
    elseif key == "partyText" then
        message("Press Ctrl+C to copy. Open party chat with /p, paste with Ctrl+V and press Enter to send.")
    else
        message("Press Ctrl+C to copy. WoW blocks pasting in Group Finder, so type the note there.")
    end
end

local function updateStyles()
    for id, button in pairs(styles) do button:SetActive(id == profile().playstyle) end
end

local function selectProfile(index)
    clearSelection()
    TankServiceDB.selected = index
    for i, tab in ipairs(tabs) do
        tab:SetText(profileName(i))
        tab:SetActive(i == index)
    end
    nameField:SetText(profile().name)
    nameField:SetCursorPosition(0)
    updateStyles()
    for key, editor in pairs(editors) do
        editor:SetText(profile()[key])
        editor:SetCursorPosition(0)
    end
    browser:Reset()
    if #profile().ids == 0 then
        message("Select dungeons and a playstyle. Changes save automatically for this character.")
    else
        message("Prepare as tank replaces the dungeon selection in Group Finder. You confirm the listing.")
    end
end

local function layout(compact)
    local width = compact and COMPACT or WIDTH
    window:SetSize(width, HEIGHT)
    window:SetScale(math.min(1, (UIParent:GetWidth() - 12) / width, (UIParent:GetHeight() - 12) / HEIGHT))
    browser:SetShown(not compact)
    for _, tab in ipairs(tabs) do tab:SetShown(not compact) end
    settings:SetShown(not compact)
    summary:SetShown(compact)
    prepare:SetShown(not compact)
    back:SetShown(compact)
    details:ClearAllPoints()
    details:SetPoint("TOPRIGHT", window, "TOPRIGHT", -18, -72)
    status:SetWidth(compact and COMPACT - 36 or WIDTH - 250)
    window:ClearAllPoints()
    if compact then
        local names = {}
        for _, id in ipairs(profile().ids) do names[#names + 1] = TS.dungeonName(id) end
        summary.heading:SetText(profileName(TankServiceDB.selected) .. "  |cff77dfd3·  Tank|r")
        summary.names:SetText(table.concat(names, ", "))
        window:SetPoint("TOPLEFT", LFGParentFrame, "TOPRIGHT", 32, -12)
    else
        window:SetPoint("CENTER", UIParent, "CENTER")
        browser:LoadCatalog(true)
    end
end

local function apply(action)
    clearSelection()
    local ok, success, reason = pcall(action, profile())
    if not ok then
        message("Couldn't prepare the form. Open Group Finder and check your selection.", true)
        return
    end
    if success then
        if action == TS.prepare then layout(true)
        else selectProfile(TankServiceDB.selected) end
    end
    message(reason, not success)
end

local function addEditor(key, name, title, caption, top, height, hint)
    TS.label(details, "GameFontNormal", title, 16, top, 171, 28)
    local counter = TS.label(details, "GameFontHighlightSmall", "0 / 255", 182, top, 55, 28, "RIGHT")
    counter:SetTextColor(0.61, 0.73, 0.78)
    TS.button(details, caption, 246, top, 118, 28, function() highlight(key) end)
    local box = CreateFrame("ScrollFrame", name, details, "UIPanelInputScrollFrameTemplate")
    TS.place(box, details, 21, top + 42, 338, height)
    box.maxLetters = 255
    box.hideCharCount = true
    -- The template reads its width on load, before Lua has sized the scroll frame.
    UIPanelInputScrollFrame_OnLoad(box)
    local editor = box.EditBox
    editors[key] = editor
    editor:SetFontObject(GameFontHighlight)
    editor:HookScript("OnTextChanged", function(self, userInput)
        counter:SetText((self:GetNumLetters() or 0) .. " / 255")
        if userInput then profile()[key] = self:GetText() end
    end)
    local help = TS.label(details, "GameFontHighlightSmall", hint, 16, top + height + 52, 348, 22)
    help:SetTextColor(0.67, 0.79, 0.84)
end

local function createDetails()
    details = TS.panel(window, 384, 72, 380, 426)
    settings = TS.place(CreateFrame("Frame", nil, details), details, 0, 0, 380, 122)
    TS.label(settings, "GameFontNormal", "Profile name", 16, 14, 102, 28)
    nameField = TS.input(settings, "TankServiceProfileName", 120, 14, 244, 18, "Name this profile")
    nameField:HookScript("OnTextChanged", function(self, userInput)
        if userInput then
            profile().name = self:GetText()
            local index = TankServiceDB.selected
            tabs[index]:SetText(profileName(index))
        end
    end)
    TS.label(settings, "GameFontNormal", "Playstyle", 16, 51, 348, 22)
    local ids = Enum.LFGEntryGeneralPlaystyle
    local function addStyle(index, id, label)
        styles[id] = TS.button(settings, label, 16 + (index - 1) * 88, 78, 84, 28, function()
            profile().playstyle = id
            updateStyles()
            message(label .. " playstyle saved for this profile.")
        end)
    end
    addStyle(1, ids.Learning, "Learning")
    addStyle(2, ids.FunRelaxed, "Relaxed")
    addStyle(3, ids.FunSerious, "Serious")
    addStyle(4, ids.Expert, "Expert")
    summary = TS.place(CreateFrame("Frame", nil, details), details, 0, 0, 380, 122)
    summary.heading = TS.label(summary, "GameFontNormalLarge", "", 16, 10, 348, 28)
    summary.names = TS.label(summary, "GameFontHighlight", "", 16, 41, 348, 69)
    summary.names:SetMaxLines(4)
    summary:EnableMouse(true)
    summary:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Selected dungeons")
        for _, id in ipairs(profile().ids) do GameTooltip:AddLine(TS.dungeonName(id), 1, 1, 1) end
        GameTooltip:Show()
    end)
    summary:SetScript("OnLeave", function(self)
        if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    TS.rect(details, 16, 121, 348, 1, 0.17, 0.24, 0.28)
    addEditor("text", "TankServiceTemplate", "Group Finder note", "Select note", 134, 54,
        "Type this note in Group Finder. WoW blocks pasting there.")
    addEditor("partyText", "TankServiceParty", "Party message", "Select message", 269, 68,
        "Select the message, then press Ctrl+C to copy it for chat.")
end

local function createWindow()
    window = CreateFrame("Frame", "TankServiceFrame", UIParent, "BackdropTemplate")
    window:Hide()
    window:SetSize(WIDTH, HEIGHT)
    window:SetFrameStrata("DIALOG")
    window:SetClampedToScreen(true)
    window:SetMovable(true)
    window:EnableMouse(true)
    window:RegisterForDrag("LeftButton")
    window:SetScript("OnDragStart", window.StartMoving)
    window:SetScript("OnDragStop", window.StopMovingOrSizing)
    window:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1,
    })
    window:SetBackdropColor(0.027, 0.046, 0.065, 0.99)
    window:SetBackdropBorderColor(0.32, 0.45, 0.51, 1)
    local close = CreateFrame("Button", nil, window, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", window, "TOPRIGHT", -3, -3)
    local icon = TS.place(window:CreateTexture(nil, "ARTWORK"), window, 18, 16, 40, 40)
    icon:SetTexture(TS.icon)
    TS.label(window, "GameFontNormalLarge", "TankService", 68, 13, 144, 24)
    TS.label(window, "GameFontHighlightSmall", "Dungeon profiles", 69, 37, 143, 19)
    for i = 1, PROFILE_COUNT do
        tabs[i] = TS.button(window, "", 224 + (i - 1) * 170, 18, 162, 36, function() selectProfile(i) end)
    end
    browser = TS.createBrowser(window, profile, message, function() apply(TS.capture) end)
    createDetails()
    status = TS.label(window, "GameFontHighlight", "", 18, 507, WIDTH - 250, 54)
    prepare = TS.button(window, "Prepare as tank", 564, 515, 200, 40, function() apply(TS.prepare) end, true)
    back = TS.button(window, "Edit profiles", 225, 18, 140, 36, function()
        layout(false)
        selectProfile(TankServiceDB.selected)
    end)
    table.insert(UISpecialFrames, "TankServiceFrame")
    window:SetScript("OnHide", clearSelection)
end

local function show(index, action)
    if not window then createWindow() end
    window:Show()
    layout(false)
    selectProfile(index)
    if action == "prepare" then apply(TS.prepare)
    elseif action then highlight(action) end
end

SLASH_TANKSERVICE1 = "/tankservice"
SlashCmdList.TANKSERVICE = function(input)
    init()
    local arg = input:lower():match("^%s*(.-)%s*$")
    if arg == "" and window and window:IsShown() then
        window:Hide()
    elseif arg == "text" or arg == "party" then
        show(TankServiceDB.selected, arg == "party" and "partyText" or "text")
    elseif arg == "" then
        show(TankServiceDB.selected)
    elseif arg:match("^[1-3]$") then
        show(tonumber(arg), "prepare")
    else
        print("TankService · /tankservice [1-3] to prepare a profile · text or party to select a message")
    end
end
