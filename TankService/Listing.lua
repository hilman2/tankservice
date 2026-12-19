local _, TS = ...
local DUNGEONS = 2

local function canPrepare()
    if InCombatLockdown() then
        return nil, "Open Group Finder after combat. You can still copy your messages."
    end
    if IsInGroup() then
        return nil, "You're already in a group. Use Select message to copy your loot terms."
    end
    if C_LFGList.HasActiveEntryInfo() then
        return nil, "You're already listed. Remove your listing in Group Finder before preparing another one."
    end
    if not C_LFGInfo.CanPlayerUsePremadeGroup() then
        return nil, "Group Finder is currently unavailable for this character."
    end
    return true
end

function TS.openDungeons()
    local allowed, reason = canPrepare()
    if not allowed then return nil, reason end

    if not LFGListingFrame then GroupFinderVanillaStyle_LoadUI() end
    if not LFGListingFrame or not LFGVanilla_ShowFrame then
        return nil, "Open Group Finder and choose Dungeons."
    end
    if not LFGListingFrame:IsVisible() then LFGVanilla_ShowFrame(1) end
    local form = LFGListingFrame
    if not form:IsVisible() then return nil, "Couldn't open Group Finder." end

    -- Changing the category resets Blizzard's draft, including the activity selection.
    local category = form:GetCategorySelection()
    if category and category ~= DUNGEONS then
        return nil, "Another category is open. Switch to Dungeons in Group Finder."
    end
    if not category then
        local available = LFGUtil_GetFilteredActivities(DUNGEONS)
        if not available or #available == 0 then
            return nil, "No dungeons available. Check the level filter and try again."
        end
        form:SetCategorySelection(DUNGEONS)
    end
    if not form.ActivityView:IsVisible() then return nil, "Open the dungeon list in Group Finder." end
    return form
end

local function tooMany(ids)
    return #ids > Constants.LFGConstsExposed.GROUP_FINDER_MAX_ACTIVITY_CAPACITY
end

function TS.capture(profile)
    local form, reason = TS.openDungeons()
    if not form then return nil, reason end

    local ids = {}
    for id, checked in pairs(form.activities) do
        if checked then ids[#ids + 1] = id end
    end
    if #ids == 0 then return nil, "Select at least one dungeon in Group Finder." end
    if tooMany(ids) then return nil, "Too many dungeons for a single listing. Select fewer and try again." end

    table.sort(ids)
    profile.ids = ids
    profile.playstyle = form.ActivityView.generalPlaystyle
    return true, "Selection saved. Click Prepare as tank to apply this profile."
end

function TS.dungeonName(id)
    -- Copying a template must work before the activity catalog has loaded.
    local ok, info = pcall(C_LFGList.GetActivityInfoTable, id)
    if ok and info and info.fullName and info.fullName ~= "" then return info.fullName end
    return "Dungeon " .. id
end

function TS.prepare(profile)
    local form, reason = TS.openDungeons()
    if not form then return nil, reason end
    local ids = profile.ids
    if #ids == 0 then return nil, "Select your dungeons and save the selection first." end
    if tooMany(ids) then return nil, "Save a smaller selection of dungeons." end

    -- The level filter can change between runs. Never apply only part of a profile.
    for _, id in ipairs(ids) do
        if form.activities[id] == nil then
            return nil, TS.dungeonName(id) .. " is unavailable. Check the level filter in Group Finder."
        end
    end

    if not C_LFGListRoles.SetRoles({ tank = true, healer = false, dps = false }, false) then
        return nil, "WoW declined the tank role. Check your role in Group Finder."
    end
    form:LoadSoloRoles()
    form:SetAllActivities(false, true)
    for _, id in ipairs(ids) do form:SetActivity(id, true, false, true) end

    local view = form.ActivityView
    if profile.playstyle and view.PlayStyleDropdown then
        LFGListingActivityView_OnPlayStyleSelectedInternal(view, profile.playstyle)
        view.PlayStyleDropdown:GenerateMenu()
    end
    LFGListingActivityView_UpdateActivities(view)
    form:UpdatePostButtonEnableState()

    -- Blizzard protects both the comment and the final post. Leave them to the player.
    if not C_LFGList.IsPlayerAuthenticatedForLFG(DUNGEONS) then
        return true, "Selection ready. WoW has disabled listing comments for your account."
    end
    if view.PlayStyleDropdown and not view.generalPlaystyle then
        return true, "Choose a playstyle, type your note and confirm in Group Finder."
    end
    return true, "Tank role and dungeons ready. Type your note and confirm in Group Finder."
end
