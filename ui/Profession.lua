local _, TrainerSpells = ...
local classFrame = TrainerSpells.ClassFrame
local function GetCurrentProfessionSkill(professionName)
    if ProfessionsFrame then
        local professionInfo = ProfessionsFrame.GetProfessionInfo and ProfessionsFrame:GetProfessionInfo() or ProfessionsFrame.professionInfo
        if type(professionInfo) == "table" and professionInfo.skillLevel then return professionInfo.skillLevel end
    end

    if not GetNumSkillLines or not GetSkillLineInfo or not professionName then return 0 end
    for i = 1, GetNumSkillLines() do
        local skillName, isHeader, _, skillRank = GetSkillLineInfo(i)
        if not isHeader and skillName == professionName then return skillRank or 0 end
    end
    return 0
end

local professionFrame = CreateFrame("Frame", "TrainerSpellsProfessionFrame", UIParent)
professionFrame:SetSize(420, 480)
professionFrame:SetFrameStrata("HIGH")
professionFrame:SetFrameLevel(500)
professionFrame:EnableMouse(true)
professionFrame:EnableMouseWheel(true)
professionFrame:SetScript("OnMouseWheel", function() end)
if professionFrame.SetPropagateMouseClicks then professionFrame:SetPropagateMouseClicks(false) end
if professionFrame.SetPropagateMouseMotion then professionFrame:SetPropagateMouseMotion(false) end
professionFrame:Hide()
local professionSearchBox = CreateFrame("EditBox", "TrainerSpellsProfessionSearchBox", professionFrame, "SearchBoxTemplate")
professionSearchBox:SetPoint("TOPLEFT", professionFrame, "TOPLEFT", 8, -24)
professionSearchBox:SetPoint("TOPRIGHT", professionFrame, "TOPRIGHT", -8, -24)
professionSearchBox:SetHeight(20)
professionSearchBox:SetAutoFocus(false)
professionSearchBox:SetScript("OnTextChanged", function(self)
    if SearchBoxTemplate_OnTextChanged then SearchBoxTemplate_OnTextChanged(self) end
    TrainerSpells_ProfessionSearchText = self:GetText() or ""
    TrainerSpells_ProfessionRefresh()
end)

TrainerSpells.ProfessionRowHeight = (TrainerSpells_Character and TrainerSpells_Character.professionRowHeight) or 16
TrainerSpells.ProfessionRowHeight = math.max(TrainerSpells.MinRowHeight, math.min(TrainerSpells.MaxRowHeight, TrainerSpells.ProfessionRowHeight))
local professionRowHeightSlider = CreateFrame("Slider", "TrainerSpellsProfessionRowHeightSlider", professionFrame, "MinimalSliderWithSteppersTemplate")
TrainerSpells.ProfessionRowHeightSlider = professionRowHeightSlider
professionRowHeightSlider:SetPoint("TOPLEFT", professionSearchBox, "BOTTOMLEFT", -8, -9)
professionRowHeightSlider:SetPoint("TOPRIGHT", professionSearchBox, "BOTTOMRIGHT", -24, -14)
professionRowHeightSlider:SetScale(0.75)
professionRowHeightSlider:SetHeight(10)
professionRowHeightSlider:Init(TrainerSpells.ProfessionRowHeight, TrainerSpells.MinRowHeight, TrainerSpells.MaxRowHeight, TrainerSpells.MaxRowHeight - TrainerSpells.MinRowHeight, {
    [MinimalSliderWithSteppersMixin.Label.Right] = CreateMinimalSliderFormatter(MinimalSliderWithSteppersMixin.Label.Right, function(value) return WHITE_FONT_COLOR:WrapTextInColorCode(tostring(math.floor(value + 0.5))) end)
})

if professionRowHeightSlider.MinText then professionRowHeightSlider.MinText:Hide() end
if professionRowHeightSlider.MaxText then professionRowHeightSlider.MaxText:Hide() end
local professionScrollBox = CreateFrame("Frame", "TrainerSpellsProfessionScrollBox", professionFrame, "WowScrollBoxList")
professionScrollBox.tsScrollTarget = professionScrollBox.ScrollTarget
professionScrollBox.ScrollTarget = nil
function professionScrollBox:GetScrollTarget() return self.tsScrollTarget end
professionScrollBox:SetPoint("TOPLEFT", professionFrame, "TOPLEFT", 8, -4)
professionScrollBox:SetPoint("BOTTOMRIGHT", professionFrame, "BOTTOMRIGHT", -26, 12)
professionScrollBox.tsLightBackground = true
local professionListBg = professionFrame:CreateTexture("TrainerSpellsProfessionBackground", "BACKGROUND")
local function SetProfessionListBgTexture()
    if not TrainerSpells:ApplyPageTexture(professionListBg) then professionListBg:SetColorTexture(0, 0, 0, 1) end
end
local professionScrollBar = CreateFrame("EventFrame", "TrainerSpellsProfessionScrollBar", professionFrame, "MinimalScrollBar")
professionScrollBar:SetPoint("TOPLEFT", professionScrollBox, "TOPRIGHT", 4, -2)
professionScrollBar:SetPoint("BOTTOMLEFT", professionScrollBox, "BOTTOMRIGHT", 4, 2)
local professionScrollView = CreateScrollBoxListLinearView()
function professionScrollView:RefreshSmartNav() end
professionScrollView:SetElementExtentCalculator(function(_, elementData)
    if elementData.isHeader then return TrainerSpells.HeaderHeight + TrainerSpells.HeaderExtraGap end
    return TrainerSpells.ProfessionRowHeight
end)

professionScrollView:SetPadding(0, 0, 0, 0, TrainerSpells.RowSpacing)
professionScrollView:SetElementInitializer("Frame", function(rowFrame, elementData)
    TrainerSpells:InitScrollRow(rowFrame, elementData, TrainerSpells.ProfessionRowHeight)
    TrainerSpells:ApplyRowStripe(rowFrame, elementData)
    TrainerSpells:ApplyRowInteraction(rowFrame)
    TrainerSpells:PrepareGamepadNavigation(rowFrame)
end)
ScrollUtil.InitScrollBoxListWithScrollBar(professionScrollBox, professionScrollBar, professionScrollView)
professionRowHeightSlider:RegisterCallback(MinimalSliderWithSteppersMixin.Event.OnValueChanged, function(_, value)
    value = math.floor(value + 0.5)
    if value == TrainerSpells.ProfessionRowHeight then return end
    TrainerSpells.ProfessionRowHeight = value
    if TrainerSpells_Character then TrainerSpells_Character.professionRowHeight = TrainerSpells.ProfessionRowHeight end
    TrainerSpells_ProfessionRefresh()
end)

local function GetOpenProfession()
    if GetTradeSkillLine then
        local skillLineName = GetTradeSkillLine()
        if skillLineName and skillLineName ~= "" then return TrainerSpells:GetProfessionKey(skillLineName), skillLineName end
    end

    local professionInfo = ProfessionsFrame and (ProfessionsFrame.GetProfessionInfo and ProfessionsFrame:GetProfessionInfo() or ProfessionsFrame.professionInfo)
    if not professionInfo and C_TradeSkillUI and C_TradeSkillUI.GetBaseProfessionInfo then professionInfo = C_TradeSkillUI.GetBaseProfessionInfo() end
    if type(professionInfo) ~= "table" then return nil, nil end
    local professionName = professionInfo.parentProfessionName
    local professionKey = TrainerSpells:GetProfessionKey(nil, professionInfo.parentProfessionID)
        or TrainerSpells:GetProfessionKey(professionName, professionInfo.professionID)
    if professionKey then return professionKey, professionName or professionInfo.professionName or professionInfo.name end
    professionName = professionInfo.professionName
    professionKey = professionName and TrainerSpells:GetProfessionKey(professionName)
    if professionKey then return professionKey, professionName end
    professionName = professionInfo.name
    professionKey = professionName and TrainerSpells:GetProfessionKey(professionName)
    if professionKey then return professionKey, professionName end
    return nil, professionInfo.parentProfessionName or professionInfo.professionName or professionInfo.name
end

local PROFESSION_VIEW_SKILL = "skill"
local PROFESSION_VIEW_RECIPES = "recipes"
local PROFESSION_VIEW_TRAINERS = "trainers"
local PROFESSION_SUB_VIEWS = {
    {mode = PROFESSION_VIEW_SKILL, icon = "Interface\\Icons\\INV_Misc_Book_09", title = "LID_PROFESSION_FROMTRAINER", desc = "LID_PROFESSION_FROMTRAINER_DESC"},
    {mode = PROFESSION_VIEW_RECIPES, icon = "Interface\\Icons\\INV_Scroll_03", title = "LID_PROFESSION_OTHERRECIPES", desc = "LID_PROFESSION_OTHERRECIPES_DESC"},
    {mode = PROFESSION_VIEW_TRAINERS, icon = 134269, title = "LID_PROFESSION_FINDTRAINER", desc = "LID_PROFESSION_FINDTRAINER_DESC"},
}
local PROFESSION_ALL_VIEWS = PROFESSION_SUB_VIEWS
PROFESSION_SUB_VIEWS = TrainerSpells:FilterTabViews(PROFESSION_ALL_VIEWS, "profession_")
local professionViewMode = PROFESSION_SUB_VIEWS[1] and PROFESSION_SUB_VIEWS[1].mode or PROFESSION_VIEW_SKILL
local function IsProfessionViewEnabled(mode)
    return TrainerSpells:IsTabEnabled("profession_" .. mode)
end
function TrainerSpells:IsProfessionRecipeViewActive()
    return professionViewMode == PROFESSION_VIEW_RECIPES
end

local function MarkProfessionEntries(groups, professionKey, isRecipe)
    for _, groupName in ipairs({"available", "soon", "higher", "missingTalents", "ignored", "known"}) do
        for _, entry in ipairs(groups[groupName]) do
            entry.professionKey = professionKey
            entry.isProfessionRecipe = isRecipe
        end
    end
end

local professionPicker = {}
function professionPicker.GetOwned()
    local owned = {}
    if not GetProfessions or not GetProfessionInfo then return owned end
    local professionIndices = {GetProfessions()}
    for slot = 1, 10 do
        local professionIndex = professionIndices[slot]
        if professionIndex then
            local professionName, icon, rank, maxRank, _, _, skillLineID = GetProfessionInfo(professionIndex)
            local professionKey = TrainerSpells:GetProfessionKey(professionName, skillLineID)
            if professionKey then table.insert(owned, {key = professionKey, name = professionName, icon = icon, rank = rank or 0, maxRank = maxRank or 0, owned = true}) end
        end
    end
    return owned
end

function professionPicker.GetSources()
    return {TrainerSpells_ProfessionData, TrainerSpells_RecipeData, TrainerSpellsProfessionTrainers, TrainerSpells.GatheringData}
end

function professionPicker.HasData(professionKey)
    for _, source in ipairs(professionPicker.GetSources()) do
        local data = source and source[professionKey]
        if type(data) == "table" and next(data) then return true end
    end
    return false
end

function professionPicker.GetLists()
    local owned = {}
    local seen = {}
    for _, info in ipairs(professionPicker.GetOwned()) do
        seen[info.key] = true
        if professionPicker.HasData(info.key) then table.insert(owned, info) end
    end

    local others = {}
    for _, source in ipairs(professionPicker.GetSources()) do
        for professionKey in pairs(source or {}) do
            local professionName = TrainerSpells:GetProfessionName(professionKey)
            if professionName and not seen[professionKey] and professionPicker.HasData(professionKey) then
                seen[professionKey] = true
                table.insert(others, {key = professionKey, name = professionName, icon = TrainerSpells:GetProfessionIcon(professionKey), rank = 0, maxRank = 0})
            end
        end
    end

    table.sort(others, function(a, b) return a.name < b.name end)
    return owned, others
end

function professionPicker.GetInfo(professionKey)
    for _, info in ipairs(professionPicker.GetOwned()) do
        if info.key == professionKey then return info end
    end
    return {key = professionKey, name = TrainerSpells:GetProfessionName(professionKey) or professionKey, icon = TrainerSpells:GetProfessionIcon(professionKey), rank = 0, maxRank = 0}
end

function professionPicker.MoveLearnedRanks(groups, professionKey)
    local info = professionPicker.GetInfo(professionKey)
    if not info.owned or not info.name or info.maxRank <= 0 then return end
    for _, groupName in ipairs({"available", "soon", "higher"}) do
        local list = groups[groupName]
        for index = #list, 1, -1 do
            local entry = list[index]
            local rankCap = entry.level <= 1 and 75 or entry.level + 100
            if entry.name == info.name and rankCap <= info.maxRank then
                table.remove(list, index)
                table.insert(groups.known, entry)
            end
        end
    end
end

function professionPicker.GetLabel(info)
    local icon = info.icon and ("|T" .. info.icon .. ":16:16|t ") or ""
    if info.owned then return icon .. info.name .. "  |cffaaaaaa" .. info.rank .. "/" .. info.maxRank .. "|r" end
    return icon .. "|cff9d9d9d" .. info.name .. "|r"
end

function professionPicker.GetActive()
    if not professionPicker.dropdown or not professionPicker.key then
        local professionKey, skillLineName = GetOpenProfession()
        return professionKey, skillLineName, GetCurrentProfessionSkill(skillLineName)
    end

    local info = professionPicker.GetInfo(professionPicker.key)
    return info.key, info.name, info.rank
end

function professionPicker.UpdateWidth(dropdown, measure)
    dropdown = dropdown or professionPicker.dropdown
    measure = measure or professionPicker.measure
    if not dropdown or not measure or not dropdown.Text then return end
    local font, size, flags = dropdown.Text:GetFont()
    if not font then return end
    measure:SetFont(font, size, flags)
    local widest = 0
    for _, group in ipairs({professionPicker.GetLists()}) do
        for _, info in ipairs(group) do
            measure:SetText(professionPicker.GetLabel(info))
            widest = math.max(widest, measure:GetUnboundedStringWidth())
        end
    end

    dropdown:SetWidth(math.max(180, math.ceil(widest) + 50))
end

function professionPicker.UpdateText()
    if professionPicker.dropdown and professionPicker.key then
        local label = professionPicker.GetLabel(professionPicker.GetInfo(professionPicker.key))
        professionPicker.dropdown:SetText(label)
    end
    professionPicker.UpdateWidth()
    professionPicker.UpdateHeader()
end

function professionPicker.GetNativeHeader()
    if not ProfessionsFrame or not ProfessionsFrame.GetTitleText or not ProfessionsFrame.GetPortrait then return nil, nil end
    return ProfessionsFrame:GetTitleText(), ProfessionsFrame:GetPortrait()
end

function professionPicker.SetHeaderActive(active)
    local nativeTitle, nativePortrait = professionPicker.GetNativeHeader()
    if not nativeTitle or not nativePortrait then return end
    local header = professionPicker.header
    if not header then
        if not active then return end
        local titleContainer = ProfessionsFrame.TitleContainer
        local portraitContainer = ProfessionsFrame.PortraitContainer
        header = TrainerSpells.CreateDetachedFrame("Frame", ProfessionsFrame)
        header:SetAllPoints(ProfessionsFrame)
        header:SetFrameLevel((titleContainer or ProfessionsFrame):GetFrameLevel() + 5)
        header.portraitFrame = TrainerSpells.CreateDetachedFrame("Frame", ProfessionsFrame)
        header.portraitFrame:SetAllPoints(nativePortrait)
        header.portraitFrame:SetFrameLevel((portraitContainer or ProfessionsFrame):GetFrameLevel() + 1)
        header.portrait = header.portraitFrame:CreateTexture(nil, "ARTWORK")
        header.portrait:SetAllPoints(header.portraitFrame)
        header.portraitMask = header.portraitFrame:CreateMaskTexture()
        header.portraitMask:SetPoint("TOPLEFT", header.portrait, "TOPLEFT", 2, 0)
        header.portraitMask:SetPoint("BOTTOMRIGHT", header.portrait, "BOTTOMRIGHT", -2, 4)
        header.portraitMask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        header.portrait:AddMaskTexture(header.portraitMask)
        header.title = header:CreateFontString(nil, "OVERLAY")
        header.title:SetFontObject(nativeTitle:GetFontObject() or GameFontNormal)
        header.title:SetWordWrap(false)
        if titleContainer then
            header.title:SetPoint("TOPLEFT", titleContainer, "TOPLEFT", 0, -5)
            header.title:SetPoint("TOPRIGHT", titleContainer, "TOPRIGHT", 0, -5)
        else
            header.title:SetPoint("TOPLEFT", ProfessionsFrame, "TOPLEFT", 58, -6)
            header.title:SetPoint("TOPRIGHT", ProfessionsFrame, "TOPRIGHT", -24, -6)
        end
        professionPicker.header = header
    end

    professionPicker.headerActive = active
    nativeTitle:SetAlpha(active and 0 or 1)
    nativePortrait:SetAlpha(active and 0 or 1)
    header:SetShown(active)
    header.portraitFrame:SetShown(active)
    if active then professionPicker.UpdateHeader() end
end

function professionPicker.UpdateHeader()
    local header = professionPicker.header
    if not header or not professionPicker.headerActive or not professionPicker.key then return end
    local info = professionPicker.GetInfo(professionPicker.key)
    header.title:SetText(TRADE_SKILL_TITLE and TRADE_SKILL_TITLE:format(info.name) or info.name)
    header.portrait:SetTexture(info.icon or TrainerSpells:GetProfessionIcon(info.key))
end

function professionPicker.Reset()
    local openKey = GetOpenProfession()
    local owned = professionPicker.GetLists()
    professionPicker.key = openKey or (owned[1] and owned[1].key)
    professionPicker.UpdateText()
end

function professionPicker.Select(professionKey)
    professionPicker.key = professionKey
    TrainerSpells_ProfessionRefresh()
end

function professionPicker.Create()
    if professionPicker.dropdown or not (MenuUtil and MenuUtil.CreateRootMenuDescription) then return end
    local dropdown = CreateFrame("DropdownButton", "TrainerSpellsProfessionPicker", nil, "WowStyle1DropdownTemplate")
    dropdown:SetParent(professionFrame)
    dropdown:SetSize(180, 26)
    professionPicker.menuGenerator = function(_, rootDescription)
        for groupIndex, group in ipairs({professionPicker.GetLists()}) do
            if #group > 0 then
                rootDescription:CreateTitle(TrainerSpells:Trans(groupIndex == 1 and "LID_YOURPROFESSIONS" or "LID_OTHERPROFESSIONS"))
                for _, info in ipairs(group) do
                    local professionKey = info.key
                    rootDescription:CreateRadio(professionPicker.GetLabel(info), function() return professionPicker.key == professionKey end, function() professionPicker.Select(professionKey) end)
                end
            end
        end
    end

    dropdown:SetupMenu(professionPicker.menuGenerator)
    professionPicker.dropdown = dropdown
    professionPicker.measure = dropdown:CreateFontString(nil, "ARTWORK")
    professionPicker.measure:SetPoint("TOPLEFT")
    professionPicker.measure:SetAlpha(0)
end

function professionPicker.SelectNext()
    local owned, others = professionPicker.GetLists()
    local keys = {}
    for _, info in ipairs(owned) do table.insert(keys, info.key) end
    for _, info in ipairs(others) do table.insert(keys, info.key) end
    if #keys == 0 then return end
    local current = professionPicker.GetActive()
    local nextIndex = 1
    for index, key in ipairs(keys) do
        if key == current then nextIndex = index % #keys + 1 end
    end

    professionPicker.Select(keys[nextIndex])
end

function professionPicker.ApplyInputMode()
    local dropdown = professionPicker.dropdown
    if not dropdown then return end
    dropdown:Show()
    if TrainerSpells.IsGamepadNavActive() then
        dropdown:ClearMenuState()
        dropdown:SetScript("OnMouseDown", professionPicker.SelectNext)
    else
        dropdown:SetScript("OnMouseDown", nil)
        dropdown:SetupMenu(professionPicker.menuGenerator)
    end

    professionPicker.UpdateText()
end

function professionPicker.GetRankRange(rank)
    return rank == 1 and 1 or rank * 75 - 100, rank * 75
end

function professionPicker.GetRankTrainers(trainers, minRank, exactRank)
    local result = {}
    for _, trainer in ipairs(trainers) do
        if (exactRank and trainer.rank == exactRank) or (not exactRank and trainer.rank >= minRank) then table.insert(result, trainer) end
    end
    return result
end

function professionPicker.GetNearestTrainer(trainers, rank)
    return TrainerSpells.TrainerLocations.FindNearest(TrainerSpells:GetTrainerLocationEntries(professionPicker.GetRankTrainers(trainers, rank), "", true))
end

function professionPicker.AddTrainerItems(items, professionKey, trainers, searchText, currentSkill)
    local maxRank = 0
    for _, trainer in ipairs(trainers) do maxRank = math.max(maxRank, trainer.rank or 1) end
    local professionIcon = TrainerSpells:GetProfessionIcon(professionKey)
    local hideLower = TrainerSpells:ShouldHideLowerProfessionTrainers()
    local skill = tonumber(currentSkill) or 0
    for rank = 1, maxRank do
        local minSkill, maxSkill = professionPicker.GetRankRange(rank)
        local entries = (not hideLower or skill <= maxSkill) and TrainerSpells:GetTrainerLocationEntries(professionPicker.GetRankTrainers(trainers, rank, rank), searchText) or nil
        if entries and #entries > 0 then
            local rankName = TrainerSpells:Trans("LID_PROFRANK_" .. rank)
            local groupPrefix = "profession_trainer_" .. professionKey .. "_rank" .. rank .. "_"
            TrainerSpells:AddHeaderItem(items, TrainerSpells:Trans("LID_PROFTRAINER_RANKHEADER"):format(rankName, minSkill, maxSkill), "|cffffd100", nil, groupPrefix .. "group")
            if not TrainerSpells:IsGroupCollapsed(groupPrefix .. "group") then
                table.insert(items, {isNearestTrainer = true, rowDepth = 1, rank = rank, rankName = rankName, icon = professionIcon, nearest = professionPicker.GetNearestTrainer(trainers, rank), findNearest = function() return professionPicker.GetNearestTrainer(trainers, rank) end})
                for _, entry in ipairs(entries) do
                    if not entry.displayID then entry.icon = professionIcon end
                end
                TrainerSpells:AddTrainerLocationItems(items, entries, groupPrefix, 1)
            end
        end
    end
    professionPicker.AddSpecTrainerItems(items, professionKey, searchText, professionIcon)
end

function professionPicker.GetSpecName(spec)
    for _, spellID in ipairs(spec.spells) do
        local spellInfo = C_Spell.GetSpellInfo(spellID)
        if spellInfo and spellInfo.name and spellInfo.name ~= "" then return spellInfo.name end
    end
    return spec.name
end

function professionPicker.AddSpecTrainerItems(items, professionKey, searchText, professionIcon)
    local specs = TrainerSpellsProfessionSpecTrainers and TrainerSpellsProfessionSpecTrainers[professionKey]
    if not specs then return end
    for _, spec in ipairs(specs) do
        local entries = TrainerSpells:GetTrainerLocationEntries(spec.trainers, searchText)
        if #entries > 0 then
            local specName = professionPicker.GetSpecName(spec)
            local groupPrefix = "profession_trainer_" .. professionKey .. "_spec" .. spec.spells[1] .. "_"
            TrainerSpells:AddHeaderItem(items, TrainerSpells:Trans("LID_PROFTRAINER_SPECHEADER"):format(specName), "|cffff8000", nil, groupPrefix .. "group")
            if not TrainerSpells:IsGroupCollapsed(groupPrefix .. "group") then
                local function FindNearest()
                    return TrainerSpells.TrainerLocations.FindNearest(TrainerSpells:GetTrainerLocationEntries(spec.trainers, "", true))
                end
                table.insert(items, {isNearestTrainer = true, rowDepth = 1, rankName = specName, icon = professionIcon, nearest = FindNearest(), findNearest = FindNearest})
                for _, entry in ipairs(entries) do
                    if not entry.displayID then entry.icon = professionIcon end
                end
                TrainerSpells:AddTrainerLocationItems(items, entries, groupPrefix, 1)
            end
        end
    end
end

TrainerSpells.TrainerLocations.AddResolveListener(function()
    if professionFrame:IsVisible() and professionViewMode == PROFESSION_VIEW_TRAINERS then TrainerSpells_ProfessionRefresh() end
end)

professionPicker.rankUnlocks = {
    ["First Aid"] = {
        [150] = {
            maxRank = 225, skill = 125, itemID = 16084, bookLabel = "LID_PROF_UNLOCK_BOOK", vendorRecipes = {7929, 10840},
            Alliance = {npcName = "Deneb Walker", uiMapID = 1417, x = 27, y = 58.8},
            Horde = {npcName = "Balai Lok'Wein", uiMapID = 1445, x = 36.4, y = 30.4},
        },
        [225] = {
            maxRank = 300, skill = 225, level = 35,
            Alliance = {questID = 6624, npcName = "Doctor Gustaf VanHowzen", uiMapID = 1445, x = 67.6, y = 48.8},
            Horde = {questID = 6622, npcName = "Doctor Gregory Victor", uiMapID = 1417, x = 73.4, y = 36.8},
        },
    },
    Cooking = {
        [150] = {
            maxRank = 225, skill = 125, itemID = 16072,
            Alliance = {npcName = "Shandrina", uiMapID = 1440, x = 49.6, y = 67},
            Horde = {npcName = "Wulan", uiMapID = 1443, x = 26.2, y = 69.8},
        },
    },
    Fishing = {
        [150] = {
            maxRank = 225, skill = 125, level = 20, itemID = 16083,
            neutral = {npcName = "Old Man Heming", uiMapID = 1434, x = 27.4, y = 77},
        },
    },
}

professionPicker.unlockBooksInBags = {}
for _, ranks in pairs(professionPicker.rankUnlocks) do
    for _, unlock in pairs(ranks) do
        if unlock.itemID then professionPicker.unlockBooksInBags[unlock.itemID] = false end
    end
end

function professionPicker.HasUnlockBook(itemID)
    local getItemCount = (C_Item and C_Item.GetItemCount) or GetItemCount
    return getItemCount ~= nil and (getItemCount(itemID) or 0) > 0
end

function professionPicker.AddRankUnlock(items, searchText, professionKey)
    local ranks = professionPicker.rankUnlocks[professionKey]
    if not ranks or not TrainerSpells.Pricing.IsForever() then return end
    local info = professionPicker.GetInfo(professionKey)
    local unlock = ranks[info.maxRank]
    if not unlock then return end
    local faction = TrainerSpells:GetPlayerFaction()
    local location = unlock.neutral or (faction and unlock[faction])
    local name, itemLink, icon, status, details
    local requirements = TrainerSpells:Trans("LID_SKILL") .. " " .. unlock.skill
    if unlock.level then
        requirements = requirements .. " · " .. TrainerSpells:Trans("LID_LVL") .. " " .. unlock.level
    end
    local ready = info.rank >= unlock.skill and (not unlock.level or UnitLevel("player") >= unlock.level)
    if unlock.itemID then
        local getItemInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
        if getItemInfo then name, itemLink = getItemInfo(unlock.itemID) end
        name = name or (unlock.bookLabel and TrainerSpells:Trans(unlock.bookLabel)) or info.name .. " · " .. TrainerSpells:Trans("LID_PROFRANK_3")
        icon = C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(unlock.itemID)
        if professionPicker.HasUnlockBook(unlock.itemID) then status = TrainerSpells:Trans("LID_PROF_UNLOCK_IN_BAGS") end
        if location and unlock.vendorRecipes then
            local first = TrainerSpells:GetSpellInfo(unlock.vendorRecipes[1])
            local second = TrainerSpells:GetSpellInfo(unlock.vendorRecipes[2])
            if first and second then details = TrainerSpells:Trans("LID_PROF_UNLOCK_SAME_VENDOR"):format(first, second) end
        end
    else
        local title = location and C_QuestLog and C_QuestLog.GetTitleForQuestID and C_QuestLog.GetTitleForQuestID(location.questID)
        name = title and title ~= "" and title or TrainerSpells:Trans("LID_PROF_UNLOCK_TRIAGE")
        icon = "Interface\\GossipFrame\\AvailableQuestIcon"
        if location then
            location = {questID = location.questID, questName = name, npcName = location.npcName, uiMapID = location.uiMapID, x = location.x, y = location.y}
        end
    end

    local header = TrainerSpells:Trans("LID_PROF_UNLOCK_NEXT"):format(unlock.maxRank)
    local search = table.concat({header, name, location and location.npcName or ""}, " "):lower()
    if searchText ~= "" and not search:find(searchText, 1, true) then return end
    TrainerSpells:AddHeaderItem(items, header, "|cffffd100")
    local lines = {requirements}
    if location then
        local zone = C_Map and C_Map.GetAreaInfo and C_Map.GetAreaInfo(location.uiMapID)
        table.insert(lines, zone and (location.npcName .. " · " .. zone) or location.npcName)
    end
    if status then table.insert(lines, status) end
    if details then table.insert(lines, details) end
    if ready then requirements = "|cff30d030" .. (status or requirements) .. "|r" end
    TrainerSpells:AddEntryItems(items, {{
        name = name, icon = icon or 134943, itemID = unlock.itemID, itemLink = itemLink,
        levelText = requirements, details = table.concat(lines, "\n"),
        sourceLocations = location and {location} or nil,
    }}, "|cffffffff")
end

local gathering = {
    itemIDs = {},
    nameFallbacks = {},
    itemMaxSkill = {},
}

for _, nodes in pairs(TrainerSpells.GatheringData or {}) do
    for _, node in ipairs(nodes) do
        if node.itemID then
            gathering.itemIDs[node.itemID] = true
            if node.name and not gathering.nameFallbacks[node.itemID] then
                gathering.nameFallbacks[node.itemID] = node.name
            end
            if not node.bonus and node.skill then
                gathering.itemMaxSkill[node.itemID] = math.max(gathering.itemMaxSkill[node.itemID] or 0, node.skill)
            end
        end
        if node.from then
            for _, parentID in ipairs(node.from) do
                gathering.itemIDs[parentID] = true
            end
        end
    end
end

function gathering.GetThresholds(skill)
    if skill <= 1 then return 1, 25, 50, 100 end
    return skill, skill + 25, skill + 50, skill + 100
end

function gathering.GetGreyThreshold(node)
    if node.noSkillColors then return nil end
    if node.grey then return node.grey end
    if node.bonus then
        local maxParent = node.skill
        for _, parentID in ipairs(node.from or {}) do
            local parentSkill = gathering.itemMaxSkill[parentID]
            if parentSkill and parentSkill > maxParent then maxParent = parentSkill end
        end
        local _, _, _, grey = gathering.GetThresholds(maxParent)
        return grey
    end
    local _, _, _, grey = gathering.GetThresholds(node.skill)
    return grey
end

function gathering.GetSkillColor(node, currentSkill)
    local Colors = TrainerSpells.UIColors
    if node.noSkillColors or node.bonus then
        return currentSkill >= node.skill and Colors.AVAILABLE or Colors.NOTYET
    end
    local orange, yellow, green, grey = gathering.GetThresholds(node.skill)
    if currentSkill < orange then return Colors.NOTYET end
    if currentSkill < yellow then return "|cffff8040" end
    if currentSkill < green then return "|cffffff00" end
    if currentSkill < grey then return "|cff40bf40" end
    return "|cff888888"
end

function gathering.ResolveItemInfo(itemID, fallback)
    local getItemInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
    local name, itemLink
    if getItemInfo and itemID then
        name, itemLink = getItemInfo(itemID)
    end
    local icon = (C_Item and C_Item.GetItemIconByID and itemID and C_Item.GetItemIconByID(itemID))
        or (GetItemIcon and itemID and GetItemIcon(itemID))
        or "Interface\\Icons\\INV_Misc_QuestionMark"
    return (name and name ~= "" and name) or fallback or tostring(itemID or ""), itemLink, icon
end

function gathering.GetDisplayName(node)
    local baseName, itemLink, icon = gathering.ResolveItemInfo(node.itemID, node.name)
    if node.variantKey then
        baseName = baseName .. " (" .. TrainerSpells:Trans(node.variantKey) .. ")"
    end
    return baseName, itemLink, icon
end

function gathering.GetSourceText(node)
    if node.from and #node.from > 0 then
        local names = {}
        for _, parentID in ipairs(node.from) do
            local parentName = gathering.ResolveItemInfo(parentID, gathering.nameFallbacks[parentID])
            table.insert(names, parentName)
        end
        return TrainerSpells:Trans("LID_GATHER_FOUNDWITH"):format(table.concat(names, ", "))
    end
    if node.fromKey then
        return TrainerSpells:Trans("LID_GATHER_FOUNDWITH"):format(TrainerSpells:Trans(node.fromKey))
    end
    if node.mobMin and node.mobMax then
        return TrainerSpells:Trans("LID_LVL") .. " " .. node.mobMin .. "-" .. node.mobMax
    end
    return nil
end

function gathering.BuildTooltipLines(node, professionKey, currentSkill, owned)
    local lines = {}
    local profName = TrainerSpells:GetProfessionName(professionKey) or professionKey
    local skillLabel = TrainerSpells:Trans("LID_SKILL")
    local canGather = not owned or currentSkill >= node.skill
    table.insert(lines, {
        text = profName .. ": " .. skillLabel .. " " .. node.skill,
        r = canGather and 0.2 or 1,
        g = canGather and 0.85 or 0.3,
        b = canGather and 0.2 or 0.3,
    })
    if not node.noSkillColors and not node.bonus then
        local orange, yellow, green, grey = gathering.GetThresholds(node.skill)
        table.insert(lines, {
            text = TrainerSpells:Trans("LID_GATHER_SKILLUP") .. ": |cffff8040" .. orange .. "|r / |cffffff00" .. yellow .. "|r / |cff40bf40" .. green .. "|r / |cff888888" .. grey .. "|r",
            r = 0.85,
            g = 0.85,
            b = 0.85,
        })
    end
    if node.from or node.fromKey then
        local sourceText = gathering.GetSourceText(node)
        if sourceText then table.insert(lines, {text = sourceText, r = 1, g = 0.82, b = 0}) end
    end
    if node.mobMin and node.mobMax then
        table.insert(lines, {
            text = TrainerSpells:Trans("LID_GATHER_CREATURE_LEVEL"):format(node.mobMin .. "-" .. node.mobMax),
            r = 1,
            g = 0.82,
            b = 0,
        })
    end
    return lines
end

function gathering.BuildEntry(node, professionKey, currentSkill, owned, levelColor, order)
    local displayName, itemLink, icon = gathering.GetDisplayName(node)
    local sourceText = gathering.GetSourceText(node)
    local skillLabel = TrainerSpells:Trans("LID_SKILL")
    return {
        name = displayName,
        fallbackName = node.name,
        icon = icon,
        itemID = node.itemID,
        itemLink = itemLink,
        level = node.skill,
        levelText = levelColor .. skillLabel .. " " .. node.skill .. "|r",
        source = sourceText,
        isGatherable = true,
        bonus = node.bonus and true or false,
        order = order,
        tooltipLines = gathering.BuildTooltipLines(node, professionKey, currentSkill, owned),
    }
end

function gathering.MatchesSearch(node, displayName, sourceText, searchText)
    if not searchText or searchText == "" then return true end
    if displayName:lower():find(searchText, 1, true) then return true end
    if node.name and node.name:lower():find(searchText, 1, true) then return true end
    if tostring(node.skill):find(searchText, 1, true) then return true end
    if sourceText and sourceText:lower():find(searchText, 1, true) then return true end
    return false
end

function gathering.SortNodes(list)
    table.sort(list, function(a, b)
        if a.node.skill ~= b.node.skill then return a.node.skill < b.node.skill end
        local ab = a.node.bonus and 1 or 0
        local bb = b.node.bonus and 1 or 0
        if ab ~= bb then return ab < bb end
        return a.order < b.order
    end)
end

function gathering.AddBucket(items, headerText, headerColor, groupKey, list, dimName)
    if #list == 0 then return end
    TrainerSpells:AddHeaderItem(items, headerText, headerColor, nil, groupKey, nil, #list, nil, "entry")
    if not TrainerSpells:IsGroupCollapsed(groupKey) then
        TrainerSpells:AddEntryItems(items, list, headerColor, false, false, dimName)
    end
end

function gathering.AddItems(items, searchText, professionKey, currentSkill)
    local nodes = professionKey and TrainerSpells.GatheringData and TrainerSpells.GatheringData[professionKey]
    if not nodes or #nodes == 0 then return end
    local Colors = TrainerSpells.UIColors
    local info = professionPicker.GetInfo(professionKey)
    local skill = tonumber(currentSkill) or 0
    local owned = (info and info.owned) or skill > 0
    local spoilerLimit = owned and TrainerSpells_Character and TrainerSpells_Character.professionSpoilerFree and (skill + 5) or nil
    local matched = {}
    for index, node in ipairs(nodes) do
        if not spoilerLimit or node.skill <= spoilerLimit then
            local displayName = gathering.GetDisplayName(node)
            local sourceText = gathering.GetSourceText(node)
            if gathering.MatchesSearch(node, displayName, sourceText, searchText) then
                table.insert(matched, {node = node, order = index})
            end
        end
    end
    if #matched == 0 then return end
    gathering.SortNodes(matched)

    if not owned then
        local entries = {}
        for _, item in ipairs(matched) do
            table.insert(entries, gathering.BuildEntry(item.node, professionKey, 0, false, Colors.RANK, item.order))
        end
        gathering.AddBucket(items, TrainerSpells:Trans("LID_GATHERABLE"), "|cffffd100", "gather_" .. professionKey .. "_all", entries, false)
        return
    end

    local nextSkill = nil
    for _, item in ipairs(matched) do
        if item.node.skill > skill and (not nextSkill or item.node.skill < nextSkill) then
            nextSkill = item.node.skill
        end
    end

    local available, soon, higher, grey = {}, {}, {}, {}
    for _, item in ipairs(matched) do
        local node = item.node
        if skill >= node.skill then
            local greyThreshold = gathering.GetGreyThreshold(node)
            if greyThreshold and skill >= greyThreshold then
                table.insert(grey, gathering.BuildEntry(node, professionKey, skill, true, Colors.KNOWN, item.order))
            else
                table.insert(available, gathering.BuildEntry(node, professionKey, skill, true, gathering.GetSkillColor(node, skill), item.order))
            end
        elseif node.skill <= skill + 25 or node.skill == nextSkill then
            table.insert(soon, gathering.BuildEntry(node, professionKey, skill, true, Colors.SOON, item.order))
        else
            table.insert(higher, gathering.BuildEntry(node, professionKey, skill, true, Colors.NOTYET, item.order))
        end
    end

    local prefix = "gather_" .. professionKey .. "_"
    gathering.AddBucket(items, TrainerSpells:Trans("LID_GATHER_AVAILABLE"), Colors.AVAILABLE, prefix .. "available", available, false)
    gathering.AddBucket(items, TrainerSpells:Trans("LID_GATHER_SOON"), Colors.SOON, prefix .. "soon", soon, false)
    gathering.AddBucket(items, TrainerSpells:Trans("LID_GATHER_HIGHER"), Colors.NOTYET, prefix .. "higher", higher, false)
    gathering.AddBucket(items, TrainerSpells:Trans("LID_GATHER_GREY"), Colors.KNOWN, prefix .. "grey", grey, true)
end

local recipeGrouping = {
    modes = {"skill", "source", "zone", "sourceType"},
    labels = {
        skill = "LID_GROUPBY_SKILL",
        source = "LID_GROUPBY_SOURCE",
        zone = "LID_GROUPBY_ZONE",
        sourceType = "LID_GROUPBY_SOURCETYPE",
    },
    sourceTypes = {
        vendor = {key = "vendor", label = "LID_SOURCETYPE_VENDOR", bucket = 1},
        taught = {key = "taught", label = "LID_SOURCETYPE_TRAINER", bucket = 2},
        quest = {key = "quest", label = "LID_QUEST_SPELL", bucket = 3},
        drop = {key = "drop", label = "LID_SOURCETYPE_DROP", bucket = 4},
        worldDrop = {key = "worldDrop", label = "LID_SOURCETYPE_WORLDDROP", bucket = 5},
        discovery = {key = "discovery", label = "LID_SOURCETYPE_DISCOVERY", bucket = 6},
        other = {key = "other", label = "LID_SOURCETYPE_OTHER", bucket = 7},
        unknown = {key = "unknown", label = "LID_UNKNOWNSOURCE", bucket = 8},
    },
    updaters = {},
}

function TrainerSpells:GetRecipeGrouping()
    local mode = TrainerSpells_Character and TrainerSpells_Character.recipeGrouping
    return recipeGrouping.labels[mode] and mode or "skill"
end

function TrainerSpells:GetRecipeGroupingLabel(mode)
    return self:Trans(recipeGrouping.labels[mode] or "LID_GROUPBY_SKILL")
end

function TrainerSpells:ShouldHideLearnedRecipes()
    return not TrainerSpells_Character or TrainerSpells_Character.hideLearnedRecipes ~= false
end

function TrainerSpells:ShouldHideLowerProfessionTrainers()
    return not TrainerSpells_Character or TrainerSpells_Character.hideLowerProfessionTrainers ~= false
end

function recipeGrouping.SyncControls()
    for _, update in ipairs(recipeGrouping.updaters) do
        update()
    end
end

function TrainerSpells:CreateRecipeControls(parent, onChange, includeGrouping)
    if includeGrouping == nil then includeGrouping = true end
    local controls = CreateFrame("Frame", nil, parent)
    controls:SetHeight(28)
    controls:Hide()
    local modernDropdown = MenuUtil and MenuUtil.CreateRootMenuDescription
    local dropdown, measure
    if includeGrouping then
        if modernDropdown then
            dropdown = CreateFrame("DropdownButton", nil, controls, "WowStyle1DropdownTemplate")
            dropdown:SetSize(190, 26)
        else
            dropdown = CreateFrame("Frame", nil, controls, "UIDropDownMenuTemplate")
            UIDropDownMenu_SetWidth(dropdown, 160)
        end
        dropdown:SetPoint("LEFT")
        measure = dropdown:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        measure:SetPoint("TOPLEFT")
        measure:SetAlpha(0)
    end
    local hideLearned = CreateFrame("CheckButton", nil, controls, "UICheckButtonTemplate")
    hideLearned:SetSize(24, 24)
    if dropdown then
        hideLearned:SetPoint("LEFT", dropdown, "RIGHT", modernDropdown and 10 or -6, modernDropdown and 0 or 2)
    else
        hideLearned:SetPoint("LEFT", controls, "LEFT", 0, 0)
    end
    local hideLearnedText = controls:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    hideLearnedText:SetPoint("LEFT", hideLearned, "RIGHT", 2, 0)
    hideLearnedText:SetText(TrainerSpells:Trans("LID_HIDELEARNED"))
    controls.flowOrder = dropdown and {dropdown, hideLearned} or {hideLearned}
    local hideEvents
    if includeGrouping then
        hideEvents = CreateFrame("CheckButton", nil, controls, "UICheckButtonTemplate")
        hideEvents:SetSize(24, 24)
        hideEvents:SetPoint("LEFT", hideLearnedText, "RIGHT", 12, 0)
        local hideEventsText = controls:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        hideEventsText:SetPoint("LEFT", hideEvents, "RIGHT", 2, 0)
        hideEventsText:SetText(TrainerSpells:Trans("LID_HIDEINACTIVEEVENTS"))
        table.insert(controls.flowOrder, hideEvents)
        hideEvents:SetScript("OnEnter", function(button)
            GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
            GameTooltip:SetText(TrainerSpells:Trans("LID_HIDEINACTIVEEVENTS"))
            GameTooltip:AddLine(TrainerSpells:Trans("LID_HIDEINACTIVEEVENTS_DESC"), 1, 1, 1, true)
            GameTooltip:Show()
        end)
        hideEvents:SetScript("OnLeave", GameTooltip_Hide)
    end
    local function UpdateControls()
        hideLearned:SetChecked(TrainerSpells:ShouldHideLearnedRecipes())
        if hideEvents then hideEvents:SetChecked(TrainerSpells:ShouldHideInactiveEventRecipes()) end
        if not dropdown then return end
        local text = TrainerSpells:GetRecipeGroupingLabel(TrainerSpells:GetRecipeGrouping())
        if modernDropdown then
            local width = 160
            for _, mode in ipairs(recipeGrouping.modes) do
                measure:SetText(TrainerSpells:GetRecipeGroupingLabel(mode))
                width = math.max(width, math.ceil(measure:GetStringWidth()) + 38)
            end
            dropdown:SetWidth(width)
            dropdown:SetText(text)
        else
            UIDropDownMenu_SetText(dropdown, text)
        end
    end
    local function NotifyChange()
        recipeGrouping.SyncControls()
        if onChange then onChange() end
        if TrainerSpells_ProfessionRefresh then TrainerSpells_ProfessionRefresh() end
    end
    hideLearned:SetScript("OnClick", function(button)
        if TrainerSpells_Character then TrainerSpells_Character.hideLearnedRecipes = button:GetChecked() and true or false end
        NotifyChange()
    end)
    if hideEvents then
        hideEvents:SetScript("OnClick", function(button)
            if TrainerSpells_Character then TrainerSpells_Character.hideInactiveEventRecipes = button:GetChecked() and true or false end
            if TrainerSpells.RefreshRecipeMapPins then TrainerSpells:RefreshRecipeMapPins() end
            NotifyChange()
        end)
    end
    if dropdown then
        local function SelectGrouping(mode)
            if TrainerSpells_Character then TrainerSpells_Character.recipeGrouping = mode end
            NotifyChange()
        end
        if modernDropdown then
            dropdown:SetupMenu(function(_, rootDescription)
                for _, mode in ipairs(recipeGrouping.modes) do
                    local selectedMode = mode
                    rootDescription:CreateRadio(TrainerSpells:GetRecipeGroupingLabel(selectedMode), function()
                        return TrainerSpells:GetRecipeGrouping() == selectedMode
                    end, function()
                        SelectGrouping(selectedMode)
                    end)
                end
            end)
        else
            UIDropDownMenu_Initialize(dropdown, function()
                for _, mode in ipairs(recipeGrouping.modes) do
                    local selectedMode = mode
                    local info = UIDropDownMenu_CreateInfo()
                    info.text = TrainerSpells:GetRecipeGroupingLabel(selectedMode)
                    info.checked = TrainerSpells:GetRecipeGrouping() == selectedMode
                    info.func = function() SelectGrouping(selectedMode) end
                    UIDropDownMenu_AddButton(info)
                end
            end)
        end
    end
    table.insert(recipeGrouping.updaters, UpdateControls)
    controls:SetScript("OnShow", UpdateControls)
    UpdateControls()
    return controls
end

function TrainerSpells:CreateProfessionTrainerControls(parent, onChange)
    local controls = CreateFrame("Frame", nil, parent)
    controls:SetHeight(28)
    controls:Hide()
    local relevantOnly = CreateFrame("CheckButton", nil, controls, "UICheckButtonTemplate")
    relevantOnly:SetSize(24, 24)
    relevantOnly:SetPoint("LEFT", controls, "LEFT", 0, 0)
    local label = controls:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    label:SetPoint("LEFT", relevantOnly, "RIGHT", 2, 0)
    label:SetText(TrainerSpells:Trans("LID_PROFTRAINER_RELEVANTONLY"))
    controls.flowOrder = {relevantOnly}
    local function ShowTooltip(button)
        GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
        GameTooltip:SetText(TrainerSpells:Trans("LID_PROFTRAINER_RELEVANTONLY"))
        GameTooltip:AddLine(TrainerSpells:Trans("LID_PROFTRAINER_RELEVANTONLY_DESC"), 1, 1, 1, true)
        GameTooltip:Show()
    end
    relevantOnly:SetScript("OnEnter", ShowTooltip)
    relevantOnly:SetScript("OnLeave", GameTooltip_Hide)
    local function UpdateControls()
        relevantOnly:SetChecked(TrainerSpells:ShouldHideLowerProfessionTrainers())
    end
    relevantOnly:SetScript("OnClick", function(button)
        if TrainerSpells_Character then TrainerSpells_Character.hideLowerProfessionTrainers = button:GetChecked() and true or false end
        recipeGrouping.SyncControls()
        if onChange then onChange() end
        if TrainerSpells_ProfessionRefresh then TrainerSpells_ProfessionRefresh() end
    end)
    table.insert(recipeGrouping.updaters, UpdateControls)
    controls:SetScript("OnShow", UpdateControls)
    UpdateControls()
    return controls
end

local function CloneRecipeEntryWithLocations(entry, locations, source)
    local copy = {}
    for k, v in pairs(entry) do copy[k] = v end
    copy.sourceLocations = locations
    if source ~= nil then copy.source = source end
    return copy
end

function recipeGrouping.FormatLocations(locations, fallback)
    local parts = TrainerSpells.FormatSourceLocationsText and TrainerSpells:FormatSourceLocationsText(locations)
    if parts and #parts > 0 then return table.concat(parts, " / ") end
    return fallback
end

function recipeGrouping.GetCurrentPlayerZone()
    if not (C_Map and C_Map.GetBestMapForUnit) then return nil, nil end
    local mapID = C_Map.GetBestMapForUnit("player")
    if not mapID or mapID <= 0 then return nil, nil end
    local info = C_Map.GetMapInfo and C_Map.GetMapInfo(mapID)
    return mapID, info and info.name or nil
end

function recipeGrouping.ResolveLocationZone(loc)
    if loc.uiMapID and loc.uiMapID > 0 and C_Map and C_Map.GetMapInfo then
        local info = C_Map.GetMapInfo(loc.uiMapID)
        if info and info.name and info.name ~= "" then return info.name, loc.uiMapID end
    end
    if loc.zoneName and loc.zoneName ~= "" then return loc.zoneName, loc.uiMapID end
    return nil, nil
end

function recipeGrouping.GetZoneTargets(entry, currentMapID, currentZoneName)
    local targets = {}
    local locations = entry.sourceLocations
    if type(locations) == "table" and #locations > 0 then
        local byZone, ordered = {}, {}
        for _, loc in ipairs(locations) do
            local zoneName, mapID = recipeGrouping.ResolveLocationZone(loc)
            if zoneName then
                local zoneKey = zoneName:lower()
                local zoneEntry = byZone[zoneKey]
                if not zoneEntry then
                    zoneEntry = {key = zoneKey, name = zoneName, locs = {}, isCurrent = false}
                    byZone[zoneKey] = zoneEntry
                    table.insert(ordered, zoneEntry)
                end
                if (currentMapID and mapID == currentMapID) or (currentZoneName and zoneName == currentZoneName) then
                    zoneEntry.isCurrent = true
                end
                table.insert(zoneEntry.locs, loc)
            end
        end
        for _, zoneEntry in ipairs(ordered) do
            local label = zoneEntry.isCurrent and TrainerSpells:Trans("LID_CURRENTZONE"):format(zoneEntry.name) or zoneEntry.name
            local source = recipeGrouping.FormatLocations(zoneEntry.locs, entry.source)
            table.insert(targets, {
                key = zoneEntry.key,
                label = label,
                bucket = zoneEntry.isCurrent and 0 or 1,
                entry = CloneRecipeEntryWithLocations(entry, zoneEntry.locs, source),
            })
        end
    end
    if #targets == 0 then
        table.insert(targets, {key = "nozone", label = TrainerSpells:Trans("LID_ZONE_UNKNOWN"), bucket = 2, entry = entry})
    end
    return targets
end

function recipeGrouping.GetSourceTypeTargets(entry)
    local targets = {}
    local locations = entry.sourceLocations
    if type(locations) == "table" and #locations > 0 then
        local byType = {}
        for _, loc in ipairs(locations) do
            local typeKey = loc.questID and "quest" or loc.taught and "taught" or loc.drop and "drop" or "vendor"
            byType[typeKey] = byType[typeKey] or {}
            table.insert(byType[typeKey], loc)
        end
        for _, typeKey in ipairs({"vendor", "taught", "quest", "drop"}) do
            local locs = byType[typeKey]
            if locs and #locs > 0 then
                local spec = recipeGrouping.sourceTypes[typeKey]
                local source = recipeGrouping.FormatLocations(locs, entry.source)
                table.insert(targets, {
                    key = spec.key,
                    label = TrainerSpells:Trans(spec.label),
                    bucket = spec.bucket,
                    entry = CloneRecipeEntryWithLocations(entry, locs, source),
                })
            end
        end
    end
    if #targets == 0 then
        local src = entry.source
        local spec
        if not src or src == "" or src == "Unknown source" then
            spec = recipeGrouping.sourceTypes.unknown
        elseif src:find("^Sold by ") then
            spec = recipeGrouping.sourceTypes.vendor
        elseif src:find("^Taught by ") then
            spec = recipeGrouping.sourceTypes.taught
        elseif src:find("^Quest") then
            spec = recipeGrouping.sourceTypes.quest
        elseif src:lower():find("world drop", 1, true) or src:find("^Widespread rare BoE drop") then
            spec = recipeGrouping.sourceTypes.worldDrop
        elseif src:find("^Dropped by ") or src:find("^Drops from ") then
            spec = recipeGrouping.sourceTypes.drop
        elseif src:find("^Learned by discovery") then
            spec = recipeGrouping.sourceTypes.discovery
        else
            spec = recipeGrouping.sourceTypes.other
        end
        table.insert(targets, {key = spec.key, label = TrainerSpells:Trans(spec.label), bucket = spec.bucket, entry = entry})
    end
    return targets
end

local function GetRecipeSourceTargets(entry)
    local targets = {}
    local locations = entry.sourceLocations
    if type(locations) == "table" and #locations > 0 then
        local seenVendors = {}
        local questLocs = {}
        for _, loc in ipairs(locations) do
            if loc.questID then
                table.insert(questLocs, loc)
            else
                local vendorID = loc.npcID and (tostring(loc.npcID) .. "_" .. tostring(loc.uiMapID or 0)) or ((loc.npcName or "") .. "_" .. (loc.zoneName or ""))
                local targetPrefix = loc.drop and "drop_" or "vendor_"
                if not seenVendors[targetPrefix .. vendorID] then
                    seenVendors[targetPrefix .. vendorID] = true
                    local label = loc.npcName and loc.zoneName and (loc.npcName .. " (" .. loc.zoneName .. ")") or loc.npcName or loc.zoneName or TrainerSpells:Trans("LID_SOURCE")
                    local prefix = loc.drop and "Dropped by " or loc.taught and "Taught by " or "Sold by "
                    local vendorSource = (loc.npcName or loc.zoneName) and (prefix .. label) or entry.source
                    table.insert(targets, {key = targetPrefix .. vendorID, label = label, bucket = loc.drop and 3 or 1, entry = CloneRecipeEntryWithLocations(entry, {loc}, vendorSource)})
                end
            end
        end
        if #questLocs > 0 then
            local questNames, seenQuests = {}, {}
            for _, loc in ipairs(questLocs) do
                local qName = loc.questName or tostring(loc.questID)
                if not seenQuests[qName] then
                    seenQuests[qName] = true
                    table.insert(questNames, qName)
                end
            end
            local questSource = #questNames > 0 and ("Quest reward: " .. table.concat(questNames, ", ")) or entry.source
            table.insert(targets, {key = "quest", label = TrainerSpells:Trans("LID_QUEST_SPELL"), bucket = 2, entry = CloneRecipeEntryWithLocations(entry, questLocs, questSource)})
        end
    end
    if #targets == 0 then
        local src = entry.source
        if not src or src == "" then
            table.insert(targets, {key = "unknown", label = TrainerSpells:Trans("LID_UNKNOWNSOURCE"), bucket = 4, entry = entry})
        elseif src:find("^Quest") then
            table.insert(targets, {key = "quest", label = TrainerSpells:Trans("LID_QUEST_SPELL"), bucket = 2, entry = entry})
        elseif src:find("^Sold by ") or src:find("^Taught by ") then
            table.insert(targets, {key = "sold_" .. src, label = src, bucket = 1, entry = entry})
        elseif src:find("^Dropped by ") then
            table.insert(targets, {key = "drop_" .. src, label = src, bucket = 3, entry = entry})
        else
            table.insert(targets, {key = "other_" .. src, label = src, bucket = 4, entry = entry})
        end
    end
    return targets
end

function TrainerSpells:AppendRecipeSourceItems(items, groups, professionKey, mode)
    mode = mode or self:GetRecipeGrouping()
    local Colors = TrainerSpells.UIColors
    local unitLabel = TrainerSpells:Trans("LID_SKILL")
    local currentMapID, currentZoneName
    if mode == "zone" then currentMapID, currentZoneName = recipeGrouping.GetCurrentPlayerZone() end
    local keyPrefix = mode == "zone" and "tradeskillrecipe_zone_" or mode == "sourceType" and "tradeskillrecipe_type_" or "tradeskillrecipe_src_"
    local statusBuckets = {
        {list = groups.available, color = Colors.AVAILABLE, dim = false},
        {list = groups.soon, color = Colors.SOON, dim = false},
        {list = groups.higher, color = Colors.NOTYET, dim = false},
        {list = groups.missingTalents, color = Colors.TALENT, dim = false},
        {list = groups.ignored, color = Colors.IGNORED, dim = true},
        {list = groups.known, color = Colors.KNOWN, dim = true},
    }
    local byKey = {}
    local ordered = {}
    for _, status in ipairs(statusBuckets) do
        for _, entry in ipairs(status.list) do
            local targets
            if mode == "zone" then
                targets = recipeGrouping.GetZoneTargets(entry, currentMapID, currentZoneName)
            elseif mode == "sourceType" then
                targets = recipeGrouping.GetSourceTypeTargets(entry)
            else
                targets = GetRecipeSourceTargets(entry)
            end
            for _, target in ipairs(targets) do
                local group = byKey[target.key]
                if not group then
                    group = {key = target.key, label = target.label, bucket = target.bucket, color = status.color, rows = {}}
                    byKey[target.key] = group
                    table.insert(ordered, group)
                end
                table.insert(group.rows, {entry = target.entry, color = status.color, dim = status.dim})
            end
        end
    end
    table.sort(ordered, function(a, b)
        if a.bucket ~= b.bucket then return a.bucket < b.bucket end
        local al, bl = a.label:lower(), b.label:lower()
        if al ~= bl then return al < bl end
        return a.key < b.key
    end)
    for _, group in ipairs(ordered) do
        local groupKey = keyPrefix .. (professionKey or "") .. "_" .. group.key
        TrainerSpells:AddHeaderItem(items, group.label, group.color, nil, groupKey, nil, #group.rows, 0, "skill")
        if not TrainerSpells:IsGroupCollapsed(groupKey) then
            for _, row in ipairs(group.rows) do
                table.insert(items, {
                    isHeader = false,
                    entry = row.entry,
                    color = row.color,
                    colorLevel = true,
                    showLevel = true,
                    showCostTooltip = false,
                    dimName = row.dim,
                    levelLabel = unitLabel,
                    rowDepth = 0,
                })
            end
        end
    end
end

function recipeGrouping.FilterHiddenLearned(groups)
    local hadLearned = #groups.known > 0
    if TrainerSpells:ShouldHideLearnedRecipes() then groups.known = {} end
    return hadLearned
end

function recipeGrouping.ApplyEventFilter(groups)
    if not TrainerSpells.GetRecipeEventKey then return end
    for _, name in ipairs({"available", "soon", "higher", "missingTalents", "ignored", "known"}) do
        local list = groups[name]
        if type(list) == "table" then
            local kept = {}
            for _, entry in ipairs(list) do
                entry.eventKey = TrainerSpells:GetRecipeEventKey(entry)
                if name == "known" or not TrainerSpells:IsRecipeEventHidden(entry.eventKey) then table.insert(kept, entry) end
            end
            groups[name] = kept
        end
    end
end

function TrainerSpells:BuildProfessionViewItems(viewMode, searchText, professionKey, skillLineName, currentSkill)
    searchText = (searchText or ""):lower()
    local items = {}
    if professionKey and viewMode ~= PROFESSION_VIEW_RECIPES then
        professionPicker.AddRankUnlock(items, searchText, professionKey)
    end
    if viewMode == PROFESSION_VIEW_RECIPES then
        local hadLearned = false
        local data = professionKey and TrainerSpells_RecipeData and TrainerSpells_RecipeData[professionKey]
        if data and next(data) then
            local groups = TrainerSpells:ClassifyEntries(data, searchText, currentSkill, true, professionKey)
            MarkProfessionEntries(groups, professionKey, true)
            recipeGrouping.ApplyEventFilter(groups)
            hadLearned = recipeGrouping.FilterHiddenLearned(groups)
            local grouping = TrainerSpells:GetRecipeGrouping()
            if grouping ~= "skill" then
                TrainerSpells:AppendRecipeSourceItems(items, groups, professionKey, grouping)
            else
                TrainerSpells:AppendGroupItems(items, groups, "tradeskillrecipe_", nil, TrainerSpells:Trans("LID_SKILL"), nil, nil, "skill")
            end
        end

        if #items == 0 then
            if hadLearned and searchText == "" then
                TrainerSpells:AddHeaderItem(items, TrainerSpells:Trans("LID_ALLRECIPESLEARNED"), "|cff9d9d9d")
            else
                TrainerSpells:AddHeaderItem(items, skillLineName and TrainerSpells:Trans("LID_NORECIPEDATAFOR"):format(skillLineName) or TrainerSpells:Trans("LID_NOPROFESSIONDETECTED"), "|cffaaaaaa")
            end
        end
    elseif viewMode == PROFESSION_VIEW_TRAINERS then
        local trainers = professionKey and TrainerSpellsProfessionTrainers and TrainerSpellsProfessionTrainers[professionKey]
        if trainers then professionPicker.AddTrainerItems(items, professionKey, trainers, searchText, currentSkill) end
        if #items == 0 then TrainerSpells:AddHeaderItem(items, skillLineName and TrainerSpells:Trans("LID_NOTRAINERDATAFOR"):format(skillLineName) or TrainerSpells:Trans("LID_NOPROFESSIONDETECTED"), "|cffaaaaaa") end
    else
        local hadLearned = false
        local data = professionKey and TrainerSpells_ProfessionData and TrainerSpells_ProfessionData[professionKey]
        if data and next(data) then
            local groups = TrainerSpells:ClassifyEntries(data, searchText, currentSkill, true, professionKey)
            MarkProfessionEntries(groups, professionKey, false)
            professionPicker.MoveLearnedRanks(groups, professionKey)
            hadLearned = recipeGrouping.FilterHiddenLearned(groups)
            TrainerSpells:AppendGroupItems(items, groups, "tradeskillprofession_", nil, TrainerSpells:Trans("LID_SKILL"), nil, nil, "skill")
        end

        gathering.AddItems(items, searchText, professionKey, currentSkill)

        if #items == 0 then
            if hadLearned and searchText == "" then
                TrainerSpells:AddHeaderItem(items, TrainerSpells:Trans("LID_ALLRECIPESLEARNED"), "|cff9d9d9d")
            else
                TrainerSpells:AddHeaderItem(items, skillLineName and TrainerSpells:Trans("LID_NODATAFOR"):format(skillLineName) or TrainerSpells:Trans("LID_NOPROFESSIONDETECTED"), "|cffaaaaaa")
            end
        end
    end

    TrainerSpells:AddCostColumn(items)
    return items
end

function TrainerSpells:BuildProfessionViewItemsAsync(viewMode, searchText, professionKey, skillLineName, currentSkill, callbacks)
    searchText = (searchText or ""):lower()
    if viewMode == PROFESSION_VIEW_TRAINERS then
        callbacks.onComplete(self:BuildProfessionViewItems(viewMode, searchText, professionKey, skillLineName, currentSkill))
        return
    end

    local isRecipes = viewMode == PROFESSION_VIEW_RECIPES
    local sourceTable = isRecipes and TrainerSpells_RecipeData or TrainerSpells_ProfessionData
    local data = professionKey and sourceTable and sourceTable[professionKey]
    if not data or not next(data) then
        callbacks.onComplete(self:BuildProfessionViewItems(viewMode, searchText, professionKey, skillLineName, currentSkill))
        return
    end

    local grouping = isRecipes and self:GetRecipeGrouping() or "skill"
    local function BuildFromGroups(groups, isPartial)
        local items = {}
        if professionKey and not isRecipes then
            professionPicker.AddRankUnlock(items, searchText, professionKey)
        end
        MarkProfessionEntries(groups, professionKey, isRecipes)
        if professionKey and not isRecipes then professionPicker.MoveLearnedRanks(groups, professionKey) end
        if isRecipes then recipeGrouping.ApplyEventFilter(groups) end
        local hadLearned = recipeGrouping.FilterHiddenLearned(groups)
        if isRecipes then
            if grouping ~= "skill" then
                self:AppendRecipeSourceItems(items, groups, professionKey, grouping)
            else
                self:AppendGroupItems(items, groups, "tradeskillrecipe_", nil, self:Trans("LID_SKILL"), nil, nil, "skill")
            end
            if #items == 0 then
                if isPartial then
                    self:AddHeaderItem(items, "...", "|cffaaaaaa")
                elseif hadLearned and searchText == "" then
                    self:AddHeaderItem(items, self:Trans("LID_ALLRECIPESLEARNED"), "|cff9d9d9d")
                else
                    self:AddHeaderItem(items, skillLineName and self:Trans("LID_NORECIPEDATAFOR"):format(skillLineName) or self:Trans("LID_NOPROFESSIONDETECTED"), "|cffaaaaaa")
                end
            end
        else
            self:AppendGroupItems(items, groups, "tradeskillprofession_", nil, self:Trans("LID_SKILL"), nil, nil, "skill")
            gathering.AddItems(items, searchText, professionKey, currentSkill)
            if #items == 0 then
                if isPartial then
                    self:AddHeaderItem(items, "...", "|cffaaaaaa")
                elseif hadLearned and searchText == "" then
                    self:AddHeaderItem(items, self:Trans("LID_ALLRECIPESLEARNED"), "|cff9d9d9d")
                else
                    self:AddHeaderItem(items, skillLineName and self:Trans("LID_NODATAFOR"):format(skillLineName) or self:Trans("LID_NOPROFESSIONDETECTED"), "|cffaaaaaa")
                end
            end
        end
        self:AddCostColumn(items)
        return items
    end

    self:ClassifyEntriesAsync(data, searchText, currentSkill, true, professionKey, nil, {
        isCancelled = callbacks.isCancelled,
        onProgress = callbacks.onProgress and function(groups)
            callbacks.onProgress(BuildFromGroups(groups, true))
        end or nil,
        onComplete = function(groups)
            callbacks.onComplete(BuildFromGroups(groups, false))
        end,
    })
end

function TrainerSpells_ProfessionRefresh()
    professionFrame.tsRefreshQueued = nil
    if professionFrame:IsShown() and not professionFrame.prewarmingRows then
        local key, name, rank = professionPicker.GetActive()
        local token = (professionScrollBox.tsBuildToken or 0) + 1
        professionScrollBox.tsBuildToken = token
        TrainerSpells:CancelScrollBoxLoad(professionScrollBox)
        professionPicker.UpdateText()
        local opts = {
            owner = professionFrame,
            detached = not professionFrame.compendiumHost,
            rowHeight = TrainerSpells.ProfessionRowHeight,
        }
        TrainerSpells:BuildProfessionViewItemsAsync(professionViewMode, TrainerSpells_ProfessionSearchText, key, name, rank, {
            isCancelled = function()
                return professionScrollBox.tsBuildToken ~= token or not professionFrame:IsShown() or professionFrame.prewarmingRows
            end,
            onComplete = function(items)
                TrainerSpells:SetScrollBoxItems(professionScrollBox, items, opts)
            end,
        })
    end

    if TrainerSpells.CompendiumProfessionView and TrainerSpells.CompendiumProfessionView.host and TrainerSpells.CompendiumProfessionView.host:IsShown() then
        TrainerSpells.CompendiumProfessionView:Refresh()
    end
end

function TrainerSpells:ScheduleProfessionRefresh()
    if not C_Timer then
        TrainerSpells_ProfessionRefresh()
        return
    end

    if professionFrame.tsRefreshQueued then return end
    professionFrame.tsRefreshQueued = true
    C_Timer.After(0, function()
        professionFrame.tsRefreshQueued = nil
        local compendiumShown = TrainerSpells.CompendiumProfessionView and TrainerSpells.CompendiumProfessionView.host and TrainerSpells.CompendiumProfessionView.host:IsShown()
        if (professionFrame:IsShown() and not professionFrame.prewarmingRows) or compendiumShown then TrainerSpells_ProfessionRefresh() end
    end)
end

professionFrame:HookScript("OnHide", function(self)
    if self.prewarmingRows then return end
    professionScrollBox.tsBuildToken = (professionScrollBox.tsBuildToken or 0) + 1
    TrainerSpells:CancelScrollBoxLoad(professionScrollBox)
end)

local PositionProfessionFrame
local professionSubTabs = {}
function professionSubTabs.EnsureRecipeControls()
    if not professionSubTabs.recipeControls then
        professionSubTabs.recipeControls = TrainerSpells:CreateRecipeControls(professionFrame, nil, true)
    end
    return professionSubTabs.recipeControls
end

function professionSubTabs.EnsureSkillControls()
    if not professionSubTabs.skillControls then
        professionSubTabs.skillControls = TrainerSpells:CreateRecipeControls(professionFrame, nil, false)
    end
    return professionSubTabs.skillControls
end

function professionSubTabs.EnsureTrainerControls()
    if not professionSubTabs.trainerControls then
        professionSubTabs.trainerControls = TrainerSpells:CreateProfessionTrainerControls(professionFrame)
    end
    return professionSubTabs.trainerControls
end

function professionSubTabs.HideListControls()
    if professionSubTabs.recipeControls then professionSubTabs.recipeControls:Hide() end
    if professionSubTabs.skillControls then professionSubTabs.skillControls:Hide() end
    if professionSubTabs.trainerControls then professionSubTabs.trainerControls:Hide() end
end

function professionSubTabs.GetActiveListControls()
    if professionViewMode == PROFESSION_VIEW_RECIPES then return professionSubTabs.EnsureRecipeControls() end
    if professionViewMode == PROFESSION_VIEW_SKILL then return professionSubTabs.EnsureSkillControls() end
    if professionViewMode == PROFESSION_VIEW_TRAINERS then return professionSubTabs.EnsureTrainerControls() end
    return nil
end

function professionSubTabs.GetSavedView()
    local saved = TrainerSpells_Character and TrainerSpells_Character.professionView
    for _, view in ipairs(PROFESSION_SUB_VIEWS) do
        if view.mode == saved then return saved end
    end
    return PROFESSION_SUB_VIEWS[1] and PROFESSION_SUB_VIEWS[1].mode or PROFESSION_VIEW_SKILL
end

function professionSubTabs.Update()
    if not professionSubTabs.bar then return end
    for index, view in ipairs(PROFESSION_ALL_VIEWS) do
        if view.mode == professionViewMode then
            professionSubTabs.bar:SetTabVisuallySelected(index)
            professionSubTabs.title:SetText(TrainerSpells:Trans(view.title))
            professionSubTabs.desc:SetText(TrainerSpells:Trans(view.desc))
        end
    end
end

function professionSubTabs.Select(mode)
    professionViewMode = mode
    if TrainerSpells_Character then TrainerSpells_Character.professionView = mode end
    professionSubTabs.Update()
    if professionSubTabs.UpdateModeTabs then professionSubTabs.UpdateModeTabs() end
    if professionFrame.compendiumHost then
        TrainerSpells:PositionCompendiumProfessions()
    elseif PositionProfessionFrame and professionFrame:IsShown() then
        PositionProfessionFrame()
    end
    TrainerSpells_ProfessionRefresh()
end

function professionSubTabs.Create()
    if professionSubTabs.bar then return end
    local bar = TrainerSpells:CreateIconTabBar("TrainerSpellsProfessionSubTabs", professionFrame)
    professionSubTabs.bar = bar
    bar:SetTabSelectedCallback(function(tabID)
        local view = PROFESSION_ALL_VIEWS[tabID]
        if view then professionSubTabs.Select(view.mode) end
        return true
    end)

    for index, view in ipairs(PROFESSION_ALL_VIEWS) do
        bar:AddTab(nil, view.icon)
        bar:GetTabButton(index):SetTooltipText(TrainerSpells:Trans(view.title) .. "\n|cffffffff" .. TrainerSpells:Trans(view.desc) .. "|r")
        bar:SetTabShown(index, IsProfessionViewEnabled(view.mode))
    end

    bar:Layout()
    local panel = CreateFrame("Frame", nil, professionFrame)
    TrainerSpells:AddContentBorder(panel, professionFrame)
    panel.contentBackground:SetHorizTile(false)
    panel.contentBackground:SetVertTile(false)
    if not TrainerSpells:ApplyPageTexture(panel.contentBackground) then panel.contentBackground:SetColorTexture(0, 0, 0, 1) end
    professionSubTabs.panel = panel
    local title = professionFrame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    title:SetJustifyH("LEFT")
    title:SetWordWrap(false)
    professionSubTabs.title = title
    local desc = professionFrame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    desc:SetJustifyH("LEFT")
    desc:SetWordWrap(false)
    desc:SetTextColor(0.75, 0.75, 0.75)
    professionSubTabs.desc = desc
    professionSubTabs.spoilerFree = TrainerSpells:CreateSpoilerFreeCheckbox(professionFrame, "professionSpoilerFree", "LID_PROFSPOILERFREE_DESC", TrainerSpells_ProfessionRefresh)
    professionSubTabs.Update()
end

function professionSubTabs.InstallGamepadFocus()
    if not IsKeyDown then return end
    local driver = CreateFrame("Frame", nil, professionFrame)
    local focused, gamepadState, scrolledTo
    local function SetFocused(current)
        if current == focused then return end
        if focused and focused.tsOnLeave then focused.tsOnLeave(focused) end
        focused = current
        if focused and focused.tsOnEnter then focused.tsOnEnter(focused) end
    end

    driver:SetScript("OnShow", function()
        gamepadState = TrainerSpells.IsGamepadNavActive()
        TrainerSpells:PrepareGamepadNavigation(professionFrame, gamepadState)
    end)

    driver:SetScript("OnHide", function()
        scrolledTo = nil
        SetFocused(nil)
    end)

    driver:SetScript("OnUpdate", function()
        local gamepad = TrainerSpells.IsGamepadNavActive()
        if gamepad ~= gamepadState then
            gamepadState = gamepad
            TrainerSpells:PrepareGamepadNavigation(professionFrame, gamepad)
            if professionPicker.dropdown and professionPicker.dropdown:IsShown() then professionPicker.ApplyInputMode() end
            if gamepad and not professionFrame:IsShown() then professionSubTabs.PrewarmRows() end
            TrainerSpells_ProfessionRefresh()
        end

        local current = gamepad and SmartNavigation:GetCurrentButton() or nil
        if current ~= scrolledTo then
            scrolledTo = current
            local row = current and current.tsRow
            if row and row.GetElementData and row:GetParent() == professionScrollBox:GetScrollTarget() then professionScrollBox:ScrollToElementData(row:GetElementData(), ScrollBoxConstants.AlignNearest) end
        end

        SetFocused(current and current.tsFocusStripped and current or nil)
    end)
end

professionSubTabs.InstallGamepadFocus()
function professionSubTabs.PrewarmRows()
    if professionFrame.compendiumHost or professionFrame:IsShown() then return end
    TrainerSpells:StartIncrementalPrewarm(professionFrame, professionScrollBox, {
        getHeight = function()
            local h = ProfessionsFrame and ProfessionsFrame:GetHeight()
            return (h and h > 0) and h or 560
        end,
        getRowHeight = function() return TrainerSpells.ProfessionRowHeight end,
        prepare = function()
            local h = ProfessionsFrame and ProfessionsFrame:GetHeight()
            professionScrollBox:ClearAllPoints()
            professionScrollBox:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 0, 0)
            professionScrollBox:SetSize(420, (h and h > 0) and h or 560)
        end,
        restore = function()
            professionScrollBox:ClearAllPoints()
            professionScrollBox:SetPoint("TOPLEFT", professionFrame, "TOPLEFT", 8, -4)
            professionScrollBox:SetPoint("BOTTOMRIGHT", professionFrame, "BOTTOMRIGHT", -26, 12)
        end,
    })
end

function TrainerSpells:PositionCompendiumProfessions()
    local host = professionFrame.compendiumHost
    if not host then return end
    local panel = professionSubTabs.panel
    professionFrame:ClearAllPoints()
    professionFrame:SetAllPoints(host)
    panel:ClearAllPoints()
    panel:SetAllPoints(host)
    professionSubTabs.bar:Hide()
    professionSubTabs.spoilerFree:Hide()
    professionSubTabs.HideListControls()
    professionSubTabs.title:ClearAllPoints()
    professionSubTabs.title:SetPoint("BOTTOMLEFT", host.professionTabs[#host.professionTabs], "BOTTOMRIGHT", 12, 17)
    professionSubTabs.title:SetPoint("BOTTOMRIGHT", host, "TOPRIGHT", -180, 17)
    professionSubTabs.desc:ClearAllPoints()
    professionSubTabs.desc:SetPoint("TOPLEFT", professionSubTabs.title, "BOTTOMLEFT", 0, -3)
    professionSubTabs.desc:SetPoint("TOPRIGHT", professionSubTabs.title, "BOTTOMRIGHT", 0, -3)
    professionSubTabs.title:Show()
    professionSubTabs.desc:Show()
    for index, tab in ipairs(host.professionTabs) do
        tab:SetTabSelected(tab.mode == professionViewMode)
        AzerothCompendiumAPI.PositionContentTab(tab, host, host.professionTabs[index - 1])
    end
    if professionPicker.dropdown then
        professionPicker.dropdown:ClearAllPoints()
        professionPicker.dropdown:SetPoint("BOTTOMRIGHT", host, "TOPRIGHT", 0, 2)
    end
    professionSearchBox:Hide()
    AzerothCompendiumAPI.PositionHeaderSlider(professionRowHeightSlider)
    professionScrollBox:ClearAllPoints()
    professionScrollBox:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, -4)
    professionScrollBox:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -20, 0)
    professionScrollBar:ClearAllPoints()
    professionScrollBar:SetPoint("TOPLEFT", panel, "TOPRIGHT", -16, -6)
    professionScrollBar:SetPoint("BOTTOMLEFT", panel, "BOTTOMRIGHT", -16, 8)
    panel.borderFrame:SetFrameLevel(professionScrollBox:GetFrameLevel() + 20)
    professionScrollBar:SetFrameLevel(panel.borderFrame:GetFrameLevel() + 1)
    panel:Show()
end

local tradeSkillViewBar = {buttons = {}}
local function PlaceTradeSkillList(x, y)
    local barOffset = tradeSkillViewBar.Update and tradeSkillViewBar.Update(x, y) or 0
    local controlOffset = 0
    professionSubTabs.HideListControls()
    local activeControls = professionSubTabs.GetActiveListControls()
    if activeControls then
        activeControls:Show()
        activeControls:ClearAllPoints()
        activeControls:SetPoint("TOPLEFT", professionFrame, "TOPLEFT", x, y + barOffset)
        activeControls:SetPoint("TOPRIGHT", professionFrame, "TOPRIGHT", -26, y + barOffset)
        controlOffset = -32
    end
    professionScrollBox:SetPoint("TOPLEFT", professionFrame, "TOPLEFT", x, y + barOffset + controlOffset)
end

PositionProfessionFrame = function()
    if professionFrame.compendiumHost then TrainerSpells:PositionCompendiumProfessions(); return end
    if tradeSkillViewBar.frame then tradeSkillViewBar.frame:Hide() end
    professionSubTabs.HideListControls()
    professionFrame:ClearAllPoints()
    if professionFrame.compendiumHost then
        professionFrame:SetScale(1)
        professionFrame:SetAllPoints(professionFrame.compendiumHost)
    elseif ProfessionsFrame and ProfessionsFrame:IsShown() then
        professionFrame:SetScale(1)
        professionFrame:SetPoint("TOPLEFT", ProfessionsFrame, "TOPLEFT", 3, -21)
        professionFrame:SetPoint("BOTTOMRIGHT", ProfessionsFrame, "BOTTOMRIGHT", -3, 3)
    elseif TradeSkillFrame and TradeSkillFrame:IsShown() then
        if TrainerSpells:IsDragonflightUIEnabled() and DragonflightUIProfessionFrame and DragonflightUIProfessionFrame:IsShown() then
            professionFrame:SetScale(DragonflightUIProfessionFrame:GetScale())
            professionFrame:SetPoint("TOPLEFT", DragonflightUIProfessionFrame, "TOPLEFT", -4, -24)
            professionFrame:SetPoint("BOTTOMRIGHT", DragonflightUIProfessionFrame, "BOTTOMRIGHT", -4, 4)
        elseif TrainerSpells:IsLeatrixWideProfessionEnabled() then
            professionFrame:SetScale(TradeSkillFrame:GetScale())
            professionFrame:SetPoint("TOPLEFT", TradeSkillFrame, "TOPLEFT", 14, -70)
            professionFrame:SetPoint("BOTTOMRIGHT", TradeSkillFrame, "BOTTOMRIGHT", -36, 70)
        else
            professionFrame:SetScale(TradeSkillFrame:GetScale())
            professionFrame:SetPoint("TOPLEFT", TradeSkillFrame, "TOPLEFT", 14, -70)
            professionFrame:SetPoint("BOTTOMRIGHT", TradeSkillFrame, "BOTTOMRIGHT", -36, 70)
        end
    else
        professionFrame:SetScale(1)
        professionFrame:SetPoint("CENTER")
    end

    professionSearchBox:ClearAllPoints()
    professionScrollBox:ClearAllPoints()
    if professionFrame.compendiumHost or (ProfessionsFrame and ProfessionsFrame:IsShown()) then
        local panel = professionSubTabs.panel
        if panel then
            local tabsLayout = not professionFrame.compendiumHost and TrainerSpells:GetTabLayout("professionLayout") == "tabs"
            panel:Show()
            professionSubTabs.bar:SetShown(not tabsLayout)
            professionSubTabs.title:Show()
            professionSubTabs.desc:Show()
            panel:ClearAllPoints()
            panel:SetPoint("TOPLEFT", professionFrame, "TOPLEFT", 8, -52)
            panel:SetPoint("BOTTOMRIGHT", professionFrame, "BOTTOMRIGHT", -8, 8)
            professionSubTabs.bar:ClearAllPoints()
            professionSubTabs.bar:SetPoint("BOTTOMLEFT", panel, "TOPLEFT", 56, -2)
            professionSubTabs.title:ClearAllPoints()
            professionSubTabs.title:SetPoint("TOPLEFT", professionSubTabs.bar, tabsLayout and "TOPLEFT" or "TOPRIGHT", tabsLayout and 0 or 12, 6)
            if professionPicker.dropdown then
                professionPicker.dropdown:ClearAllPoints()
                professionPicker.dropdown:SetPoint("BOTTOMRIGHT", panel, "TOPRIGHT", -2, 9)
                professionSubTabs.title:SetPoint("TOPRIGHT", professionPicker.dropdown, "TOPLEFT", -12, 1)
            else
                professionSubTabs.title:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -2, 36)
            end
            professionSubTabs.desc:ClearAllPoints()
            professionSubTabs.desc:SetPoint("TOPLEFT", professionSubTabs.title, "BOTTOMLEFT", 0, -3)
            professionSubTabs.desc:SetPoint("TOPRIGHT", professionSubTabs.title, "BOTTOMRIGHT", 0, -3)
            local sliderScale = professionRowHeightSlider:GetScale()
            professionSearchBox:SetPoint("TOPLEFT", panel, "TOPLEFT", 14, -8)
            professionSearchBox:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -300, -8)
            local spoilerFree = professionSubTabs.spoilerFree
            spoilerFree:ClearAllPoints()
            spoilerFree:SetPoint("LEFT", professionSearchBox, "RIGHT", 10, 0)
            spoilerFree:SetChecked(TrainerSpells_Character.professionSpoilerFree and true or false)
            spoilerFree:Show()
            professionRowHeightSlider:ClearAllPoints()
            professionRowHeightSlider:SetPoint("LEFT", spoilerFree.text, "RIGHT", 10 / sliderScale, 0)
            professionRowHeightSlider:SetPoint("RIGHT", panel, "TOPRIGHT", -30 / sliderScale, -18 / sliderScale)
            local listTop = -34
            professionSubTabs.HideListControls()
            local activeControls = not professionFrame.compendiumHost and professionSubTabs.GetActiveListControls() or nil
            if activeControls then
                activeControls:Show()
                activeControls:ClearAllPoints()
                activeControls:SetPoint("TOPLEFT", panel, "TOPLEFT", 14, -34)
                activeControls:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -14, -34)
                listTop = -66
            end
            professionScrollBox:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, listTop)
            professionScrollBox:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -20, 0)
            professionScrollBar:ClearAllPoints()
            professionScrollBar:SetPoint("TOPLEFT", panel, "TOPRIGHT", -16, listTop - 2)
            professionScrollBar:SetPoint("BOTTOMLEFT", panel, "BOTTOMRIGHT", -16, 8)
            panel.borderFrame:SetFrameLevel(professionScrollBox:GetFrameLevel() + 20)
            professionScrollBar:SetFrameLevel(panel.borderFrame:GetFrameLevel() + 1)
            if professionFrame.compendiumHost then
                professionSearchBox:Hide()
                spoilerFree:Hide()
                professionRowHeightSlider:ClearAllPoints()
                professionRowHeightSlider:SetPoint("TOPRIGHT", professionFrame, "TOPRIGHT", -24, -12)
                professionRowHeightSlider:SetWidth(168 / sliderScale)
                professionScrollBox:ClearAllPoints()
                professionScrollBox:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, -4)
                professionScrollBox:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -20, 0)
                professionScrollBar:ClearAllPoints()
                professionScrollBar:SetPoint("TOPLEFT", panel, "TOPRIGHT", -16, -6)
                professionScrollBar:SetPoint("BOTTOMLEFT", panel, "BOTTOMRIGHT", -16, 8)
            end
        else
            professionSearchBox:SetPoint("TOPLEFT", professionFrame, "TOPLEFT", 64, -6)
            professionSearchBox:SetPoint("TOPRIGHT", professionFrame, "TOPRIGHT", -10, -6)
            professionRowHeightSlider:ClearAllPoints()
            professionRowHeightSlider:SetPoint("TOPLEFT", professionSearchBox, "BOTTOMLEFT", 0, -9)
            professionRowHeightSlider:SetPoint("TOPRIGHT", professionSearchBox, "BOTTOMRIGHT", -24, -14)
            professionScrollBox:SetPoint("TOPLEFT", professionFrame, "TOPLEFT", 8, -54)
            professionScrollBox:SetPoint("BOTTOMRIGHT", professionFrame, "BOTTOMRIGHT", -26, 12)
        end
    elseif TrainerSpells:IsDragonflightUIEnabled() and DragonflightUIProfessionFrame and DragonflightUIProfessionFrame:IsShown() then
        professionSearchBox:SetPoint("TOPLEFT", professionFrame, "TOPLEFT", 80, 0)
        professionSearchBox:SetPoint("TOPRIGHT", professionFrame, "TOPRIGHT", -10, 0)
        PlaceTradeSkillList(8, -64)
        professionScrollBox:SetPoint("BOTTOMRIGHT", professionFrame, "BOTTOMRIGHT", -26, 12)
    elseif TrainerSpells:IsLeatrixWideProfessionEnabled() then
        local titleText = TradeSkillFrame and _G["TradeSkillFrameTitleText"]
        if titleText and professionFrame:GetTop() and titleText:GetBottom() then
            local topOffset = titleText:GetBottom() - professionFrame:GetTop() - 4
            professionSearchBox:SetPoint("TOPLEFT", professionFrame, "TOPLEFT", 66, topOffset)
            professionSearchBox:SetPoint("TOPRIGHT", professionFrame, "TOPRIGHT", -4, topOffset)
        else
            professionSearchBox:SetPoint("TOPLEFT", professionFrame, "TOPLEFT", 10, -6)
            professionSearchBox:SetPoint("TOPRIGHT", professionFrame, "TOPRIGHT", -30, -10)
        end

        PlaceTradeSkillList(0, -4)
        professionScrollBox:SetPoint("BOTTOMRIGHT", professionFrame, "BOTTOMRIGHT", -26, -12)
    else
        local titleText = TradeSkillFrame and _G["TradeSkillFrameTitleText"]
        if titleText and professionFrame:GetTop() and titleText:GetBottom() then
            local topOffset = titleText:GetBottom() - professionFrame:GetTop() - 4
            professionSearchBox:SetPoint("TOPLEFT", professionFrame, "TOPLEFT", 66, topOffset)
            professionSearchBox:SetPoint("TOPRIGHT", professionFrame, "TOPRIGHT", -4, topOffset)
        else
            professionSearchBox:SetPoint("TOPLEFT", professionFrame, "TOPLEFT", 10, -6)
            professionSearchBox:SetPoint("TOPRIGHT", professionFrame, "TOPRIGHT", -30, -6)
        end

        PlaceTradeSkillList(8, -4)
        professionScrollBox:SetPoint("BOTTOMRIGHT", professionFrame, "BOTTOMRIGHT", -26, 12)
    end
end

if TradeSkillFrame then hooksecurefunc(TradeSkillFrame, "SetScale", function() if classFrame:IsShown() then PositionProfessionFrame() end end) end
local function CreateTradeSkillTab(name, icon)
    local tab = CreateFrame("Button", name, UIParent)
    tab:SetSize(32, 32)
    tab:SetNormalTexture(icon)
    tab:SetHighlightTexture(130718, "ADD")
    tab:SetFrameStrata("HIGH")
    tab:SetFrameLevel(500)
    tab:Hide()
    local border = tab:CreateTexture(name .. "Border", "BACKGROUND")
    border:SetSize(64, 64)
    border:SetPoint("TOPLEFT", tab, "TOPLEFT", -3, 11)
    border:SetTexture(136831)
    local glow = tab:CreateTexture(nil, "OVERLAY")
    glow:SetSize(32, 32)
    glow:SetPoint("TOPLEFT", tab, "TOPLEFT", 0, 0)
    glow:SetTexture(130724)
    glow:SetBlendMode("ADD")
    glow:Hide()
    return tab, glow
end

local nativeTab, nativeTabGlow = CreateTradeSkillTab("TrainerSpellsTradeSkillNativeTab", "Interface\\Icons\\ability_kick")
local professionTab, professionTabGlow = CreateTradeSkillTab("TrainerSpellsTradeSkillProfessionTab", "Interface\\Icons\\INV_Misc_Book_09")
local recipeTab, recipeTabGlow = CreateTradeSkillTab("TrainerSpellsTradeSkillRecipeTab", "Interface\\Icons\\INV_Scroll_03")
local function PositionTradeSkillTabs()
    C_Timer.After(TrainerSpells:IsDragonflightUIEnabled() and 0.1 or 0, function()
        if TrainerSpells:IsDragonflightUIEnabled() and DragonflightUIProfessionFrame and DragonflightUIProfessionFrame:IsShown() then
            local scale = DragonflightUIProfessionFrame:GetScale()
            nativeTab:SetScale(scale)
            professionTab:SetScale(scale)
            recipeTab:SetScale(scale)
            nativeTab:ClearAllPoints()
            nativeTab:SetPoint("TOPLEFT", DragonflightUIProfessionFrame, "TOPRIGHT", 0, -60)
            professionTab:ClearAllPoints()
            professionTab:SetPoint("TOPLEFT", nativeTab, "BOTTOMLEFT", 0, -36)
            recipeTab:ClearAllPoints()
            recipeTab:SetPoint("TOPLEFT", TrainerSpells:IsTabEnabled("profession_skill") and professionTab or nativeTab, "BOTTOMLEFT", 0, -36)
        else
            if TradeSkillFrame then
                local scale = TradeSkillFrame:GetScale()
                nativeTab:SetScale(scale)
                professionTab:SetScale(scale)
                recipeTab:SetScale(scale)
                nativeTab:ClearAllPoints()
                nativeTab:SetPoint("TOPLEFT", TradeSkillFrame, "TOPRIGHT", -33, -60)
                professionTab:ClearAllPoints()
                professionTab:SetPoint("TOPLEFT", nativeTab, "BOTTOMLEFT", 0, -36)
                recipeTab:ClearAllPoints()
                recipeTab:SetPoint("TOPLEFT", TrainerSpells:IsTabEnabled("profession_skill") and professionTab or nativeTab, "BOTTOMLEFT", 0, -36)
            end
        end
    end)
end

local NATIVE_TRADESKILL_WIDGETS = {"TradeSkillSubClassDropdown", "TradeSkillInvSlotDropdown", "TradeSkillRankFrame", "TradeSkillRankFrameBorder"}
local function HideNativeTradeSkillWidgets()
    for _, name in ipairs(NATIVE_TRADESKILL_WIDGETS) do
        local widget = _G[name]
        if widget then widget:Hide() end
    end
end

local function ShowNativeTradeSkillWidgets()
    for _, name in ipairs(NATIVE_TRADESKILL_WIDGETS) do
        local widget = _G[name]
        if widget then widget:Show() end
    end
end

local TRADESKILL_VIEWS = {PROFESSION_VIEW_SKILL, PROFESSION_VIEW_RECIPES}
local function IsTradeSkillCombined()
    return TrainerSpells:GetTabLayout("professionLayout") ~= "tabs"
end

local function EnabledTradeSkillViews()
    local views = {}
    for _, mode in ipairs(TRADESKILL_VIEWS) do
        if IsProfessionViewEnabled(mode) then table.insert(views, mode) end
    end
    return views
end

local function ResolveTradeSkillView(mode)
    if not IsTradeSkillCombined() then return mode end
    if (professionViewMode == PROFESSION_VIEW_SKILL or professionViewMode == PROFESSION_VIEW_RECIPES) and IsProfessionViewEnabled(professionViewMode) then return professionViewMode end
    return EnabledTradeSkillViews()[1] or mode
end

local function UpdateTradeSkillTabs()
    local enabled = TrainerSpells:IsTabEnabled("professions") and #EnabledTradeSkillViews() > 0
    local combined = IsTradeSkillCombined()
    nativeTab:SetShown(enabled)
    professionTab:SetShown(enabled and (combined or IsProfessionViewEnabled(PROFESSION_VIEW_SKILL)))
    recipeTab:SetShown(enabled and not combined and IsProfessionViewEnabled(PROFESSION_VIEW_RECIPES))
end

local function SetTradeSkillView(mode)
    if professionFrame.compendiumHost then TrainerSpells:UndockCompendiumFrame(professionFrame) end
    if mode == PROFESSION_VIEW_SKILL or mode == PROFESSION_VIEW_RECIPES then
        professionViewMode = mode
        C_Timer.After(TrainerSpells:IsDragonflightUIEnabled() and 0.1 or 0, function()
            if professionFrame.compendiumHost then ShowNativeTradeSkillWidgets(); return end
            if TrainerSpells:IsDragonflightUIEnabled() and DragonflightUIProfessionFrame and DragonflightUIProfessionFrame:IsShown() then
                professionListBg:ClearAllPoints()
                professionListBg:SetPoint("TOPLEFT", professionFrame, "TOPLEFT", 4, -32)
                professionListBg:SetPoint("BOTTOMRIGHT", professionFrame, "BOTTOMRIGHT", 4, -2)
                SetProfessionListBgTexture()
                if DragonflightUIProfessionRankFrame then DragonflightUIProfessionRankFrame:Hide() end
            elseif TrainerSpells:IsLeatrixWideProfessionEnabled() then
                professionListBg:ClearAllPoints()
                professionListBg:SetPoint("TOPLEFT", professionFrame, "TOPLEFT", 0, -2)
                professionListBg:SetPoint("BOTTOMRIGHT", professionFrame, "BOTTOMRIGHT", -2, -16)
                SetProfessionListBgTexture()
            else
                professionListBg:ClearAllPoints()
                professionListBg:SetPoint("TOPLEFT", professionFrame, "TOPLEFT", 0, 0)
                professionListBg:SetPoint("BOTTOMRIGHT", professionFrame, "BOTTOMRIGHT", 0, 0)
                SetProfessionListBgTexture()
                professionListBg:Show()
                if TradeSkillFrameAvailableFilterCheckButton then TradeSkillFrameAvailableFilterCheckButton:Hide() end
                if TradeSearchInputBox then TradeSearchInputBox:Hide() end
            end

            PositionProfessionFrame()
            professionFrame:Show()
            nativeTabGlow:Hide()
            if IsTradeSkillCombined() then
                professionTabGlow:Show()
                recipeTabGlow:Hide()
            elseif mode == PROFESSION_VIEW_RECIPES then
                recipeTabGlow:Show()
                professionTabGlow:Hide()
            else
                professionTabGlow:Show()
                recipeTabGlow:Hide()
            end

            HideNativeTradeSkillWidgets()
            TrainerSpells_ProfessionRefresh()
        end)
    else
        professionFrame:Hide()
        professionTabGlow:Hide()
        recipeTabGlow:Hide()
        nativeTabGlow:Show()
        ShowNativeTradeSkillWidgets()
    end
end

nativeTab:SetScript("OnClick", function() SetTradeSkillView("native") end)
nativeTab:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText((GetTradeSkillLine and GetTradeSkillLine()) or TrainerSpells:Trans("LID_PROFESSIONS"))
    GameTooltip:Show()
end)

nativeTab:SetScript("OnLeave", GameTooltip_Hide)
professionTab:SetScript("OnClick", function() SetTradeSkillView(ResolveTradeSkillView(PROFESSION_VIEW_SKILL)) end)
professionTab:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(IsTradeSkillCombined() and "TrainerSpells" or TrainerSpells:Trans("LID_SKILL"))
    GameTooltip:Show()
end)

professionTab:SetScript("OnLeave", GameTooltip_Hide)
recipeTab:SetScript("OnClick", function() SetTradeSkillView(PROFESSION_VIEW_RECIPES) end)
recipeTab:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(TrainerSpells:Trans("LID_RECIPES"))
    GameTooltip:Show()
end)

recipeTab:SetScript("OnLeave", GameTooltip_Hide)
local tradeSkillViewIcons = {[PROFESSION_VIEW_SKILL] = "Interface\\Icons\\INV_Misc_Book_09", [PROFESSION_VIEW_RECIPES] = "Interface\\Icons\\INV_Scroll_03"}
local tradeSkillViewTitles = {[PROFESSION_VIEW_SKILL] = "LID_PROFESSION_FROMTRAINER", [PROFESSION_VIEW_RECIPES] = "LID_PROFESSION_OTHERRECIPES"}
tradeSkillViewBar.frame = CreateFrame("Frame", nil, professionFrame)
tradeSkillViewBar.frame:SetHeight(28)
tradeSkillViewBar.frame:Hide()
for _, mode in ipairs(TRADESKILL_VIEWS) do
    local button = CreateFrame("Button", nil, tradeSkillViewBar.frame)
    button:SetSize(26, 26)
    button:SetNormalTexture(tradeSkillViewIcons[mode])
    button:SetHighlightTexture(130718, "ADD")
    button.selected = button:CreateTexture(nil, "OVERLAY")
    button.selected:SetAllPoints(button)
    button.selected:SetTexture(130724)
    button.selected:SetBlendMode("ADD")
    button.selected:Hide()
    button:SetScript("OnClick", function() SetTradeSkillView(mode) end)
    button:SetScript("OnEnter", function(sel)
        GameTooltip:SetOwner(sel, "ANCHOR_RIGHT")
        GameTooltip:SetText(TrainerSpells:Trans(tradeSkillViewTitles[mode]))
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", GameTooltip_Hide)
    tradeSkillViewBar.buttons[mode] = button
end

function tradeSkillViewBar.Update(x, y)
    local bar = tradeSkillViewBar.frame
    local shown = IsTradeSkillCombined() and #EnabledTradeSkillViews() > 1 and TradeSkillFrame ~= nil and TradeSkillFrame:IsShown()
    bar:SetShown(shown)
    if not shown then return 0 end
    bar:ClearAllPoints()
    bar:SetPoint("TOPLEFT", professionFrame, "TOPLEFT", x, y)
    bar:SetPoint("TOPRIGHT", professionFrame, "TOPRIGHT", -26, y)
    local previous
    for _, mode in ipairs(TRADESKILL_VIEWS) do
        local button = tradeSkillViewBar.buttons[mode]
        local enabled = IsProfessionViewEnabled(mode)
        button:SetShown(enabled)
        button:ClearAllPoints()
        if enabled then
            if previous then button:SetPoint("LEFT", previous, "RIGHT", 4, 0) else button:SetPoint("LEFT", bar, "LEFT", 0, 0) end
            previous = button
        end
        button.selected:SetShown(mode == professionViewMode)
    end
    return -32
end

local tradeSkillHooksInstalled = false
local function EnsureTradeSkillHooksInstalled()
    if tradeSkillHooksInstalled or not TradeSkillFrame then return end
    tradeSkillHooksInstalled = true
    TradeSkillFrame:HookScript("OnShow", function()
        PositionTradeSkillTabs()
        UpdateTradeSkillTabs()
        SetTradeSkillView("native")
    end)

    TradeSkillFrame:HookScript("OnHide", function()
        if professionFrame.compendiumHost then return end
        professionFrame:Hide()
        professionTabGlow:Hide()
        recipeTabGlow:Hide()
        nativeTabGlow:Hide()
        nativeTab:Hide()
        professionTab:Hide()
        recipeTab:Hide()
        ShowNativeTradeSkillWidgets()
    end)

    hooksecurefunc(TradeSkillFrame, "SetScale", function()
        PositionTradeSkillTabs()
        if professionFrame:IsShown() then PositionProfessionFrame() end
    end)

    if TradeSkillFrame:IsShown() then
        PositionTradeSkillTabs()
        UpdateTradeSkillTabs()
        SetTradeSkillView("native")
    end

    C_Timer.After(4, function()
        for i = 1, 4 do
            local t = _G["DragonflightUIProfessionFrameTabButton" .. i]
            if t then t:HookScript("OnClick", function() SetTradeSkillView("native") end) end
        end

        if DragonflightUIProfessionFrame then hooksecurefunc(DragonflightUIProfessionFrame, "SetScale", function() if professionFrame:IsShown() then PositionProfessionFrame() end end) end
    end)
end

local professionsFrameHooksInstalled = false
local professionsModeTabContainer
local professionsModeTabs = {}
local professionsViewTabs = {}
local professionsModeActive = false
local professionsFrameUsesSideTabs = false
local professionsClosePending = false
local professionsRestorePending = false
local function IsProfessionsCombatLocked()
    return InCombatLockdown and InCombatLockdown()
end

local function IsProfessionsTabsLayout()
    return TrainerSpells:GetTabLayout("professionLayout") == "tabs"
end

local function GetProfessionsActiveTabs()
    local tabs = {}
    if IsProfessionsTabsLayout() then
        for _, view in ipairs(PROFESSION_ALL_VIEWS) do
            if professionsViewTabs[view.mode] and IsProfessionViewEnabled(view.mode) then table.insert(tabs, professionsViewTabs[view.mode]) end
        end
    elseif professionsModeTabs.addon then
        table.insert(tabs, professionsModeTabs.addon)
    end
    return tabs
end

local function GetProfessionsActiveTabBounds()
    if IsProfessionsTabsLayout() then
        local firstTab, lastTab
        for _, view in ipairs(PROFESSION_ALL_VIEWS) do
            local tab = professionsViewTabs[view.mode]
            if tab and IsProfessionViewEnabled(view.mode) then
                if not firstTab then firstTab = tab end
                lastTab = tab
            end
        end
        return firstTab, lastTab
    end
    return professionsModeTabs.addon, professionsModeTabs.addon
end

local function UpdateProfessionsTabsCombatState()
    local locked = IsProfessionsCombatLocked()
    for _, list in ipairs({professionsModeTabs, professionsViewTabs}) do
        for _, tab in pairs(list) do
            tab.combatLocked = locked
            tab:SetAlpha(locked and 0.5 or 1)
            if tab.Icon and tab.Icon.SetDesaturated then tab.Icon:SetDesaturated(locked) end
        end
    end
end

professionSubTabs.foreignSideTabs = setmetatable({}, {__mode = "k"})

function professionSubTabs.IsNativeSideTab(frame)
    if not frame or not ProfessionsFrame then return false end
    if frame == ProfessionsFrame.ProfessionsOverviewTab then return true end
    for _, tab in ipairs(ProfessionsFrame.rightProfessionTabs or {}) do
        if frame == tab then return true end
    end
    return false
end

function professionSubTabs.IsRestrictedRegion(frame)
    if not frame then return true end
    if type(frame.IsForbidden) == "function" and frame:IsForbidden() then return true end
    if type(frame.IsAnchoringRestricted) == "function" and frame:IsAnchoringRestricted() then return true end
    return false
end

function professionSubTabs.SafeGetNumPoints(frame)
    if professionSubTabs.IsRestrictedRegion(frame) or type(frame.GetNumPoints) ~= "function" then return 0 end
    local ok, count = pcall(frame.GetNumPoints, frame)
    if not ok or type(count) ~= "number" or TrainerSpells:IsSecret(count) then return 0 end
    return count
end

function professionSubTabs.SafeGetPoint(frame, index)
    if professionSubTabs.IsRestrictedRegion(frame) or type(frame.GetPoint) ~= "function" then return nil end
    local ok, point, relativeTo, relativePoint, x, y = pcall(frame.GetPoint, frame, index)
    if not ok then return nil end
    if relativeTo and TrainerSpells:IsSecret(relativeTo) then relativeTo = nil end
    return point, relativeTo, relativePoint, x, y
end

function professionSubTabs.SafeGetRectMetrics(frame)
    if professionSubTabs.IsRestrictedRegion(frame) or type(frame.GetLeft) ~= "function" or type(frame.GetBottom) ~= "function" or type(frame.GetWidth) ~= "function" or type(frame.GetHeight) ~= "function" then return nil end
    local okL, left = pcall(frame.GetLeft, frame)
    local okB, bottom = pcall(frame.GetBottom, frame)
    local okW, width = pcall(frame.GetWidth, frame)
    local okH, height = pcall(frame.GetHeight, frame)
    if not (okL and okB and okW and okH) then return nil end
    if type(left) ~= "number" or type(bottom) ~= "number" or type(width) ~= "number" or type(height) ~= "number" then return nil end
    if TrainerSpells:IsSecret(left) or TrainerSpells:IsSecret(bottom) or TrainerSpells:IsSecret(width) or TrainerSpells:IsSecret(height) then return nil end
    local scale = 1
    if type(frame.GetEffectiveScale) == "function" then
        local okS, effectiveScale = pcall(frame.GetEffectiveScale, frame)
        if not okS or type(effectiveScale) ~= "number" or TrainerSpells:IsSecret(effectiveScale) then return nil end
        scale = effectiveScale
    end
    return left, bottom, width, height, scale
end

function professionSubTabs.IsOwnSideTab(frame, depth)
    if not frame or depth > 10 then return false end
    if frame == professionsModeTabs.addon or frame == professionFrame then return true end
    for _, tab in pairs(professionsViewTabs) do
        if frame == tab then return true end
    end
    if professionSubTabs.IsRestrictedRegion(frame) then return false end
    local numPoints = professionSubTabs.SafeGetNumPoints(frame)
    for index = 1, numPoints do
        local _, relativeTo = professionSubTabs.SafeGetPoint(frame, index)
        if relativeTo and relativeTo ~= ProfessionsFrame and relativeTo ~= UIParent and professionSubTabs.IsOwnSideTab(relativeTo, depth + 1) then return true end
    end
    return false
end

function professionSubTabs.IsAnchoredToProfessions(frame, depth)
    if not frame or depth > 10 then return false end
    if frame == ProfessionsFrame or (ProfessionsFrameTabSideBar and frame == ProfessionsFrameTabSideBar) or professionSubTabs.IsNativeSideTab(frame) then return true end
    if professionSubTabs.IsRestrictedRegion(frame) then return false end
    local parent = frame.GetParent and frame:GetParent()
    for _ = 1, 5 do
        if not parent or parent == UIParent then break end
        if parent == ProfessionsFrame or (ProfessionsFrameTabSideBar and parent == ProfessionsFrameTabSideBar) then return true end
        if parent.IsForbidden and parent:IsForbidden() then break end
        parent = parent.GetParent and parent:GetParent()
    end
    local numPoints = professionSubTabs.SafeGetNumPoints(frame)
    for index = 1, numPoints do
        local _, relativeTo = professionSubTabs.SafeGetPoint(frame, index)
        if relativeTo and relativeTo ~= UIParent and professionSubTabs.IsAnchoredToProfessions(relativeTo, depth + 1) then return true end
    end
    return false
end

function professionSubTabs.IsSideTabCandidate(frame)
    if not frame or not ProfessionsFrame or professionSubTabs.IsRestrictedRegion(frame) then return false end
    if frame == ProfessionsFrame.CloseButton or frame == ProfessionsFrame.MaximizeMinimize or frame == ProfessionsFrame.TabIndicators then return false end
    if frame == ProfessionsFrame.BookPage or frame == ProfessionsFrame.CraftingPage or frame == ProfessionsFrame.SpecPage or frame == ProfessionsFrame.OrdersPage then return false end
    local indicators = ProfessionsFrame.TabIndicators
    if indicators then
        local parent = frame.GetParent and frame:GetParent()
        for _ = 1, 5 do
            if not parent then break end
            if parent == indicators then return false end
            if parent.IsForbidden and parent:IsForbidden() then break end
            parent = parent.GetParent and parent:GetParent()
        end
    end
    if frame.Icon ~= nil then return true end
    if frame.IsObjectType and frame:IsObjectType("Button") then return true end
    return frame.HasScript and frame:HasScript("OnMouseUp") and frame:GetScript("OnMouseUp") ~= nil or false
end

function professionSubTabs.FindForeignSideTab(lastTab, extraIsOwn)
    local refLeft, refBottom, _, _, refScale = professionSubTabs.SafeGetRectMetrics(lastTab)
    if not refLeft or not refBottom then return nil end
    refLeft, refBottom = refLeft * refScale, refBottom * refScale
    local found, foundBottom = nil, refBottom
    local seen = {}
    if not extraIsOwn then wipe(professionSubTabs.foreignSideTabs) end

    local function Consider(child, requireProfessionsAnchor)
        if not child or seen[child] or child == lastTab or professionSubTabs.IsRestrictedRegion(child) then return end
        seen[child] = true
        local okS, shown = pcall(child.IsShown, child)
        if not okS or TrainerSpells:IsSecret(shown) or not shown then return end
        if type(child.IsVisible) == "function" then
            local okV, visible = pcall(child.IsVisible, child)
            if not okV or TrainerSpells:IsSecret(visible) or not visible then return end
        end
        if professionSubTabs.IsNativeSideTab(child) or (extraIsOwn and extraIsOwn(child)) then return end
        if not professionSubTabs.IsSideTabCandidate(child) then return end
        if professionSubTabs.IsOwnSideTab(child, 0) then return end
        if requireProfessionsAnchor and not professionSubTabs.IsAnchoredToProfessions(child, 0) then return end
        local left, bottom, width, height, scale = professionSubTabs.SafeGetRectMetrics(child)
        if not left or width < 16 or width > 64 or height < 16 or height > 64 then return end
        local cLeft, cBottom = left * scale, bottom * scale
        if math.abs(cLeft - refLeft) <= 16 * refScale and cBottom < refBottom then
            if not extraIsOwn then professionSubTabs.foreignSideTabs[child] = true end
            if cBottom < foundBottom then found, foundBottom = child, cBottom end
        end
    end

    if ProfessionsFrame then
        for _, child in ipairs({ProfessionsFrame:GetChildren()}) do
            pcall(Consider, child, false)
            if child ~= ProfessionsFrame.BookPage and child ~= ProfessionsFrame.CraftingPage and child ~= ProfessionsFrame.SpecPage and child ~= ProfessionsFrame.OrdersPage and child ~= ProfessionsFrame.TabIndicators and child ~= professionFrame and not professionSubTabs.IsRestrictedRegion(child) and type(child.IsShown) == "function" and child:IsShown() then
                for _, nested in ipairs({child:GetChildren()}) do
                    pcall(Consider, nested, false)
                end
            end
        end
    end

    if ProfessionsFrameTabSideBar and not professionSubTabs.IsRestrictedRegion(ProfessionsFrameTabSideBar) then
        for _, child in ipairs(ProfessionsFrameTabSideBar.Tabs or {}) do pcall(Consider, child, false) end
        for _, child in ipairs({ProfessionsFrameTabSideBar:GetChildren()}) do pcall(Consider, child, false) end
    end

    if UIParent then
        for _, child in ipairs({UIParent:GetChildren()}) do
            pcall(Consider, child, true)
        end
    end

    return found
end
TrainerSpells.FindForeignProfessionsSideTab = professionSubTabs.FindForeignSideTab

local function PositionProfessionsFrameModeTabs()
    if not ProfessionsFrame then return end
    if TrainerSpells.IsClassicUIForeverProfessions and TrainerSpells:IsClassicUIForeverProfessions() then return end
    if not professionsModeTabs.addon then return end
    local lastTab = nil
    if professionsFrameUsesSideTabs then
        lastTab = ProfessionsFrame.ProfessionsOverviewTab
        for _, tab in ipairs(ProfessionsFrame.rightProfessionTabs) do
            if tab:IsShown() then lastTab = tab end
        end
        local ok, foreign = pcall(professionSubTabs.FindForeignSideTab, lastTab)
        if ok and foreign then lastTab = foreign end
    end
    for _, list in ipairs({professionsModeTabs, professionsViewTabs}) do
        for _, tab in pairs(list) do tab:ClearAllPoints() end
    end
    local previous = nil
    if professionsFrameUsesSideTabs then
        for _, tab in ipairs(GetProfessionsActiveTabs()) do
            if previous then
                tab:SetPoint("TOPLEFT", previous, "BOTTOMLEFT", 0, -2)
            else
                tab:SetPoint("TOPLEFT", lastTab, "BOTTOMLEFT", 0, -16)
            end
            previous = tab
        end
    else
        professionsModeTabContainer:ClearAllPoints()
        professionsModeTabContainer:SetPoint("LEFT", ProfessionsFrame.TabSystem, "RIGHT", 20, 0)
        for _, tab in ipairs(GetProfessionsActiveTabs()) do
            if previous then
                tab:SetPoint("LEFT", previous, "RIGHT", 1, 0)
            else
                tab:SetPoint("LEFT", professionsModeTabContainer, "LEFT", 0, 0)
            end
            previous = tab
        end
    end
end

local function SetProfessionsModeTabSelected(tab, selected)
    if tab.SetTabSelected then
        tab:SetTabSelected(selected)
    else
        tab:SetChecked(selected)
    end
end

local function UpdateProfessionsViewTabSelection()
    for mode, tab in pairs(professionsViewTabs) do
        SetProfessionsModeTabSelected(tab, professionsModeActive and professionViewMode == mode)
    end
end
professionSubTabs.UpdateModeTabs = UpdateProfessionsViewTabSelection

professionSubTabs.hiddenPageAlpha = {}
professionSubTabs.hiddenPageMouse = {}
function professionSubTabs.CollectNativePages()
    local pages = {}
    local seen = {}
    local function Add(page)
        if page and not seen[page] then
            seen[page] = true
            table.insert(pages, page)
        end
    end
    if ProfessionsFrame then
        if ProfessionsFrame.Pages then
            for _, page in ipairs(ProfessionsFrame.Pages) do Add(page) end
        end
        Add(ProfessionsFrame.BookPage)
        Add(ProfessionsFrame.CraftingPage)
        Add(ProfessionsFrame.SpecPage)
        Add(ProfessionsFrame.OrdersPage)
    end
    return pages
end

function professionSubTabs.HideNativePages()
    for _, page in ipairs(professionSubTabs.CollectNativePages()) do
        if professionSubTabs.hiddenPageAlpha[page] == nil then
            professionSubTabs.hiddenPageAlpha[page] = page:GetAlpha()
        end
        page:SetAlpha(0)
    end
    local crafting = ProfessionsFrame and ProfessionsFrame.CraftingPage
    if crafting and not IsProfessionsCombatLocked() then
        for _, key in ipairs({"RankBar", "CraftingOutputLog", "MinimizedSearchResults"}) do
            local child = crafting[key]
            if child and child.IsMouseEnabled and child:IsMouseEnabled() and not professionSubTabs.hiddenPageMouse[child] then
                professionSubTabs.hiddenPageMouse[child] = true
                child:EnableMouse(false)
            end
        end
    end
    if GameTooltip and GameTooltip:IsShown() then
        local owner = GameTooltip:GetOwner()
        if owner and owner ~= professionFrame and not professionSubTabs.IsOwnSideTab(owner, 0) then
            local parent = owner
            for _ = 1, 20 do
                if not parent or parent == professionFrame then break end
                if professionSubTabs.hiddenPageAlpha[parent] ~= nil then
                    GameTooltip:Hide()
                    break
                end
                parent = parent:GetParent()
            end
        end
    end
end

local function RestoreProfessionsFramePage()
    for page, alpha in pairs(professionSubTabs.hiddenPageAlpha) do
        page:SetAlpha(alpha)
    end
    wipe(professionSubTabs.hiddenPageAlpha)
    if next(professionSubTabs.hiddenPageMouse) then
        if IsProfessionsCombatLocked() then
            professionsRestorePending = true
        else
            professionsRestorePending = false
            for child in pairs(professionSubTabs.hiddenPageMouse) do
                child:EnableMouse(true)
            end
            wipe(professionSubTabs.hiddenPageMouse)
        end
    else
        professionsRestorePending = false
    end
end

function professionSubTabs.SetNativeSystemTabsVisual(showSelection)
    if professionsFrameUsesSideTabs or not (ProfessionsFrame and ProfessionsFrame.TabSystem and ProfessionsFrame.TabSystem.tabs) then return end
    for _, tab in ipairs(ProfessionsFrame.TabSystem.tabs) do
        local isSelected = showSelection and tab.isSelected and true or false
        local active = tab.squareMode and {"SquareBackgroundActive", "SquareBackgroundActiveGlow"} or {"LeftActive", "MiddleActive", "RightActive"}
        local inactive = tab.squareMode and {"SquareBackground"} or {"Left", "Middle", "Right"}
        for _, key in ipairs(active) do if tab[key] then tab[key]:SetShown(isSelected) end end
        for _, key in ipairs(inactive) do if tab[key] then tab[key]:SetShown(not isSelected) end end
        tab:SetEnabled(not isSelected and not (tab.IsForceDisabled and tab:IsForceDisabled()))
    end
end

local function CloseProfessionsFrameView()
    if professionFrame.compendiumHost then return end
    local wasOpen = professionsModeActive
    RestoreProfessionsFramePage()
    professionsClosePending = false
    professionsModeActive = false
    professionSubTabs.UnhookForeignSideTabs()
    professionPicker.SetHeaderActive(false)
    professionFrame:Hide()
    for _, tab in pairs(professionsModeTabs) do
        SetProfessionsModeTabSelected(tab, false)
    end
    UpdateProfessionsViewTabSelection()
    if wasOpen then professionSubTabs.SetNativeSystemTabsVisual(true) end
end

function professionSubTabs.IsForeignSideTabClick(frame)
    local parent = frame
    for _ = 1, 20 do
        if not parent or (parent.IsForbidden and parent:IsForbidden()) or parent == professionFrame or professionSubTabs.IsOwnSideTab(parent, 0) then return false end
        if professionSubTabs.foreignSideTabs[parent] then return true end
        parent = parent.GetParent and parent:GetParent()
    end
    return false
end

function professionSubTabs.IsForeignControl(frame)
    if not frame or (frame.IsForbidden and frame:IsForbidden()) or frame == ProfessionsFrame or frame == ProfessionsFrame.CloseButton or frame == ProfessionsFrame.MaximizeMinimize then return false end
    if not (frame.IsObjectType and (frame:IsObjectType("Button") or frame:HasScript("OnMouseUp") and frame:GetScript("OnMouseUp"))) then return false end
    local parent = frame
    for _ = 1, 20 do
        if not parent or (parent.IsForbidden and parent:IsForbidden()) or parent == professionFrame or parent == ProfessionsFrame.MaximizeMinimize or professionSubTabs.IsOwnSideTab(parent, 0) or (parent:GetName() or ""):find("^TrainerSpells") then return false end
        if parent == ProfessionsFrame or parent == ProfessionsFrameTabSideBar or professionSubTabs.foreignSideTabs[parent] then return true end
        parent = parent.GetParent and parent:GetParent()
    end
    return false
end

professionSubTabs.foreignClickWatcher = CreateFrame("Frame")
professionSubTabs.foreignClickWatcher:SetScript("OnEvent", function(_, event, button)
    if not professionsModeActive then
        professionSubTabs.UnhookForeignSideTabs()
        return
    end
    if button ~= "LeftButton" then return end
    local foci = GetMouseFoci and GetMouseFoci() or {GetMouseFocus and GetMouseFocus()}
    local check = event == "GLOBAL_MOUSE_DOWN" and professionSubTabs.IsForeignSideTabClick or professionSubTabs.IsForeignControl
    for _, focus in ipairs(foci) do
        if check(focus) then
            CloseProfessionsFrameView()
            return
        end
    end
end)

function professionSubTabs.HookForeignSideTabs()
    professionSubTabs.foreignClickWatcher:RegisterEvent("GLOBAL_MOUSE_DOWN")
    professionSubTabs.foreignClickWatcher:RegisterEvent("GLOBAL_MOUSE_UP")
end

function professionSubTabs.UnhookForeignSideTabs()
    professionSubTabs.foreignClickWatcher:UnregisterEvent("GLOBAL_MOUSE_DOWN")
    professionSubTabs.foreignClickWatcher:UnregisterEvent("GLOBAL_MOUSE_UP")
end

local professionsCombatWatcher = CreateFrame("Frame")
professionsCombatWatcher:RegisterEvent("PLAYER_REGEN_DISABLED")
professionsCombatWatcher:RegisterEvent("PLAYER_REGEN_ENABLED")
professionsCombatWatcher:SetScript("OnEvent", function(_, event)
    UpdateProfessionsTabsCombatState()
    if event ~= "PLAYER_REGEN_ENABLED" then return end
    if professionsRestorePending then RestoreProfessionsFramePage() end
    if professionsClosePending then CloseProfessionsFrameView() end
end)

local function OpenProfessionsFrameView(mode)
    if professionFrame.compendiumHost then TrainerSpells:UndockCompendiumFrame(professionFrame) end
    if IsProfessionsCombatLocked() then
        if UIErrorsFrame and ERR_NOT_IN_COMBAT then UIErrorsFrame:AddMessage(ERR_NOT_IN_COMBAT, 1, 0.1, 0.1) end
        return
    end

    if mode and TrainerSpells_Character then TrainerSpells_Character.professionView = mode end
    professionViewMode = professionSubTabs.GetSavedView()
    professionPicker.Reset()
    if Archivist and Archivist.IsProfessionsPageOpen and Archivist.CloseProfessionsPage and Archivist.IsProfessionsPageOpen() then
        Archivist.CloseProfessionsPage()
    end
    professionsModeActive = true
    professionSubTabs.HideNativePages()

    if professionsFrameUsesSideTabs or professionSubTabs.panel then
        professionListBg:Hide()
    else
        professionListBg:ClearAllPoints()
        professionListBg:SetAllPoints(professionFrame)
        SetProfessionListBgTexture()
        professionListBg:Show()
    end

    TrainerSpells:CancelPrewarm(professionFrame)
    PositionProfessionFrame()
    professionFrame:Show()
    for _, tab in pairs(professionsModeTabs) do
        SetProfessionsModeTabSelected(tab, true)
    end
    UpdateProfessionsViewTabSelection()

    if professionsFrameUsesSideTabs then
        professionSubTabs.HookForeignSideTabs()
        ProfessionsFrame.ProfessionsOverviewTab:SetChecked(false)
        for _, tab in ipairs(ProfessionsFrame.rightProfessionTabs) do
            tab:SetChecked(false)
        end
    else
        professionSubTabs.SetNativeSystemTabsVisual(false)
    end

    professionPicker.SetHeaderActive(true)
    if professionPicker.dropdown then
        professionPicker.dropdown:SetFrameLevel(professionFrame:GetFrameLevel() + 50)
        professionPicker.ApplyInputMode()
    end

    professionSubTabs.Update()
    TrainerSpells:ScheduleProfessionRefresh()
end

local function IsTradeSkillAddonEnabled()
    return TrainerSpells:IsTabEnabled("professions") and (IsProfessionViewEnabled(PROFESSION_VIEW_SKILL) or IsProfessionViewEnabled(PROFESSION_VIEW_RECIPES))
end

local function IsProfessionsFrameAddonEnabled()
    if TrainerSpells.IsClassicUIForeverProfessions and TrainerSpells:IsClassicUIForeverProfessions() then return false end
    return TrainerSpells:IsTabEnabled("professions") and TrainerSpells:HasProfessionTabs()
end

local function ShowTradeSkillTabs()
    UpdateTradeSkillTabs()
end

local function ShowProfessionsModeTabs()
    local enabled = IsProfessionsFrameAddonEnabled() and ProfessionsFrame ~= nil and ProfessionsFrame:IsShown()
    local tabsLayout = IsProfessionsTabsLayout()
    if professionsModeTabs.addon then professionsModeTabs.addon:SetShown(enabled and not tabsLayout) end
    for mode, tab in pairs(professionsViewTabs) do
        tab:SetShown(enabled and tabsLayout and IsProfessionViewEnabled(mode))
    end
end

local function ApplyProfessionTabSettings()
    PROFESSION_SUB_VIEWS = TrainerSpells:FilterTabViews(PROFESSION_ALL_VIEWS, "profession_")
    if professionSubTabs.bar then
        for index, view in ipairs(PROFESSION_ALL_VIEWS) do
            professionSubTabs.bar:SetTabShown(index, IsProfessionViewEnabled(view.mode))
        end
    end

    local modeEnabled = IsProfessionViewEnabled(professionViewMode)
    if not modeEnabled and PROFESSION_SUB_VIEWS[1] then professionViewMode = PROFESSION_SUB_VIEWS[1].mode end
    if TradeSkillFrame and TradeSkillFrame:IsShown() then
        PositionTradeSkillTabs()
        ShowTradeSkillTabs()
        if professionFrame:IsShown() and not professionFrame.compendiumHost then
            if not IsTradeSkillAddonEnabled() or not modeEnabled then SetTradeSkillView("native") else SetTradeSkillView(ResolveTradeSkillView(professionViewMode)) end
        end
    end

    local professionsEnabled = IsProfessionsFrameAddonEnabled()
    ShowProfessionsModeTabs()
    if ProfessionsFrame and professionsFrameHooksInstalled then PositionProfessionsFrameModeTabs() end
    if professionsModeActive then
        if not professionsEnabled then
            RestoreProfessionsFramePage()
            CloseProfessionsFrameView()
        else
            PositionProfessionFrame()
            UpdateProfessionsViewTabSelection()
            if not modeEnabled then TrainerSpells_ProfessionRefresh() end
        end
    end

    professionSubTabs.Update()
end

TrainerSpells:OnTabSettingsChanged(ApplyProfessionTabSettings)
local function CreateProfessionsFrameSystemTab(tabID, text, icon, mode)
    local tab = TrainerSpells:CreateIconTabButton(professionsModeTabContainer, icon, text, function(self) if not self.combatLocked then OpenProfessionsFrameView(mode) end end)
    tab.tabID = tabID
    tab:Show()
    if mode then professionsViewTabs[mode] = tab else professionsModeTabs.addon = tab end
    return tab
end

local function CreateProfessionsFrameSideTab(name, text, icon, mode)
    local tab = CreateFrame("Frame", name, ProfessionsFrame, "LargeSideTabButtonTemplate")
    tab:SetFrameLevel(ProfessionsFrame:GetFrameLevel() + 200)
    tab:EnableMouse(true)
    tab.Icon:SetTexture(icon)
    tab.Icon:SetSize(30, 30)
    tab.Icon:SetTexCoord(0.03125, 0.96875, 0.03125, 0.96875)
    tab.tooltipText = text
    tab:SetFillToInterior(true)
    tab:SetChecked(false)
    tab:SetCustomOnMouseUpHandler(function(self, button, upInside) if button == "LeftButton" and upInside and not self.combatLocked then OpenProfessionsFrameView(mode) end end)
    tab:Show()
    if mode then professionsViewTabs[mode] = tab else professionsModeTabs.addon = tab end
    return tab
end

local function InstallProfessionsFrameShoulderTabs()
    local indicators = ProfessionsFrame.TabIndicators
    if not (indicators and indicators.RightTabButton and IsKeyDown) then return end
    local driver = TrainerSpells.CreateDetachedFrame("Frame", ProfessionsFrame)
    local leftButton = CreateFrame("Button", "TrainerSpellsProfessionsShoulderLeft", UIParent)
    leftButton:SetSize(1, 1)
    leftButton:SetPoint("BOTTOMRIGHT", UIParent, "TOPLEFT", -10, 10)
    leftButton:EnableMouse(false)
    leftButton:RegisterForClicks("AnyDown")
    leftButton:SetScript("OnClick", function()
        if not professionsModeActive or IsProfessionsCombatLocked() then return end
        if IsProfessionsTabsLayout() then
            for index, view in ipairs(PROFESSION_SUB_VIEWS) do
                if view.mode == professionViewMode and index > 1 then
                    OpenProfessionsFrameView(PROFESSION_SUB_VIEWS[index - 1].mode)
                    return
                end
            end
        end
        local tab = indicators.visibleTabs and indicators.visibleTabs[indicators.currentIndex]
        CloseProfessionsFrameView()
        if tab and tab.SetChecked then tab:SetChecked(true) end
    end)

    local leftBinding = "CLICK TrainerSpellsProfessionsShoulderLeft:LeftButton"
    local leftBound = false
    local function UpdateLeftBinding(active)
        if InCombatLockdown() then return end
        if active then
            if GetBindingAction("PADLSHOULDER", true) ~= leftBinding then SetOverrideBindingClick(leftButton, true, "PADLSHOULDER", leftButton:GetName(), "LeftButton") end
            leftBound = true
        elseif leftBound then
            ClearOverrideBindings(leftButton)
            leftBound = false
        end
    end

    driver:SetScript("OnHide", function() UpdateLeftBinding(false) end)
    local rightHeld, previousIndex = false, nil
    driver:SetScript("OnShow", function()
        rightHeld = IsKeyDown("PADRSHOULDER") and true or false
        previousIndex = nil
    end)

    driver:SetScript("OnUpdate", function()
        if not indicators:IsVisible() then
            if leftBound then UpdateLeftBinding(false) end
            rightHeld = false
            previousIndex = nil
            return
        end

        local down = IsKeyDown("PADRSHOULDER") and true or false
        local pressed = down and not rightHeld
        rightHeld = down
        local indexBefore = previousIndex
        previousIndex = indicators.currentIndex
        local firstTab, lastTab = GetProfessionsActiveTabBounds()
        local visible = firstTab and firstTab:IsShown()
        UpdateLeftBinding(visible and professionsModeActive)
        if not visible then return end
        local rightButton = indicators.RightTabButton
        if select(2, professionSubTabs.SafeGetPoint(rightButton, 1)) ~= lastTab then
            rightButton:ClearAllPoints()
            rightButton:SetPoint("TOP", lastTab, "BOTTOM", 0, 0)
        end

        local tabsLayout = IsProfessionsTabsLayout()
        if pressed and professionsModeActive and tabsLayout and not firstTab.combatLocked then
            for index, view in ipairs(PROFESSION_SUB_VIEWS) do
                if view.mode == professionViewMode and PROFESSION_SUB_VIEWS[index + 1] then
                    OpenProfessionsFrameView(PROFESSION_SUB_VIEWS[index + 1].mode)
                    break
                end
            end
            return
        end

        local lastIndex = indicators.visibleTabs and #indicators.visibleTabs or 0
        if pressed and not professionsModeActive and not indicators.isLocked and lastIndex > 0 and indexBefore == lastIndex and indicators.currentIndex == lastIndex then
            C_Timer.After(0.05, function()
                if indicators.currentIndex == indexBefore and not professionsModeActive and ProfessionsFrame:IsVisible() and not firstTab.combatLocked then
                    OpenProfessionsFrameView(tabsLayout and PROFESSION_SUB_VIEWS[1] and PROFESSION_SUB_VIEWS[1].mode or nil)
                end
            end)
        end
    end)
end

function professionSubTabs.SchedulePositionTabs()
    if professionSubTabs.positionQueued then return end
    professionSubTabs.positionQueued = true
    C_Timer.After(0, function()
        if ProfessionsFrame and ProfessionsFrame:IsShown() then PositionProfessionsFrameModeTabs() end
        C_Timer.After(0, function()
            professionSubTabs.positionQueued = false
            if ProfessionsFrame and ProfessionsFrame:IsShown() then PositionProfessionsFrameModeTabs() end
        end)
    end)
end

function professionSubTabs.SyncAnchorIfNeeded()
    if not (professionsFrameUsesSideTabs and ProfessionsFrame and ProfessionsFrame:IsShown()) then return end
    if TrainerSpells.IsClassicUIForeverProfessions and TrainerSpells:IsClassicUIForeverProfessions() then return end
    local activeTabs = GetProfessionsActiveTabs()
    local firstTab = activeTabs[1]
    if not (firstTab and firstTab:IsShown()) then return end
    local lastTab = ProfessionsFrame.ProfessionsOverviewTab
    for _, tab in ipairs(ProfessionsFrame.rightProfessionTabs) do
        if tab:IsShown() then lastTab = tab end
    end
    local ok, foreign = pcall(professionSubTabs.FindForeignSideTab, lastTab)
    local target = ok and foreign or lastTab
    local _, currentAnchor = professionSubTabs.SafeGetPoint(firstTab, 1)
    if currentAnchor ~= target then PositionProfessionsFrameModeTabs() end
end

function professionSubTabs.InstallAnchorWatcher()
    if professionSubTabs.anchorWatcher or not ProfessionsFrame then return end
    local watcher = TrainerSpells.CreateDetachedFrame("Frame", ProfessionsFrame)
    local elapsedTotal = 0
    watcher:SetScript("OnShow", function() elapsedTotal = 0 end)
    watcher:SetScript("OnUpdate", function(_, elapsed)
        elapsedTotal = elapsedTotal + elapsed
        if elapsedTotal < 0.2 then return end
        elapsedTotal = 0
        professionSubTabs.SyncAnchorIfNeeded()
    end)
    professionSubTabs.anchorWatcher = watcher
end

local function InstallProfessionsFrameIntegration()
    if professionsFrameHooksInstalled or not ProfessionsFrame or professionFrame.compendiumHost then return end
    professionsFrameUsesSideTabs = ProfessionsFrame.ProfessionsOverviewTab and ProfessionsFrame.rightProfessionTabs and true or false
    if not professionsFrameUsesSideTabs and not ProfessionsFrame.TabSystem then return end
    professionsFrameHooksInstalled = true
    professionFrame:SetParent(ProfessionsFrame)
    professionFrame:SetFrameStrata(ProfessionsFrame:GetFrameStrata())
    professionFrame:SetFrameLevel(ProfessionsFrame:GetFrameLevel() + 300)
    TrainerSpells.RunDetached(professionFrame, function()
        professionSubTabs.Create()
        professionPicker.Create()
    end)

    professionSubTabs.PrewarmRows()
    if professionsFrameUsesSideTabs then
        CreateProfessionsFrameSideTab("TrainerSpellsProfessionsTab", "TrainerSpells", TrainerSpells:GetAddonIcon())
        for index, view in ipairs(PROFESSION_ALL_VIEWS) do
            CreateProfessionsFrameSideTab("TrainerSpellsProfessionsViewTab" .. index, TrainerSpells:Trans(view.title), view.icon, view.mode)
        end
        hooksecurefunc(ProfessionsFrame, "RefreshRightTabs", function()
            PositionProfessionsFrameModeTabs()
            professionSubTabs.SchedulePositionTabs()
        end)
        local lastBlizzardTabClick = 0
        for _, tab in ipairs({ProfessionsFrame.ProfessionsOverviewTab, unpack(ProfessionsFrame.rightProfessionTabs)}) do
            tab:HookScript("OnMouseDown", function() lastBlizzardTabClick = GetTime() end)
        end
        hooksecurefunc(ProfessionsFrame, "RightTabSelected", function()
            if professionsModeActive and GetTime() - lastBlizzardTabClick > 1 then
                ProfessionsFrame.ProfessionsOverviewTab:SetChecked(false)
                for _, tab in ipairs(ProfessionsFrame.rightProfessionTabs) do tab:SetChecked(false) end
                return
            end
            CloseProfessionsFrameView()
        end)
        InstallProfessionsFrameShoulderTabs()
        professionSubTabs.InstallAnchorWatcher()
    else
        professionsModeTabContainer = CreateFrame("Frame", "TrainerSpellsProfessionsModeTabs", ProfessionsFrame)
        professionsModeTabContainer:SetSize(260, math.max(32, ProfessionsFrame.TabSystem:GetHeight()))
        professionsModeTabContainer:SetFrameLevel(ProfessionsFrame.TabSystem:GetFrameLevel() + 200)
        CreateProfessionsFrameSystemTab(1001, "TrainerSpells", TrainerSpells:GetAddonIcon())
        for index, view in ipairs(PROFESSION_ALL_VIEWS) do
            CreateProfessionsFrameSystemTab(1001 + index, TrainerSpells:Trans(view.title), view.icon, view.mode)
        end
        hooksecurefunc(ProfessionsFrame, "SetTab", CloseProfessionsFrameView)
        if ProfessionsFrame.UpdateTabs then hooksecurefunc(ProfessionsFrame, "UpdateTabs", PositionProfessionsFrameModeTabs) end
    end

    UpdateProfessionsTabsCombatState()
    PositionProfessionsFrameModeTabs()
    ProfessionsFrame:HookScript("OnShow", function()
        RestoreProfessionsFramePage()
        ShowProfessionsModeTabs()
        PositionProfessionsFrameModeTabs()
        CloseProfessionsFrameView()
        professionSubTabs.SchedulePositionTabs()
    end)

    ProfessionsFrame:HookScript("OnHide", function()
        RestoreProfessionsFramePage()
        CloseProfessionsFrameView()
    end)

    hooksecurefunc(ProfessionsFrame, "SetScale", function() if professionFrame:IsShown() then PositionProfessionFrame() end end)
    ApplyProfessionTabSettings()
end

function TrainerSpells_OpenProfessions(mode)
    if IsProfessionsCombatLocked() or not IsProfessionsFrameAddonEnabled() then return false end
    if mode and not IsProfessionViewEnabled(mode) then return false end
    if not ProfessionsFrame and C_AddOns and C_AddOns.LoadAddOn then C_AddOns.LoadAddOn("Blizzard_Professions") end
    InstallProfessionsFrameIntegration()
    if not professionsFrameHooksInstalled then return false end
    if not ProfessionsFrame:IsShown() then ShowUIPanel(ProfessionsFrame) end
    if not ProfessionsFrame:IsShown() then return false end
    OpenProfessionsFrameView(mode)
    return true
end

if ProfessionsFrame then
    InstallProfessionsFrameIntegration()
else
    local professionsFrameLoader = CreateFrame("Frame")
    professionsFrameLoader:RegisterEvent("ADDON_LOADED")
    professionsFrameLoader:SetScript("OnEvent", function(self, _, addonName)
        if addonName ~= "Blizzard_Professions" then return end
        self:UnregisterEvent("ADDON_LOADED")
        InstallProfessionsFrameIntegration()
    end)
end

local tradeSkillWatcher = CreateFrame("Frame")
for _, event in ipairs({"TRADE_SKILL_SHOW", "TRADE_SKILL_UPDATE", "TRADE_SKILL_LIST_UPDATE", "PLAYER_MONEY", "UPDATE_FACTION", "NEW_RECIPE_LEARNED", "ZONE_CHANGED_NEW_AREA", "GET_ITEM_INFO_RECEIVED", "SKILL_LINES_CHANGED"}) do
    TrainerSpells:RegisterEvent(tradeSkillWatcher, event)
end

if TrainerSpells.Pricing.IsForever() then
    for _, event in ipairs({"BAG_UPDATE_DELAYED", "PLAYER_LEVEL_UP"}) do
        TrainerSpells:RegisterEvent(tradeSkillWatcher, event)
    end
end

tradeSkillWatcher:SetScript("OnEvent", function(_, event, itemID, success)
    if event == "BAG_UPDATE_DELAYED" then
        local changed = false
        for bookID, previous in pairs(professionPicker.unlockBooksInBags) do
            local inBags = professionPicker.HasUnlockBook(bookID)
            if inBags ~= previous then
                professionPicker.unlockBooksInBags[bookID] = inBags
                changed = true
            end
        end
        if changed then TrainerSpells_ProfessionRefresh() end
        return
    elseif event == "GET_ITEM_INFO_RECEIVED" then
        if success and itemID and (professionPicker.unlockBooksInBags[itemID] ~= nil or gathering.itemIDs[itemID]) then
            TrainerSpells:ScheduleProfessionRefresh()
        end
        return
    elseif event == "SKILL_LINES_CHANGED" or event == "PLAYER_LEVEL_UP" or event == "NEW_RECIPE_LEARNED" then
        if professionFrame:IsShown() or (TrainerSpells.CompendiumProfessionView and TrainerSpells.CompendiumProfessionView.host and TrainerSpells.CompendiumProfessionView.host:IsShown()) then
            TrainerSpells:ScheduleProfessionRefresh()
        end
        return
    elseif event == "ZONE_CHANGED_NEW_AREA" then
        if TrainerSpells:GetRecipeGrouping() == "zone" and ((professionFrame:IsShown() and professionViewMode == PROFESSION_VIEW_RECIPES) or (TrainerSpells.CompendiumProfessionView and TrainerSpells.CompendiumProfessionView.host and TrainerSpells.CompendiumProfessionView.host:IsShown())) then
            TrainerSpells:ScheduleProfessionRefresh()
        end
        return
    end
    EnsureTradeSkillHooksInstalled()
    InstallProfessionsFrameIntegration()
    if event == "TRADE_SKILL_SHOW" and professionsFrameHooksInstalled then
        if professionsModeActive then
            RestoreProfessionsFramePage()
            CloseProfessionsFrameView()
        end
        professionSubTabs.SchedulePositionTabs()
    end
    if (event == "TRADE_SKILL_UPDATE" or event == "TRADE_SKILL_LIST_UPDATE") and professionFrame:IsShown() then
        TrainerSpells_ProfessionRefresh()
        if not professionFrame.compendiumHost then HideNativeTradeSkillWidgets() end
    elseif (event == "PLAYER_MONEY" or event == "UPDATE_FACTION") and professionFrame:IsShown() then
        TrainerSpells_ProfessionRefresh()
    end
end)

function professionPicker.PopulateCompendiumMenu(view, menu)
    for index, group in ipairs({professionPicker.GetLists()}) do
        if #group > 0 then
            menu:CreateTitle(TrainerSpells:Trans(index == 1 and "LID_YOURPROFESSIONS" or "LID_OTHERPROFESSIONS"))
            for _, info in ipairs(group) do
                local key = info.key
                menu:CreateRadio(professionPicker.GetLabel(info), function() return view.professionKey == key end, function() view.professionKey = key; view:Refresh() end)
            end
        end
    end
end

function TrainerSpells:CreateCompendiumProfessions(host)
    local view = self:CreateCompendiumListView(host, PROFESSION_ALL_VIEWS, professionSubTabs.GetSavedView(), self.ProfessionRowHeight, function(entry) return IsProfessionViewEnabled(entry.mode) end)
    if not host.contentAPI then self.CompendiumProfessionView = view end
    view:AddSpoilerFreeCheckbox("professionSpoilerFree", "LID_PROFSPOILERFREE_DESC")
    local skillControls = self:CreateRecipeControls(host, function() view:Refresh() end, false)
    skillControls:SetPoint("TOPLEFT", host, "TOPLEFT", 4, -6)
    skillControls:SetPoint("TOPRIGHT", host, "TOPRIGHT", -4, -6)
    local recipeControls = self:CreateRecipeControls(host, function() view:Refresh() end, true)
    recipeControls:SetPoint("TOPLEFT", host, "TOPLEFT", 4, -6)
    recipeControls:SetPoint("TOPRIGHT", host, "TOPRIGHT", -4, -6)
    local trainerControls = self:CreateProfessionTrainerControls(host, function() view:Refresh() end)
    trainerControls:SetPoint("TOPLEFT", host, "TOPLEFT", 4, -6)
    trainerControls:SetPoint("TOPRIGHT", host, "TOPRIGHT", -4, -6)
    view.controls = {
        {frame = skillControls, mode = PROFESSION_VIEW_SKILL, height = 38},
        {frame = recipeControls, mode = PROFESSION_VIEW_RECIPES, height = 38},
        {frame = trainerControls, mode = PROFESSION_VIEW_TRAINERS, height = 38},
    }
    local function PrepareCompendiumProfession(current)
        if not current.professionKey then
            local owned, others = professionPicker.GetLists()
            current.professionKey = owned[1] and owned[1].key or others[1] and others[1].key
        end
        local info = current.professionKey and professionPicker.GetInfo(current.professionKey)
        if current.dropdown then
            current.dropdown:SetText(info and professionPicker.GetLabel(info) or TrainerSpells:Trans("LID_PROFESSIONS"))
            professionPicker.UpdateWidth(current.dropdown, current.measure)
            current.title:SetPoint("BOTTOMRIGHT", host, "TOPRIGHT", -current.dropdown:GetWidth() - 10, 17)
        end
        return info
    end
    view.BuildItems = function(current)
        local info = PrepareCompendiumProfession(current)
        return TrainerSpells:BuildProfessionViewItems(current.mode, host.searchText, current.professionKey, info and info.name, info and info.rank or 0)
    end
    view.BuildItemsAsync = function(current, callbacks)
        local info = PrepareCompendiumProfession(current)
        TrainerSpells:BuildProfessionViewItemsAsync(current.mode, host.searchText, current.professionKey, info and info.name, info and info.rank or 0, callbacks)
    end
    if MenuUtil and MenuUtil.CreateRootMenuDescription then
        view.dropdown = CreateFrame("DropdownButton", nil, host, "WowStyle1DropdownTemplate")
        view.dropdown:SetSize(180, 26)
        view.measure = view.dropdown:CreateFontString(nil, "ARTWORK")
        view.measure:SetPoint("TOPLEFT")
        view.measure:SetAlpha(0)
        view.dropdown:SetPoint("BOTTOMRIGHT", host, "TOPRIGHT", 0, 2)
        view.title:SetPoint("BOTTOMRIGHT", host, "TOPRIGHT", -190, 17)
        view.dropdown:SetupMenu(function(_, menu) professionPicker.PopulateCompendiumMenu(view, menu) end)
    end
    host:SetScript("OnShow", function() view:ScheduleRefresh() end)
    return view
end
