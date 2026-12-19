local _, TS = ...
local PROFILE_COUNT = 3
local WIDTH, HEIGHT = 370, 518
local DEFAULT_PARTY = "Is everyone okay with me taking greens and unneeded blues for tanking? "
    .. "I'll pass if anyone rolls Need."
local window, status, summary
local editors, tabs = {}, {}

local function profile()
    return TankServiceDB.profiles[TankServiceDB.selected]
end

local function message(text, errorMessage)
    if errorMessage then status:SetTextColor(1, 0.65, 0.34)
    else status:SetTextColor(0.65, 0.87, 0.95) end
    status:SetText(text)
end

local function label(font, text, x, y, width)
    local fs = window:CreateFontString(nil, "OVERLAY", font)
    fs:SetPoint("TOPLEFT", window, "TOPLEFT", x, -y)
    fs:SetWidth(width)
    fs:SetJustifyH("LEFT")
    fs:SetText(text)
    return fs
end

local function button(text, x, y, width, click)
    local b = CreateFrame("Button", nil, window, "UIPanelButtonTemplate")
    b:SetPoint("TOPLEFT", window, "TOPLEFT", x, -y)
    b:SetSize(width, 26)
    b:SetText(text)
    b:SetScript("OnClick", click)
    return b
end

local function showDungeons()
    local names = {}
    for _, id in ipairs(profile().ids) do names[#names + 1] = TS.dungeonName(id) end
    table.sort(names)
    summary:SetText(#names > 0 and table.concat(names, ", ") or "No dungeons saved yet")
end

local function clearSelection()
    for _, editor in pairs(editors) do
        editor:ClearFocus()
        editor:ClearHighlightText()
    end
end

local function selectProfile(index)
    clearSelection()
    TankServiceDB.selected = index
    for i, tab in ipairs(tabs) do
        tab:SetText((i == index and "|cff70e6f4" or "|cffffffff") .. "Profile " .. i .. "|r")
        tab.marker:SetShown(i == index)
    end
    for key, editor in pairs(editors) do
        editor:SetText(profile()[key])
        editor:SetCursorPosition(0)
    end
    showDungeons()
    if #profile().ids == 0 then
        message("Choose dungeons and a playstyle in Group Finder, then click Save selection.")
    else
        message("Prepare as tank replaces the dungeon selection in Group Finder with this profile.")
    end
end

local function apply(action)
    clearSelection()
    local ok, success, reason = pcall(action, profile())
    if not ok then
        message("Couldn't prepare the form. Open Group Finder and check your selection.", true)
        return
    end
    if success then showDungeons() end
    message(reason, not success)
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

local function addEditor(key, name, title, caption, top, height)
    label("GameFontNormal", title, 16, top + 6, 185)
    button(caption, WIDTH - 151, top, 137, function() highlight(key) end)
    local box = CreateFrame("ScrollFrame", name, window, "UIPanelInputScrollFrameTemplate")
    box:SetPoint("TOPLEFT", window, "TOPLEFT", 21, -top - 39)
    box:SetSize(WIDTH - 42, height)
    box.maxLetters = 255
    box.hideCharCount = true
    -- The template reads its width on load, before Lua has sized the scroll frame.
    UIPanelInputScrollFrame_OnLoad(box)
    editors[key] = box.EditBox
    box.EditBox:HookScript("OnTextChanged", function(self, userInput)
        if userInput then profile()[key] = self:GetText() end
    end)
end

local function createWindow()
    window = CreateFrame("Frame", "TankServiceFrame", UIParent, "BackdropTemplate")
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
    window:SetBackdropColor(0.035, 0.052, 0.075, 0.98)
    window:SetBackdropBorderColor(0.29, 0.43, 0.51, 1)
    local close = CreateFrame("Button", nil, window, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", window, "TOPRIGHT", -2, -2)
    label("GameFontNormalLarge", "TankService", 16, 13, 175)
    label("GameFontHighlightSmall", "Dungeon profiles", 218, 17, 112)

    for i = 1, PROFILE_COUNT do
        local tab = button("", 14 + (i - 1) * 116, 43, 110, function() selectProfile(i) end)
        tab.marker = tab:CreateTexture(nil, "OVERLAY")
        tab.marker:SetPoint("BOTTOM", tab, "BOTTOM", 0, -2)
        tab.marker:SetSize(100, 2)
        tab.marker:SetColorTexture(0.35, 0.88, 0.94, 1)
        tabs[i] = tab
    end

    label("GameFontNormal", "Saved dungeons", 16, 87, WIDTH - 32)
    summary = label("GameFontHighlight", "", 16, 106, WIDTH - 32)
    summary:SetMaxLines(3)
    local area = CreateFrame("Frame", nil, window)
    area:SetPoint("TOPLEFT", window, "TOPLEFT", 14, -104)
    area:SetSize(WIDTH - 28, 48)
    area:EnableMouse(true)
    area:SetScript("OnEnter", function(self)
        if #profile().ids == 0 then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Saved dungeons")
        for _, id in ipairs(profile().ids) do GameTooltip:AddLine(TS.dungeonName(id), 1, 1, 1) end
        GameTooltip:Show()
    end)
    area:SetScript("OnLeave", function(self)
        if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    button("Save selection", 14, 158, 168, function() apply(TS.capture) end)
    button("Prepare as tank", 188, 158, 168, function() apply(TS.prepare) end)

    addEditor("text", "TankServiceTemplate", "Group Finder note", "Select note", 196, 44)
    label("GameFontNormalSmall", "WoW blocks pasting in Group Finder.", 16, 291, WIDTH - 32)
    addEditor("partyText", "TankServiceParty", "Party message", "Select message", 315, 66)
    label("GameFontHighlightSmall", "Edits save automatically. Copy with Ctrl+C.", 16, 437, WIDTH - 32)
    status = label("GameFontHighlight", "", 16, 463, WIDTH - 32)
    window:SetScript("OnHide", clearSelection)
end

local function show(index, action)
    if not window then createWindow() end
    window:Show()
    selectProfile(index)
    if action == "prepare" then
        apply(TS.prepare)
    elseif action == "text" or action == "partyText" then
        highlight(action)
    else
        local ok, form, reason = pcall(TS.openDungeons)
        if not ok then message("Open Group Finder and choose Dungeons.", true)
        elseif not form then message(reason, true) end
    end
    window:ClearAllPoints()
    if LFGParentFrame and LFGParentFrame:IsVisible() then
        window:SetPoint("TOPLEFT", LFGParentFrame, "TOPRIGHT", 45, -28)
    else
        window:SetPoint("CENTER", UIParent, "CENTER")
    end
end

local function init()
    if type(TankServiceDB) ~= "table" then TankServiceDB = {} end
    local db = TankServiceDB
    if type(db.profiles) ~= "table" then db.profiles = {} end
    for i = 1, PROFILE_COUNT do
        local p = db.profiles[i]
        if type(p) ~= "table" then p = {} end
        if type(p.ids) ~= "table" then p.ids = {} end
        if type(p.text) ~= "string" then
            p.text = i == 1 and "Tank LFG - greens & unneeded blues reserved." or ""
        end
        if type(p.partyText) ~= "string" then p.partyText = DEFAULT_PARTY end
        db.profiles[i] = p
    end
    if not db.profiles[db.selected] then db.selected = 1 end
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
