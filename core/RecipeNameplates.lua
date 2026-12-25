local _, TrainerSpells = ...
if C_NamePlate == nil or C_NamePlate.GetNamePlateForUnit == nil then return end
local DEFAULT_RECIPE_ICON = "Interface\\Icons\\INV_Scroll_03"
local ACTIVE_EVENTS = {
    "NAME_PLATE_UNIT_ADDED",
    "NAME_PLATE_UNIT_REMOVED",
    "SKILL_LINES_CHANGED",
    "LEARNED_SPELL_IN_SKILL_LINE",
    "LEARNED_SPELL_IN_TAB",
    "NEW_RECIPE_LEARNED",
    "TRADE_SKILL_SHOW",
    "TRADE_SKILL_UPDATE",
    "SPELLS_CHANGED",
}
local frame = CreateFrame("Frame")
local RN = {
    containers = setmetatable({}, {__mode = "k"}),
    units = {},
    visibleUnits = {},
    eventsRegistered = false,
    healthRegistered = false,
    byNpc = nil,
    indexFaction = nil,
    indexRace = nil,
    indexClass = nil,
    owned = {},
    ownedDirty = true,
    pending = false,
}

function RN.IsSecret(value)
    return issecretvalue ~= nil and issecretvalue(value) == true
end

function RN.Plain(func, unit)
    local ok, value = pcall(func, unit)
    if not ok or RN.IsSecret(value) then return nil end

    return value
end

function RN.IsEnabled()
    return TrainerSpells_Character ~= nil and TrainerSpells_Character.recipeNameplates == true
end

function RN.GetAnchorMode()
    local side = TrainerSpells_Character and TrainerSpells_Character.recipeNameplateAnchor
    if side == "LEFT" or side == "RIGHT" or side == "TOP" then return side end

    return "TOP"
end

function RN.GetOffsetX()
    return TrainerSpells_Character and tonumber(TrainerSpells_Character.recipeNameplateX) or 0
end

function RN.GetOffsetY()
    return TrainerSpells_Character and tonumber(TrainerSpells_Character.recipeNameplateY) or 0
end

function RN.GetSize()
    return TrainerSpells_Character and tonumber(TrainerSpells_Character.recipeNameplateSize) or 18
end

function RN.FactionMatches(faction, playerFaction)
    return not faction or faction == "Neutral" or not playerFaction or faction == playerFaction
end

function RN.RaceMatches(race, playerRace)
    if not race or not playerRace then return true end
    if type(race) ~= "table" then return race == playerRace end
    for _, token in ipairs(race) do
        if token == playerRace then return true end
    end

    return false
end

function RN.ClassMatches(classReq, playerClass)
    if TrainerSpells.ClassMatches then return TrainerSpells:ClassMatches(classReq, playerClass) end
    if not classReq or not playerClass then return true end
    if type(classReq) ~= "table" then return classReq == playerClass end
    for _, token in ipairs(classReq) do
        if token == playerClass then return true end
    end

    return false
end

function RN.AddRecipeLocations(byNpc, professionKey, spellID, data, playerFaction, playerClass)
    local seenNpc = {}
    for _, loc in ipairs(data.sourceLocations) do
        local npcID = type(loc) == "table" and not loc.worldDrop and loc.npcID or nil
        if npcID and not seenNpc[npcID] and RN.FactionMatches(loc.faction, playerFaction) and RN.ClassMatches(loc.class, playerClass) then
            seenNpc[npcID] = true
            local list = byNpc[npcID]
            if list == nil then
                list = {}
                byNpc[npcID] = list
            end

            table.insert(list, {
                spellID = spellID,
                profession = professionKey,
                icon = data.icon,
            })
        end
    end
end

function RN.BuildIndex()
    local playerFaction = TrainerSpells.GetPlayerFaction and TrainerSpells:GetPlayerFaction() or nil
    local playerRace = TrainerSpells.GetPlayerRace and TrainerSpells:GetPlayerRace() or nil
    local playerClass = TrainerSpells.GetPlayerClass and TrainerSpells:GetPlayerClass() or nil
    if RN.byNpc ~= nil and RN.indexFaction == playerFaction and RN.indexRace == playerRace and RN.indexClass == playerClass then return RN.byNpc end
    local byNpc = {}
    for professionKey, skillLevels in pairs(TrainerSpellsBuiltin_ProfessionRecipe or {}) do
        for _, recipes in pairs(skillLevels) do
            for spellID, data in pairs(recipes) do
                if type(data) == "table" and type(data.sourceLocations) == "table" and RN.FactionMatches(data.faction, playerFaction) and RN.RaceMatches(data.race, playerRace) and RN.ClassMatches(data.class, playerClass) then
                    RN.AddRecipeLocations(byNpc, professionKey, spellID, data, playerFaction, playerClass)
                end
            end
        end
    end

    RN.byNpc = byNpc
    RN.indexFaction = playerFaction
    RN.indexRace = playerRace
    RN.indexClass = playerClass

    return byNpc
end

function RN.RefreshOwnedProfessions()
    if not RN.ownedDirty then return end
    RN.ownedDirty = false
    wipe(RN.owned)
    if GetProfessions and GetProfessionInfo then
        local indices = {GetProfessions()}
        for slot = 1, 10 do
            local index = indices[slot]
            if index then
                local name, _, _, _, _, _, skillLineID = GetProfessionInfo(index)
                local key = TrainerSpells:GetProfessionKey(name, skillLineID)
                if key then RN.owned[key] = true end
            end
        end
    elseif GetNumSkillLines and GetSkillLineInfo then
        for index = 1, GetNumSkillLines() or 0 do
            local name, isHeader = GetSkillLineInfo(index)
            if not isHeader and name then
                local key = TrainerSpells:GetProfessionKey(name)
                if key then RN.owned[key] = true end
            end
        end
    end
end

function RN.GetSavedProfessions()
    return TrainerSpells.GetSavedCharacterProfessions and TrainerSpells:GetSavedCharacterProfessions() or nil
end

function RN.IsRecipeKnown(spellID, professionKey, savedProfessions)
    return TrainerSpells.IsRecipeKnown and TrainerSpells:IsRecipeKnown(spellID, professionKey, savedProfessions) or false
end

function RN.ResolveIcon(npcID)
    local index = RN.BuildIndex()
    local entries = index[npcID]
    if entries == nil then return nil end
    RN.RefreshOwnedProfessions()
    if next(RN.owned) == nil then return nil end
    local savedProfessions = RN.GetSavedProfessions()
    local matchCount = 0
    local singleEntry = nil
    for _, entry in ipairs(entries) do
        if RN.owned[entry.profession] and not RN.IsRecipeKnown(entry.spellID, entry.profession, savedProfessions) then
            matchCount = matchCount + 1
            if matchCount == 1 then
                singleEntry = entry
            else
                return DEFAULT_RECIPE_ICON
            end
        end
    end

    if matchCount == 0 then return nil end
    local icon = singleEntry.icon
    if not icon and singleEntry.spellID and TrainerSpells.GetSpellInfo then
        local _, _, spellIcon = TrainerSpells:GetSpellInfo(singleEntry.spellID)
        icon = spellIcon
    end

    return icon or DEFAULT_RECIPE_ICON
end

function RN.GetNpcID(unit)
    local guid = RN.Plain(UnitGUID, unit)
    if type(guid) ~= "string" then return nil end
    local unitType, _, _, _, _, npcID = strsplit("-", guid)
    if unitType ~= "Creature" and unitType ~= "Vehicle" then return nil end

    return tonumber(npcID)
end

function RN.GetContainer(plate)
    local container = RN.containers[plate]
    if container ~= nil then return container end
    container = CreateFrame("Frame", nil, plate)
    container:SetFrameStrata(plate:GetFrameStrata())
    container.icon = container:CreateTexture(nil, "OVERLAY")
    RN.containers[plate] = container

    return container
end

function RN.GetAnchor(plate, side)
    local unitFrame = plate.UnitFrame
    if unitFrame ~= nil and not unitFrame:IsForbidden() then
        local nameRegion = unitFrame.name or unitFrame.Name
        local barRegion = unitFrame.healthBar or unitFrame.HealthBarsContainer
        if side == "TOP" then
            if nameRegion ~= nil and not nameRegion:IsForbidden() and nameRegion:IsShown() then return nameRegion end
            if barRegion ~= nil and not barRegion:IsForbidden() and barRegion:IsShown() then return barRegion end

            return unitFrame
        end

        if barRegion ~= nil and not barRegion:IsForbidden() and barRegion:IsShown() then return barRegion end
        if nameRegion ~= nil and not nameRegion:IsForbidden() and nameRegion:IsShown() then return nameRegion end

        return unitFrame
    end

    return plate
end

function RN.Layout(container, plate, icon)
    local size = RN.GetSize()
    local side = RN.GetAnchorMode()
    local offsetX = RN.GetOffsetX()
    local offsetY = RN.GetOffsetY()
    container.icon:SetTexture(icon)
    container.icon:SetSize(size, size)
    container.icon:ClearAllPoints()
    container.icon:SetPoint("CENTER", container, "CENTER", 0, 0)
    container:SetSize(size, size)
    local anchor = RN.GetAnchor(plate, side)
    container:ClearAllPoints()
    if side == "RIGHT" then
        container:SetPoint("LEFT", anchor, "RIGHT", 2 + offsetX, offsetY)
    elseif side == "LEFT" then
        container:SetPoint("RIGHT", anchor, "LEFT", -2 + offsetX, offsetY)
    else
        container:SetPoint("BOTTOM", anchor, "TOP", offsetX, 2 + offsetY)
    end
end

function RN.SyncHealthEvent()
    local wantHealth = RN.eventsRegistered and next(RN.visibleUnits) ~= nil
    if wantHealth == RN.healthRegistered then return end
    RN.healthRegistered = wantHealth
    if wantHealth then
        pcall(frame.RegisterEvent, frame, "UNIT_HEALTH")
    else
        pcall(frame.UnregisterEvent, frame, "UNIT_HEALTH")
    end
end

function RN.ScanExistingNameplates()
    local found = false
    local empty = false
    if C_NamePlate.GetNamePlates then
        local ok, plates = pcall(C_NamePlate.GetNamePlates)
        if ok and type(plates) == "table" then
            if #plates == 0 then
                empty = true
            else
                for _, plate in ipairs(plates) do
                    if plate ~= nil and not plate:IsForbidden() then
                        local unit = plate.namePlateUnitToken
                        if not unit and plate.UnitFrame and not plate.UnitFrame:IsForbidden() then
                            unit = plate.UnitFrame.unit
                        end
                        if type(unit) == "string" and not RN.IsSecret(unit) then
                            RN.units[unit] = true
                            found = true
                        end
                    end
                end
            end
        end
    end

    if not found and not empty then
        for i = 1, 40 do
            local unit = "nameplate" .. i
            if C_NamePlate.GetNamePlateForUnit(unit) ~= nil then
                RN.units[unit] = true
            end
        end
    end
end

function RN.HideAll()
    for _, container in pairs(RN.containers) do
        container:Hide()
    end

    wipe(RN.units)
    wipe(RN.visibleUnits)
    RN.SyncHealthEvent()
end

function RN.SyncEvents()
    local enabled = RN.IsEnabled()
    if enabled == RN.eventsRegistered then return enabled end
    RN.eventsRegistered = enabled
    if enabled then
        for _, event in ipairs(ACTIVE_EVENTS) do
            pcall(frame.RegisterEvent, frame, event)
        end

        RN.ScanExistingNameplates()
    else
        frame:UnregisterAllEvents()
        pcall(frame.RegisterEvent, frame, "PLAYER_ENTERING_WORLD")
        RN.healthRegistered = false
        RN.HideAll()
    end

    return enabled
end

function RN.UpdateUnit(unit)
    local plate = C_NamePlate.GetNamePlateForUnit(unit)
    if plate == nil or plate:IsForbidden() then
        if RN.visibleUnits[unit] then
            RN.visibleUnits[unit] = nil
            RN.SyncHealthEvent()
        end

        return
    end
    local icon = nil
    if RN.IsEnabled() and RN.Plain(UnitIsPlayer, unit) == false and not RN.Plain(UnitIsDead, unit) then
        local npcID = RN.GetNpcID(unit)
        if npcID ~= nil then icon = RN.ResolveIcon(npcID) end
    end

    local container = RN.containers[plate]
    if icon == nil then
        if container ~= nil then container:Hide() end
        if RN.visibleUnits[unit] then
            RN.visibleUnits[unit] = nil
            RN.SyncHealthEvent()
        end

        return
    end

    container = RN.GetContainer(plate)
    RN.Layout(container, plate, icon)
    container:Show()
    if not RN.visibleUnits[unit] then
        RN.visibleUnits[unit] = true
        RN.SyncHealthEvent()
    end
end

function RN.HideUnit(unit)
    local plate = C_NamePlate.GetNamePlateForUnit(unit)
    local container = plate and RN.containers[plate]
    if container ~= nil then container:Hide() end
    if RN.visibleUnits[unit] then
        RN.visibleUnits[unit] = nil
        RN.SyncHealthEvent()
    end
end

function RN.UpdateAll()
    RN.pending = false
    if not RN.IsEnabled() then return end
    for unit in pairs(RN.units) do
        RN.UpdateUnit(unit)
    end
end

function RN.ScheduleUpdate()
    if RN.pending then return end
    if C_Timer and C_Timer.After then
        RN.pending = true
        C_Timer.After(0.2, RN.UpdateAll)
    else
        RN.UpdateAll()
    end
end

function TrainerSpells:RefreshRecipeNameplates()
    if not RN.SyncEvents() then return end
    RN.ownedDirty = true
    RN.ScheduleUpdate()
end

pcall(frame.RegisterEvent, frame, "PLAYER_ENTERING_WORLD")

frame:SetScript("OnEvent", function(_, event, unit)
    if event == "NAME_PLATE_UNIT_ADDED" then
        RN.units[unit] = true
        RN.UpdateUnit(unit)
    elseif event == "NAME_PLATE_UNIT_REMOVED" then
        RN.units[unit] = nil
        RN.HideUnit(unit)
    elseif event == "UNIT_HEALTH" then
        if RN.visibleUnits[unit] and RN.Plain(UnitIsDead, unit) then RN.HideUnit(unit) end
    else
        TrainerSpells:RefreshRecipeNameplates()
    end
end)
