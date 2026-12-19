local _, TS = ...

local function position(button)
    local angle = TankServiceDB.minimapAngle or math.rad(215)
    local x = math.cos(angle) * (Minimap:GetWidth() / 2 + 5)
    local y = math.sin(angle) * (Minimap:GetHeight() / 2 + 5)
    button:ClearAllPoints()
    button:SetPoint("CENTER", Minimap, "CENTER", x, y)
end

local function drag(button)
    local x, y = GetCursorPosition()
    local cx, cy = Minimap:GetCenter()
    local scale = Minimap:GetEffectiveScale()
    if not cx then return end
    TankServiceDB.minimapAngle = math.atan2(y / scale - cy, x / scale - cx)
    position(button)
end

local function createButton()
    if not Minimap then return end
    if type(TankServiceDB) ~= "table" then TankServiceDB = {} end
    local button = CreateFrame("Button", "TankServiceMinimapButton", Minimap)
    button:SetSize(32, 32)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel(Minimap:GetFrameLevel() + 10)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:RegisterForDrag("LeftButton")
    button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    local icon = TS.place(button:CreateTexture(nil, "ARTWORK"), button, 5, 5, 22, 22)
    icon:SetTexture(TS.icon)
    local border = TS.place(button:CreateTexture(nil, "OVERLAY"), button, 0, 0, 54, 54)
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    position(button)
    button:SetScript("OnClick", function(_, key)
        GameTooltip:Hide()
        SlashCmdList.TANKSERVICE(key == "RightButton" and "party" or "")
    end)
    button:SetScript("OnDragStart", function(self)
        GameTooltip:Hide()
        self:SetScript("OnUpdate", drag)
    end)
    button:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText("TankService")
        GameTooltip:AddLine("Left-click to open dungeon profiles.", 1, 1, 1)
        GameTooltip:AddLine("Right-click to select your party message.", 1, 1, 1)
        GameTooltip:AddLine("Drag to move around the minimap.", 0.65, 0.8, 0.85)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", createButton)
