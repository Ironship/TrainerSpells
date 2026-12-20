local _, TrainerSpells = ...
local classFrame = TrainerSpells.ClassFrame
TrainerSpells.ClassView = TrainerSpells.ClassView or "class"
local searchBox = CreateFrame("EditBox", "TrainerSpellsSearchBox", classFrame, "SearchBoxTemplate")
TrainerSpells.SearchBox = searchBox
searchBox:SetPoint("TOPLEFT", classFrame, "TOPLEFT", -60, -6)
searchBox:SetPoint("TOPRIGHT", classFrame, "TOPRIGHT", -10, -6)
searchBox:SetHeight(20)
searchBox:SetAutoFocus(false)
searchBox:SetScript("OnTextChanged", function(self)
    if SearchBoxTemplate_OnTextChanged then SearchBoxTemplate_OnTextChanged(self) end
    TrainerSpells_SearchText = self:GetText() or ""
    TrainerSpells_Refresh()
end)

local rowHeightSlider = CreateFrame("Slider", "TrainerSpellsRowHeightSlider", classFrame, "MinimalSliderWithSteppersTemplate")
TrainerSpells.RowHeightSlider = rowHeightSlider
rowHeightSlider:SetPoint("TOPLEFT", searchBox, "BOTTOMLEFT", -8, -5)
rowHeightSlider:SetPoint("TOPRIGHT", searchBox, "BOTTOMRIGHT", -24, -14)
rowHeightSlider:SetScale(0.75)
rowHeightSlider:SetHeight(10)
rowHeightSlider:Init(TrainerSpells.RowHeight, TrainerSpells.MinRowHeight, TrainerSpells.MaxRowHeight, TrainerSpells.MaxRowHeight - TrainerSpells.MinRowHeight, {
    [MinimalSliderWithSteppersMixin.Label.Right] = CreateMinimalSliderFormatter(MinimalSliderWithSteppersMixin.Label.Right, function(value) return WHITE_FONT_COLOR:WrapTextInColorCode(tostring(math.floor(value + 0.5))) end)
})

if rowHeightSlider.MinText then rowHeightSlider.MinText:Hide() end
if rowHeightSlider.MaxText then rowHeightSlider.MaxText:Hide() end
local scrollBox = CreateFrame("Frame", "TrainerSpellsScrollBox", classFrame, "WowScrollBoxList")
TrainerSpells.ClassScrollBox = scrollBox
TrainerSpells.ClassScrollTarget = scrollBox.ScrollTarget
scrollBox.ScrollTarget = nil
function scrollBox:GetScrollTarget() return TrainerSpells.ClassScrollTarget end
scrollBox:SetPoint("TOPLEFT", classFrame, "TOPLEFT", 6, -4)
scrollBox:SetPoint("BOTTOMRIGHT", classFrame, "BOTTOMRIGHT", -24, 13)
local listBg = classFrame:CreateTexture("TrainerSpellsFrameBackground", "BACKGROUND")
TrainerSpells.ClassListBackground = listBg
local scrollBar = CreateFrame("EventFrame", "TrainerSpellsScrollBar", classFrame, "MinimalScrollBar")
scrollBar:SetPoint("TOPLEFT", scrollBox, "TOPRIGHT", 4, -2)
scrollBar:SetPoint("BOTTOMLEFT", scrollBox, "BOTTOMRIGHT", 4, 2)
local scrollView = CreateScrollBoxListLinearView()
function scrollView:RefreshSmartNav() end
scrollView:SetElementExtentCalculator(function(_, elementData)
    if elementData.isHeader then return TrainerSpells.HeaderHeight + TrainerSpells.HeaderExtraGap end
    return TrainerSpells.RowHeight
end)

scrollView:SetPadding(0, 0, 0, 0, TrainerSpells.RowSpacing)
scrollView:SetElementInitializer("Frame", function(rowFrame, elementData)
    TrainerSpells:InitScrollRow(rowFrame, elementData, TrainerSpells.RowHeight)
    TrainerSpells:ApplyRowStripe(rowFrame, elementData)
    TrainerSpells:ApplyRowInteraction(rowFrame)
    TrainerSpells:PrepareGamepadNavigation(rowFrame)
end)
ScrollUtil.InitScrollBoxListWithScrollBar(scrollBox, scrollBar, scrollView)
rowHeightSlider:RegisterCallback(MinimalSliderWithSteppersMixin.Event.OnValueChanged, function(_, value)
    value = math.floor(value + 0.5)
    if value == TrainerSpells.RowHeight then return end
    TrainerSpells.RowHeight = value
    if TrainerSpells_Character then TrainerSpells_Character.rowHeight = TrainerSpells.RowHeight end
    if TrainerSpells_Refresh then TrainerSpells_Refresh() end
end)

function TrainerSpells:BuildClassViewItems(viewMode, searchText)
    searchText = (searchText or ""):lower()
    local selectedLevel = UnitLevel("player") or 1
    local selectedClass = select(2, UnitClass("player"))
    local classData = selectedClass and TrainerSpells_Data and TrainerSpells_Data[selectedClass]
    local questSpells = TrainerSpells.QuestSpells and TrainerSpells.QuestSpells[selectedClass]
    local bookSpells = TrainerSpells.BookSpells and TrainerSpells.BookSpells[selectedClass]
    local items = {}
    if viewMode == "class" and (classData or questSpells or bookSpells) then
        local groups = TrainerSpells:ClassifyEntries(classData or {}, searchText, selectedLevel, nil, nil, questSpells, bookSpells)
        TrainerSpells:AppendGroupItems(items, groups, "")
    end

    if viewMode == "pet" then
        if selectedClass == "WARLOCK" then TrainerSpells:AppendPetAbilities(items, searchText, selectedLevel) end
        if selectedClass == "HUNTER" then TrainerSpells:AppendPetTrainerAbilities(items, searchText, selectedLevel, selectedClass) end
    end

    if viewMode == "weapons" and TrainerSpells.BuildWeaponSkillItems then
        TrainerSpells:BuildWeaponSkillItems(items, searchText, selectedLevel)
    end

    if viewMode == "mounts" and TrainerSpells.BuildMountItems then
        TrainerSpells:BuildMountItems(items, searchText, selectedLevel)
    end

    if viewMode == "trainers" and TrainerSpells.BuildClassTrainerItems then
        TrainerSpells:BuildClassTrainerItems(items, searchText)
    end

    if viewMode == "beasts" and TrainerSpells.BuildBeastItems then
        TrainerSpells:BuildBeastItems(items, searchText)
    end

    if #items == 0 then
        if viewMode == "weapons" or viewMode == "mounts" or viewMode == "trainers" or viewMode == "beasts" then
            TrainerSpells:AddHeaderItem(items, TrainerSpells:Trans("LID_NOENTRIES"), "|cffaaaaaa")
        elseif not classData and not questSpells and not bookSpells then
            TrainerSpells:AddHeaderItem(items, TrainerSpells:Trans("LID_NODATAFORCLASS"):format(tostring(selectedClass)), "|cffff5555")
        else
            TrainerSpells:AddHeaderItem(items, TrainerSpells:Trans("LID_NOENTRIES"), "|cffaaaaaa")
        end
    end

    TrainerSpells:AddCostColumn(items)
    return items
end

function TrainerSpells:BuildClassViewItemsAsync(viewMode, searchText, callbacks)
    searchText = (searchText or ""):lower()
    local selectedLevel = UnitLevel("player") or 1
    local selectedClass = select(2, UnitClass("player"))
    local classData = selectedClass and TrainerSpells_Data and TrainerSpells_Data[selectedClass]
    local questSpells = TrainerSpells.QuestSpells and TrainerSpells.QuestSpells[selectedClass]
    local bookSpells = TrainerSpells.BookSpells and TrainerSpells.BookSpells[selectedClass]
    if viewMode ~= "class" or (not classData and not questSpells and not bookSpells) then
        callbacks.onComplete(self:BuildClassViewItems(viewMode, searchText))
        return
    end

    local function BuildFromGroups(groups, isPartial)
        local items = {}
        self:AppendGroupItems(items, groups, "")
        if #items == 0 then
            self:AddHeaderItem(items, isPartial and "..." or self:Trans("LID_NOENTRIES"), "|cffaaaaaa")
        end
        self:AddCostColumn(items)
        return items
    end

    self:ClassifyEntriesAsync(classData or {}, searchText, selectedLevel, nil, nil, questSpells, {
        isCancelled = callbacks.isCancelled,
        onProgress = callbacks.onProgress and function(groups)
            callbacks.onProgress(BuildFromGroups(groups, true))
        end or nil,
        onComplete = function(groups)
            callbacks.onComplete(BuildFromGroups(groups, false))
        end,
    }, bookSpells)
end

function TrainerSpells:IsClassViewVisible(view)
    if self.ClassView == view then return true end
    if self.IsPlayerSpellsTwoPage and self:IsPlayerSpellsTwoPage() then
        if view == "class" then return true end
        if self.GetSecondaryClassView and self:GetSecondaryClassView() == view then return true end
    end
    return false
end

function TrainerSpells_Refresh()
    classFrame.tsRefreshQueued = nil
    if classFrame:IsShown() and not classFrame.prewarmingRows then
        local twoPage = TrainerSpells.IsPlayerSpellsTwoPage and TrainerSpells:IsPlayerSpellsTwoPage() or false
        local leftView = twoPage and "class" or TrainerSpells.ClassView
        local token = (scrollBox.tsBuildToken or 0) + 1
        scrollBox.tsBuildToken = token
        TrainerSpells:CancelScrollBoxLoad(scrollBox)
        local opts = {
            owner = classFrame,
            detached = true,
            rowHeight = TrainerSpells.RowHeight,
        }
        TrainerSpells:BuildClassViewItemsAsync(leftView, TrainerSpells_SearchText, {
            isCancelled = function()
                return scrollBox.tsBuildToken ~= token or not classFrame:IsShown() or classFrame.prewarmingRows
            end,
            onComplete = function(items)
                TrainerSpells:SetScrollBoxItems(scrollBox, items, opts)
            end,
        })

        local secondaryBox = TrainerSpells.SecondaryClassScrollBox
        if twoPage and secondaryBox and secondaryBox:IsShown() then
            local rightView = TrainerSpells.GetSecondaryClassView and TrainerSpells:GetSecondaryClassView()
            if rightView then
                local rightToken = (secondaryBox.tsBuildToken or 0) + 1
                secondaryBox.tsBuildToken = rightToken
                TrainerSpells:CancelScrollBoxLoad(secondaryBox)
                TrainerSpells:BuildClassViewItemsAsync(rightView, TrainerSpells_SearchText, {
                    isCancelled = function()
                        return secondaryBox.tsBuildToken ~= rightToken or not classFrame:IsShown() or classFrame.prewarmingRows or not secondaryBox:IsShown()
                    end,
                    onComplete = function(items)
                        TrainerSpells:SetScrollBoxItems(secondaryBox, items, opts)
                    end,
                })
            end
        elseif secondaryBox then
            secondaryBox.tsBuildToken = (secondaryBox.tsBuildToken or 0) + 1
            TrainerSpells:CancelScrollBoxLoad(secondaryBox)
        end
    end

    if TrainerSpells.CompendiumClassView and TrainerSpells.CompendiumClassView.host and TrainerSpells.CompendiumClassView.host:IsShown() then
        TrainerSpells.CompendiumClassView:Refresh()
    end
end

function TrainerSpells:ScheduleClassRefresh(syncPets)
    if syncPets then classFrame.tsPendingPetSync = true end
    if not C_Timer then
        if classFrame.tsPendingPetSync then
            classFrame.tsPendingPetSync = nil
            if TrainerSpells_SyncPetSpells then TrainerSpells_SyncPetSpells() end
        end
        TrainerSpells_Refresh()
        return
    end

    if classFrame.tsRefreshQueued then return end
    classFrame.tsRefreshQueued = true
    C_Timer.After(0, function()
        classFrame.tsRefreshQueued = nil
        if not classFrame:IsShown() or classFrame.prewarmingRows then return end
        if classFrame.tsPendingPetSync then
            classFrame.tsPendingPetSync = nil
            if TrainerSpells_SyncPetSpells then TrainerSpells_SyncPetSpells() end
        end
        TrainerSpells_Refresh()
    end)
end

function TrainerSpells:HasPetClassData(classToken)
    if classToken == "HUNTER" then
        local data = TrainerSpells_PetTrainerData and TrainerSpells_PetTrainerData[classToken]
        if data and next(data) ~= nil then return true end
        return TrainerSpellsBuiltin_HunterPet and next(TrainerSpellsBuiltin_HunterPet) ~= nil
    end

    if classToken == "WARLOCK" then
        for _, petGroup in ipairs(TrainerSpells.PetGroups) do
            for _, key in ipairs(petGroup.keys) do
                local data = TrainerSpells_PetData and TrainerSpells_PetData[key]
                if data and next(data) then return true end
                local builtinData = TrainerSpellsBuiltin_WarlockPet and TrainerSpellsBuiltin_WarlockPet[key]
                if builtinData and next(builtinData) then return true end
            end
        end
    end

    return false
end

function TrainerSpells:SetClassView(view)
    if view == "pet" then
        local classToken = select(2, UnitClass("player"))
        if not TrainerSpells:HasPetClassData(classToken) then view = "class" end
    end

    if view == "beasts" and not TrainerSpells.BuildBeastItems then view = "class" end

    TrainerSpells.ClassView = view
    if TrainerSpells_Character then TrainerSpells_Character.classView = view end
    if view ~= "class" then
        TrainerSpells.SecondaryClassView = view
        if TrainerSpells_Character then TrainerSpells_Character.secondaryClassView = view end
    end
    if TrainerSpells.UpdateClassViewTabs then TrainerSpells:UpdateClassViewTabs() end
    if classFrame:IsShown() and TrainerSpells_Refresh then TrainerSpells_Refresh() end
end

classFrame:SetScript("OnShow", function(self)
    if self.prewarmingRows then return end
    TrainerSpells:CancelPrewarm(self)
    TrainerSpells:ScheduleClassRefresh(true)
end)

classFrame:SetScript("OnHide", function(self)
    if self.prewarmingRows then return end
    scrollBox.tsBuildToken = (scrollBox.tsBuildToken or 0) + 1
    TrainerSpells:CancelScrollBoxLoad(scrollBox)
    local secondaryBox = TrainerSpells.SecondaryClassScrollBox
    if secondaryBox then
        secondaryBox.tsBuildToken = (secondaryBox.tsBuildToken or 0) + 1
        TrainerSpells:CancelScrollBoxLoad(secondaryBox)
    end
end)

classFrame:RegisterEvent("PLAYER_LEVEL_UP")
classFrame:RegisterEvent("SPELLS_CHANGED")
classFrame:RegisterEvent("PLAYER_MONEY")
classFrame:RegisterEvent("UPDATE_FACTION")
classFrame:HookScript("OnEvent", function(self, event)
    if not self:IsShown() then return end
    if event == "PLAYER_LEVEL_UP" or event == "SPELLS_CHANGED" or event == "PLAYER_MONEY" or event == "UPDATE_FACTION" then TrainerSpells_Refresh() end
end)
