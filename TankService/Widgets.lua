local _, TS = ...

TS.icon = "Interface\\Icons\\Ability_Warrior_DefensiveStance"

function TS.place(widget, parent, x, y, width, height)
    widget:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
    widget:SetSize(width, height)
    return widget
end

function TS.rect(parent, x, y, width, height, r, g, b, alpha)
    local fill = parent:CreateTexture(nil, "BACKGROUND")
    TS.place(fill, parent, x, y, width, height)
    fill:SetColorTexture(r, g, b, alpha or 1)
    return fill
end

function TS.label(parent, font, text, x, y, width, height, align)
    local fs = parent:CreateFontString(nil, "OVERLAY", font)
    TS.place(fs, parent, x, y, width, height)
    fs:SetJustifyH(align or "LEFT")
    fs:SetText(text)
    return fs
end

function TS.panel(parent, x, y, width, height)
    local panel = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    TS.place(panel, parent, x, y, width, height)
    panel:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1,
    })
    panel:SetBackdropColor(0.062, 0.091, 0.12, 1)
    panel:SetBackdropBorderColor(0.18, 0.25, 0.29, 1)
    return panel
end

function TS.button(parent, text, x, y, width, height, click, primary)
    local b = TS.place(CreateFrame("Button", nil, parent), parent, x, y, width, height)
    local caption = TS.label(b, "GameFontHighlight", text, 4, 0, width - 8, height, "CENTER")
    caption:SetMaxLines(1)
    b:SetFontString(caption)
    b:SetNormalFontObject(GameFontHighlight)
    b:SetHighlightFontObject(GameFontNormal)
    b:SetText(text)
    b:SetScript("OnClick", click)
    b:SetHighlightTexture("Interface\\Buttons\\UI-Listbox-Highlight2", "ADD")
    b:GetHighlightTexture():SetAlpha(0.3)
    local fill = TS.rect(b, 0, 0, width, height, 0.12, 0.17, 0.21)
    local marker = TS.rect(b, 0, height - 2, width, 2, 0.24, 0.82, 0.8)
    function b.SetActive(_, active)
        marker:SetShown(active)
        if active then fill:SetColorTexture(0.08, 0.29, 0.32, 1)
        else fill:SetColorTexture(0.12, 0.17, 0.21, 1) end
    end
    b:SetActive(primary or false)
    if primary then
        fill:SetColorTexture(0.05, 0.36, 0.37, 1)
        b:SetNormalFontObject(GameFontHighlightLarge)
    end
    return b
end

function TS.input(parent, name, x, y, width, limit, placeholder)
    local field = TS.panel(parent, x, y, width, 28)
    field:SetBackdropColor(0.025, 0.043, 0.062, 1)
    local input = CreateFrame("EditBox", name, field)
    TS.place(input, field, 8, 0, width - 16, 28)
    input:SetAutoFocus(false)
    input:SetFontObject(GameFontHighlight)
    input:SetMaxLetters(limit)
    local hint = TS.label(field, "GameFontDisable", placeholder, 8, 0, width - 16, 28)
    input:SetScript("OnEscapePressed", input.ClearFocus)
    input:SetScript("OnEnterPressed", input.ClearFocus)
    input:SetScript("OnTextChanged", function(self) hint:SetShown(self:GetText() == "") end)
    return input
end
