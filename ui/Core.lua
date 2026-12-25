local _, TrainerSpells = ...
local classFrame = CreateFrame("Frame", "TrainerSpellsFrame", UIParent)
classFrame:SetSize(420, 480)
classFrame:SetPoint("CENTER")
classFrame:SetFrameStrata("HIGH")
classFrame:SetFrameLevel(500)
classFrame:Hide()
TrainerSpells.ClassFrame = classFrame
TrainerSpells.RowSpacing = 0.5
TrainerSpells.HeaderExtraGap = 12
TrainerSpells.MinRowHeight, TrainerSpells.MaxRowHeight = 10, 64
local MAX_ICON_SIZE = 64
local COLLAPSE_BUTTON_SIZE = 16
local COLLAPSED_UP = "Interface\\Buttons\\UI-PlusButton-Up"
local COLLAPSED_DOWN = "Interface\\Buttons\\UI-PlusButton-Down"
local EXPANDED_UP = "Interface\\Buttons\\UI-MinusButton-Up"
local EXPANDED_DOWN = "Interface\\Buttons\\UI-MinusButton-Down"
local COLLAPSE_HIGHLIGHT = "Interface\\Buttons\\UI-PlusButton-Hilight"
TrainerSpells.HeaderHeight = 24
TrainerSpells.RowHeight = (TrainerSpells_Character and TrainerSpells_Character.rowHeight) or 32
TrainerSpells.RowHeight = math.max(TrainerSpells.MinRowHeight, math.min(TrainerSpells.MaxRowHeight, TrainerSpells.RowHeight))
TrainerSpells.UIColors = {
    AVAILABLE = "|cff30d030",
    SOON = "|cff4db8ff",
    NOTYET = "|cffff4444",
    TALENT = "|cffff9933",
    KNOWN = "|cff888888",
    IGNORED = "|cff666666",
    PET_HEADER = "|cffcc66ff",
    SPELL_NAME = "|cffffffff",
    DIM_NAME = "|cff999999",
    RANK = "|cffaaaaaa",
}

TrainerSpells.PetGroups = {
    {
        label = TrainerSpells:GetPetNameById(688),
        keys = {"Imp"}
    },
    {
        label = TrainerSpells:GetPetNameById(697),
        keys = {"Voidwalker"}
    },
    {
        label = TrainerSpells:GetPetNameById(712),
        keys = {"Succubus", "Incubus"}
    },
    {
        label = TrainerSpells:GetPetNameById(691),
        keys = {"Felhunter"}
    },
    {
        label = TrainerSpells:GetPetNameById(30146),
        keys = {"Felguard"}
    },
}

function TrainerSpells:IsDragonflightUIEnabled()
    return TrainerSpells:IsAddonLoaded("DragonflightUI")
end

function TrainerSpells:IsLeatrixWideProfessionEnabled()
    return TrainerSpells:IsAddonLoaded("Leatrix_Plus") and LeaPlusDB and LeaPlusDB["EnhanceProfessions"] == "On"
end

function TrainerSpells:FlowControls(frame, available, minRowHeight)
    available = available or frame:GetWidth()
    if not available or available <= 0 then return end
    local regions = {frame:GetRegions()}
    local x, y, rowHeight, row = 0, 0, minRowHeight or 0, {}
    local function PlaceRow()
        for _, entry in ipairs(row) do
            entry[1]:ClearAllPoints()
            entry[1]:SetPoint("LEFT", frame, "TOPLEFT", entry[2], -(y + rowHeight / 2))
        end
    end
    for _, child in ipairs(frame.flowOrder or {frame:GetChildren()}) do
        if child:IsShown() then
            local childWidth = math.min(child:GetWidth(), available)
            local extent = childWidth
            for _, region in ipairs(regions) do
                if region.GetStringWidth and region:IsShown() and region:GetNumPoints() > 0 then
                    local _, relative, _, offset = region:GetPoint(1)
                    if relative == child then extent = math.max(extent, childWidth + (offset or 0) + region:GetStringWidth()) end
                end
            end
            if x > 0 and x + extent > available then
                PlaceRow()
                x, y, rowHeight, row = 0, y + rowHeight + 4, minRowHeight or 0, {}
            end
            child:SetWidth(childWidth)
            table.insert(row, {child, x})
            rowHeight = math.max(rowHeight, child:GetHeight())
            x = x + extent + 8
        end
    end
    PlaceRow()
    local height = y + rowHeight
    frame:SetHeight(math.max(1, height))
    return height
end

function TrainerSpells:AddContentBorder(frame, owner)
    owner = owner or frame
    frame.contentBackground = owner:CreateTexture(nil, "BACKGROUND", nil, -8)
    if not self:ApplyPageTexture(frame.contentBackground) then
        frame.contentBackground:SetAtlas("collections-background-tile")
        frame.contentBackground:SetHorizTile(true)
        frame.contentBackground:SetVertTile(true)
    end

    frame.contentBackground:SetAllPoints(frame)
    frame.borderFrame = CreateFrame("Frame", nil, owner)
    frame.borderFrame:SetAllPoints(frame)
    frame.border = frame.borderFrame:CreateTexture(nil, "OVERLAY")
    frame.border:SetAtlas("common-insideframe")
    frame.border:SetPoint("TOPLEFT", frame, "TOPLEFT", -4, 4)
    frame.border:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 4, -4)
end

function TrainerSpells:IsGroupCollapsed(groupKey)
    return groupKey and TrainerSpells_Character and TrainerSpells_Character.collapsedGroups[groupKey] or false
end

local function ToggleGroup(groupKey)
    if not groupKey or not TrainerSpells_Character then return end
    TrainerSpells_Character.collapsedGroups[groupKey] = not TrainerSpells_Character.collapsedGroups[groupKey] or nil
    if TrainerSpells_Refresh then TrainerSpells_Refresh() end
    if TrainerSpells_ProfessionRefresh then TrainerSpells_ProfessionRefresh() end
end

local function GetRowHitButton(rowFrame)
    local hit = rowFrame.hitButton
    if not hit then
        hit = TrainerSpells.CreateDetachedFrame("Button", rowFrame)
        hit.tsRow = rowFrame
        local highlight = hit:CreateTexture(nil, "HIGHLIGHT")
        highlight:SetTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
        highlight:SetBlendMode("ADD")
        highlight:SetPoint("TOPLEFT", rowFrame, "TOPLEFT", 0, 0)
        highlight:SetPoint("BOTTOMRIGHT", rowFrame, "BOTTOMRIGHT", 0, 0)
        hit:SetHighlightTexture(highlight)
        hit:Hide()
        rowFrame.hitButton = hit
    end
    return hit
end

local function GetRowCollapseButton(rowFrame)
    local button = rowFrame.collapseButton
    if not button then
        button = TrainerSpells.CreateDetachedFrame("Button", rowFrame)
        button:SetSize(COLLAPSE_BUTTON_SIZE, COLLAPSE_BUTTON_SIZE)
        button:SetHighlightTexture(COLLAPSE_HIGHLIGHT, "ADD")
        button:Hide()
        rowFrame.collapseButton = button
    end
    return button
end

function TrainerSpells.HasProtectedPanelShown()
    return ((ProfessionsFrame and ProfessionsFrame:IsShown()) or (PlayerSpellsFrame and PlayerSpellsFrame:IsShown())) and true or false
end

function TrainerSpells:CreateIconTabButton(parent, icon, tooltipText, onClick)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(44, 32)
    if button.SetMotionScriptsWhileDisabled then button:SetMotionScriptsWhileDisabled(true) end
    local iconTex = button:CreateTexture(nil, "ARTWORK")
    iconTex:SetSize(36, 35)
    iconTex:SetPoint("BOTTOM")
    iconTex:SetPoint("CENTER", button, "CENTER", 0, 0)
    if icon then iconTex:SetTexture(icon) end
    button.Icon = iconTex
    if button.CreateMaskTexture and C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo("SquareMask") then
        local mask = button:CreateMaskTexture()
        mask:SetAtlas("SquareMask")
        mask:SetPoint("TOPLEFT", iconTex, "TOPLEFT", 0, -2)
        mask:SetPoint("BOTTOMRIGHT", iconTex, "BOTTOMRIGHT", -2, 0)
        iconTex:AddMaskTexture(mask)
        button.IconMask = mask
    end
    local useSquare = C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo("spellbook-Tab-Frame-C60")
    if useSquare then
        button.squareMode = true
        button.SquareBackground = button:CreateTexture(nil, "ARTWORK", nil, 1)
        button.SquareBackground:SetPoint("BOTTOM", 0, 1)
        button.SquareBackground:SetAtlas("spellbook-Tab-Frame-C60", true)
        button.SquareBackgroundActive = button:CreateTexture(nil, "ARTWORK", nil, 1)
        button.SquareBackgroundActive:SetPoint("BOTTOM", 0, 1)
        button.SquareBackgroundActive:SetAtlas("spellbook-Tab-Frame-Glow-C60", true)
        button.SquareBackgroundActiveGlow = button:CreateTexture(nil, "ARTWORK", nil, 1)
        button.SquareBackgroundActiveGlow:SetPoint("BOTTOM", 0, 0)
        button.SquareBackgroundActiveGlow:SetAtlas("spellbook-Tab-Frame-glow-gradient-C60", true)
    else
        button.bgInactive = button:CreateTexture(nil, "BACKGROUND")
        button.bgInactive:SetAllPoints()
        button.bgInactive:SetColorTexture(0.08, 0.08, 0.08, 0.85)
        button.bgActive = button:CreateTexture(nil, "BACKGROUND")
        button.bgActive:SetAllPoints()
        button.bgActive:SetColorTexture(0.22, 0.19, 0.12, 0.95)
        button.bgActiveGlow = button:CreateTexture(nil, "OVERLAY")
        button.bgActiveGlow:SetAllPoints()
        button.bgActiveGlow:SetTexture("Interface\\Buttons\\CheckButtonHilight")
        button.bgActiveGlow:SetBlendMode("ADD")
    end
    button.tooltipText = tooltipText
    function button:SetTabSelected(isSelected)
        self.isSelected = isSelected and true or false
        if self.squareMode then
            self.SquareBackground:SetShown(not self.isSelected)
            self.SquareBackgroundActive:SetShown(self.isSelected)
            self.SquareBackgroundActiveGlow:SetShown(self.isSelected)
        else
            self.bgInactive:SetShown(not self.isSelected)
            self.bgActive:SetShown(self.isSelected)
            self.bgActiveGlow:SetShown(self.isSelected)
        end
        if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end
    function button:IsSelected()
        return not not self.isSelected
    end
    function button:SetTooltipText(text)
        self.tooltipText = text
    end
    function button:GetTabID()
        return self.tabID
    end
    button:SetScript("OnEnter", function(sel)
        if not sel.tooltipText then return end
        GameTooltip:SetOwner(sel, "ANCHOR_RIGHT", -12, -6)
        if GameTooltip_AddNormalLine then
            GameTooltip_AddNormalLine(GameTooltip, sel.tooltipText)
        else
            GameTooltip:SetText(sel.tooltipText)
        end
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", GameTooltip_Hide)
    if onClick then button:SetScript("OnClick", onClick) end
    button:SetTabSelected(false)
    return button
end

function TrainerSpells:CreateIconTabBar(name, parent)
    local bar = CreateFrame("Frame", name, parent)
    bar:SetSize(1, 32)
    bar.tabs = {}
    bar.spacing = 1
    function bar:SetTabSelectedCallback(callback)
        self.tabSelectedCallback = callback
    end
    function bar:Layout()
        local last, width = nil, 0
        for _, tab in ipairs(self.tabs) do
            tab:ClearAllPoints()
            if tab:IsShown() then
                if last then
                    tab:SetPoint("LEFT", last, "RIGHT", self.spacing, 0)
                    width = width + self.spacing
                else
                    tab:SetPoint("LEFT", self, "LEFT", 0, 0)
                end
                width = width + tab:GetWidth()
                last = tab
            end
        end
        self:SetSize(math.max(1, width), 32)
    end
    function bar:SetTabVisuallySelected(tabID)
        self.selectedTabID = tabID
        for _, tab in ipairs(self.tabs) do
            tab:SetTabSelected(tab:GetTabID() == tabID)
        end
    end
    function bar:SetTab(tabID, isUserAction)
        if not (self.tabSelectedCallback and self.tabSelectedCallback(tabID, isUserAction)) then
            self:SetTabVisuallySelected(tabID)
        end
    end
    function bar:AddTab(_, tabIcon)
        local tabID = #self.tabs + 1
        local button = TrainerSpells:CreateIconTabButton(self, tabIcon, nil, function(sel)
            local wasSelected = sel.isSelected
            self:SetTab(tabID, true)
            if not wasSelected and sel.isSelected and PlaySound and SOUNDKIT and SOUNDKIT.IG_CHARACTER_INFO_TAB then
                PlaySound(SOUNDKIT.IG_CHARACTER_INFO_TAB)
            end
        end)
        button.tabID = tabID
        self.tabs[tabID] = button
        self:Layout()
        return tabID
    end
    function bar:GetTabButton(tabID)
        return self.tabs[tabID]
    end
    function bar:SetTabShown(tabID, shown)
        local tab = self.tabs[tabID]
        if tab then
            tab:SetShown(shown)
            self:Layout()
        end
    end
    return bar
end

TrainerSpells.SecureMapClick = {}

function TrainerSpells.SecureMapClick.Release()
    local overlay = TrainerSpells.SecureMapClick.overlay
    if not overlay or InCombatLockdown() then return end
    overlay.target = nil
    overlay.placed = nil
    overlay:ClearAllPoints()
    overlay:Hide()
end

function TrainerSpells.SecureMapClick.IsAvailable()
    if InCombatLockdown() or not TrainerSpells.HasProtectedPanelShown() then return false end
    if not WorldMapFrame or WorldMapFrame:IsShown() then return false end
    return QuestLogMicroButton ~= nil and QuestLogMicroButton:IsEnabled() and true or false
end

function TrainerSpells.SecureMapClick.Create()
    local overlay = CreateFrame("Button", "TrainerSpellsSecureMapClick", UIParent, "SecureActionButtonTemplate")
    overlay:SetFrameStrata("FULLSCREEN_DIALOG")
    overlay:RegisterForClicks("LeftButtonUp")
    overlay:SetAttribute("useOnKeyDown", false)
    overlay:SetAttribute("type1", "click")
    overlay:Hide()
    overlay:SetScript("OnEnter", function(self)
        local script = self.target and self.target:GetScript("OnEnter")
        if script then script(self.target) end
    end)
    overlay:SetScript("OnLeave", function(self)
        local script = self.target and self.target:GetScript("OnLeave")
        if script then script(self.target) end
        TrainerSpells.SecureMapClick.Release()
    end)
    overlay:SetScript("PostClick", function(self, mouseButton)
        local location = self.target and self.target.tsWaypointLocation
        TrainerSpells.SecureMapClick.Release()
        GameTooltip:Hide()
        if mouseButton == "LeftButton" and location then TrainerSpells:SetMapWaypoint(location) end
    end)
    overlay:SetScript("OnUpdate", function(self)
        if not self.target or not self.target:IsVisible() or not TrainerSpells.SecureMapClick.IsAvailable() or not TrainerSpells.SecureMapClick.Place(self) then TrainerSpells.SecureMapClick.Release() end
    end)
    overlay:RegisterEvent("PLAYER_REGEN_DISABLED")
    overlay:SetScript("OnEvent", TrainerSpells.SecureMapClick.Release)
    TrainerSpells.SecureMapClick.overlay = overlay
    return overlay
end

function TrainerSpells.SecureMapClick.Place(overlay)
    if InCombatLockdown() then return true end
    local target = overlay.target
    local left, bottom, width, height = target:GetLeft(), target:GetBottom(), target:GetWidth(), target:GetHeight()
    if not (left and bottom and width and height) or width <= 0 or height <= 0 then return false end
    local scale = target:GetEffectiveScale() / overlay:GetEffectiveScale()
    local sl, sb, sw, sh = left * scale, bottom * scale, width * scale, height * scale
    local ql = math.floor(sl * 100 + 0.5)
    local qb = math.floor(sb * 100 + 0.5)
    local qw = math.floor(sw * 100 + 0.5)
    local qh = math.floor(sh * 100 + 0.5)
    if overlay.placed and overlay.placedL == ql and overlay.placedB == qb and overlay.placedW == qw and overlay.placedH == qh then return true end
    overlay.placed = true
    overlay.placedL, overlay.placedB, overlay.placedW, overlay.placedH = ql, qb, qw, qh
    overlay:ClearAllPoints()
    overlay:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", sl, sb)
    overlay:SetSize(sw, sh)
    return true
end

function TrainerSpells.SecureMapClick.Attach(button)
    if not TrainerSpells.SecureMapClick.IsAvailable() then return end
    local overlay = TrainerSpells.SecureMapClick.overlay or TrainerSpells.SecureMapClick.Create()
    if overlay.target == button and overlay:IsShown() then return end
    overlay.target = button
    overlay.placed = nil
    if not TrainerSpells.SecureMapClick.Place(overlay) then
        TrainerSpells.SecureMapClick.Release()
        return
    end
    overlay:SetAttribute("clickbutton1", QuestLogMicroButton)
    overlay:Show()
end

local function GetRowLocationButton(rowFrame, index)
    rowFrame.locationButtons = rowFrame.locationButtons or {}
    for i = #rowFrame.locationButtons + 1, index do
        local button = TrainerSpells.CreateDetachedFrame("Button", rowFrame)
        button.icon = button:CreateTexture(nil, "ARTWORK")
        button.icon:SetAllPoints()
        button.tsRow = rowFrame
        button:Hide()
        rowFrame.locationButtons[i] = button
    end
    return rowFrame.locationButtons[index]
end

local function GetRowRecipeItemButton(rowFrame)
    local button = rowFrame.recipeItemButton
    if not button then
        button = TrainerSpells.CreateDetachedFrame("Button", rowFrame)
        button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        button.icon = button:CreateTexture(nil, "ARTWORK")
        button.icon:SetAllPoints()
        button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        button.tsRow = rowFrame
        button:Hide()
        rowFrame.recipeItemButton = button
    end
    return button
end

local function GetRowRewardButton(rowFrame, index)
    rowFrame.rewardButtons = rowFrame.rewardButtons or {}
    for i = #rowFrame.rewardButtons + 1, index do
        local button = TrainerSpells.CreateDetachedFrame("Button", rowFrame)
        button:RegisterForClicks("LeftButtonUp")
        button.icon = button:CreateTexture(nil, "ARTWORK")
        button.icon:SetAllPoints()
        button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        button:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
        button.tsRow = rowFrame
        button:Hide()
        rowFrame.rewardButtons[i] = button
    end
    return rowFrame.rewardButtons[index]
end

function TrainerSpells:PreviewMountItem(itemID)
    if not itemID then return end
    local getItemInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
    local itemLink = getItemInfo and select(2, getItemInfo(itemID))
    local fallbackLink = itemLink or ("item:" .. itemID)
    if self:TryInsertChatLink(fallbackLink) then return end
    if C_MountJournal and C_MountJournal.GetMountFromItem and DressUpMount then
        local mountID = C_MountJournal.GetMountFromItem(itemID)
        if mountID and DressUpMount(mountID) then return end
    end

    if DressUpMountLink and DressUpMountLink(fallbackLink, "item") then return end
    if DressUpLink and DressUpLink(fallbackLink) then return end
    if DressUpItemLink then DressUpItemLink(fallbackLink) end
end

local function UpdateCollapseButton(rowFrame, elementData, anchor)
    if not elementData.groupKey then
        if rowFrame.collapseButton then rowFrame.collapseButton:Hide() end
        return nil
    end

    local button = GetRowCollapseButton(rowFrame)
    button:ClearAllPoints()
    button:SetPoint("RIGHT", anchor, "LEFT", -2, 0)
    local atlas = elementData.collapsed and "common-button-list-plus" or "common-button-list-minus"
    local pushedAtlas = atlas
    if not (C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(atlas)) then
        atlas = elementData.collapsed and "ui-questtrackerbutton-secondary-expand" or "ui-questtrackerbutton-secondary-collapse"
        pushedAtlas = atlas .. "-pressed"
    end
    if C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(atlas) and button.SetNormalAtlas then
        button:SetNormalAtlas(atlas)
        button:SetPushedAtlas(pushedAtlas)
        button:SetHighlightAtlas(atlas, "ADD")
        button:GetHighlightTexture():SetAlpha(0.4)
        local info = C_Texture.GetAtlasInfo(atlas)
        local scale = (COLLAPSE_BUTTON_SIZE - 3) / math.max(info.width or 1, info.height or 1, 1)
        for _, texture in ipairs({button:GetNormalTexture(), button:GetPushedTexture(), button:GetHighlightTexture()}) do
            texture:ClearAllPoints()
            texture:SetPoint("CENTER")
            texture:SetSize((info.width or 1) * scale, (info.height or 1) * scale)
        end
    else
        button:SetNormalTexture(elementData.collapsed and COLLAPSED_UP or EXPANDED_UP)
        button:SetPushedTexture(elementData.collapsed and COLLAPSED_DOWN or EXPANDED_DOWN)
        button:SetHighlightTexture(COLLAPSE_HIGHLIGHT, "ADD")
        button:GetHighlightTexture():SetAlpha(1)
    end
    button:SetScript("OnClick", function() ToggleGroup(elementData.groupKey) end)
    button:Show()
    return button
end

local function GetLevelDiffColorCode(level)
    if GetQuestDifficultyColor then
        local r, g, b = GetQuestDifficultyColor(level)
        if type(r) == "table" then r, g, b = r.r, r.g, r.b end
        if r then return ("|cff%02x%02x%02x"):format(r * 255, g * 255, b * 255) end
    end
    return TrainerSpells.UIColors.RANK
end

local function SetFontSize(fontString, size)
    local font, _, flags = fontString:GetFont()
    fontString:SetFont(font, size, flags)
end

local function AddModernTalent(configID, entryID, isLearned, names, learned)
    local entryInfo = C_Traits.GetEntryInfo(configID, entryID)
    if not entryInfo or not entryInfo.definitionID then return end
    local definitionInfo = C_Traits.GetDefinitionInfo(entryInfo.definitionID)
    if not definitionInfo then return end
    local talentName = definitionInfo.overrideName or TrainerSpells:GetSpellInfo(definitionInfo.spellID)
    if not talentName then return end
    names[talentName] = true
    if isLearned then learned[talentName] = true end
end

local function ReadModernTalentNode(configID, nodeID, names, learned)
    local nodeInfo = C_Traits.GetNodeInfo(configID, nodeID)
    if not nodeInfo then return end
    local committedEntries = {}
    for _, entryID in ipairs(nodeInfo.entryIDsWithCommittedRanks or {}) do
        committedEntries[entryID] = true
    end

    for _, entryID in ipairs(nodeInfo.entryIDs or {}) do
        AddModernTalent(configID, entryID, committedEntries[entryID], names, learned)
    end
end

local function GetModernTalentNameSet()
    if not C_ClassTalents or not C_ClassTalents.GetActiveConfigID or not C_Traits or not C_Traits.GetConfigInfo or not C_Traits.GetTreeNodes or not C_Traits.GetNodeInfo or not C_Traits.GetEntryInfo or not C_Traits.GetDefinitionInfo then return end
    local configID = C_ClassTalents.GetActiveConfigID()
    local configInfo = configID and C_Traits.GetConfigInfo(configID)
    if not configInfo then return end
    local names, learned = {}, {}
    for _, treeID in ipairs(configInfo.treeIDs or {}) do
        for _, nodeID in ipairs(C_Traits.GetTreeNodes(treeID) or {}) do
            ReadModernTalentNode(configID, nodeID, names, learned)
        end
    end
    if next(names) then return names, learned end
end

function TrainerSpells:GetTalentNameSet()
    local names, learned = GetModernTalentNameSet()
    if names then return names, learned end
    names, learned = {}, {}

    if GetNumTalentTabs and GetNumTalents and GetTalentInfo then
        for tab = 1, GetNumTalentTabs() do
            for i = 1, GetNumTalents(tab) do
                local talentName, _, _, _, rank = GetTalentInfo(tab, i)
                if talentName then
                    names[talentName] = true
                    if (rank or 0) > 0 then learned[talentName] = true end
                end
            end
        end
    end
    return names, learned
end

function TrainerSpells:GetPlayerFaction()
    return UnitFactionGroup and UnitFactionGroup("player")
end

function TrainerSpells:GetPlayerRace()
    if not UnitRace then return nil end
    local _, englishRace = UnitRace("player")
    return englishRace
end

function TrainerSpells:RequiresUnknownTalent(entry, talentNames, learnedTalents)
    if not entry.requires then return false end
    for _, reqSpellID in ipairs(entry.requires) do
        local reqName = TrainerSpells:GetSpellInfo(reqSpellID)
        if reqName and talentNames[reqName] and not learnedTalents[reqName] and not TrainerSpells:IsPlayerSpellKnown(reqSpellID) then return true end
    end
    return false
end

local function FormatCost(copper)
    if not copper or copper == 0 then return "kostenlos" end
    return GetMoneyString(copper, true)
end

local function GetCostColumnWidth(fontString, column, fontSize)
    local width = column.widths[fontSize]
    if width then return width end
    width = 0
    for _, cost in ipairs(column.costs) do
        fontString:SetText(type(cost) == "string" and cost or GetMoneyString(cost, true))
        width = math.max(width, fontString:GetStringWidth())
    end

    width = math.ceil(width)
    column.widths[fontSize] = width
    return width
end

local function FitRowLevel(rowFrame)
    local full, short = rowFrame.levelFull, rowFrame.levelShort
    if not full then return end
    local levelFS, nameFS, costFS = rowFrame.levelFS, rowFrame.nameFS, rowFrame.costFS
    levelFS:SetText(full)
    if not short then return end
    local available = (rowFrame:GetWidth() or 0) - rowFrame.levelNameLeft - 8
    if costFS:IsShown() then available = available - costFS:GetWidth() - 12 end
    if nameFS:GetUnboundedStringWidth() + levelFS:GetUnboundedStringWidth() > available then levelFS:SetText(short) end
end

local function GetLocalizedRankText(spellID, rankNum, hasRealRank)
    if hasRealRank and rankNum then return (_G.RANK or "Rank") .. " " .. rankNum end
    local subtext = GetSpellSubtext and spellID and GetSpellSubtext(spellID)
    if subtext and subtext ~= "" then return subtext end
    return nil
end

function TrainerSpells:GetMissingRequirements(entry, talentNames, learnedTalents, reqCtx)
    local missing, seen
    local bookRanks = reqCtx and reqCtx.bookRanks
    local entryBySpellID = reqCtx and reqCtx.entryBySpellID
    local knownMaxRank = reqCtx and reqCtx.knownMaxRank
    local knownRankless = reqCtx and reqCtx.knownRankless
    local checkSpellReqs = reqCtx and reqCtx.checkSpellReqs
    local function IsSpellRequirementKnown(reqSpellID, reqName, reqEntry)
        if TrainerSpells:IsPlayerSpellKnown(reqSpellID, bookRanks) then return true end
        if reqEntry then
            if reqEntry.directlyKnown then return true end
            if reqEntry.hasRealRank then return reqEntry.rankNum <= (knownMaxRank and knownMaxRank[reqEntry.name] or 0) end
            return knownRankless and knownRankless[reqEntry.name] == true
        end
        if not (bookRanks and bookRanks[reqName]) then return false end
        local subtext = GetSpellSubtext and GetSpellSubtext(reqSpellID)
        local reqRank = subtext and tonumber(subtext:match("%d+"))
        return not reqRank or bookRanks[reqName] >= reqRank
    end

    local function FormatRequirement(reqSpellID, reqName, reqEntry)
        if reqEntry then
            if reqEntry.hasRealRank and reqEntry.rankNum then return reqName .. " (" .. (_G.RANK or "Rank") .. " " .. reqEntry.rankNum .. ")" end
            return reqName
        end
        local subtext = GetSpellSubtext and GetSpellSubtext(reqSpellID)
        if subtext and subtext:match("%d+") then return reqName .. " (" .. subtext .. ")" end
        return reqName
    end

    local function AddMissing(label, keyName)
        if not seen then missing, seen = {}, {} end
        if seen[label] then return end
        seen[label] = true
        if keyName then seen[keyName] = true end
        table.insert(missing, label)
    end

    for _, reqSpellID in ipairs(entry.requires or {}) do
        local reqEntry = entryBySpellID and entryBySpellID[reqSpellID]
        local reqName = (reqEntry and reqEntry.name) or TrainerSpells:GetSpellInfo(reqSpellID)
        local isMissing = false
        if reqName and talentNames and talentNames[reqName] then
            isMissing = not learnedTalents[reqName] and not TrainerSpells:IsPlayerSpellKnown(reqSpellID, bookRanks)
        elseif reqName and checkSpellReqs and reqName ~= entry.name then
            isMissing = not IsSpellRequirementKnown(reqSpellID, reqName, reqEntry)
        end

        if isMissing then AddMissing(FormatRequirement(reqSpellID, reqName, reqEntry), reqName) end
    end

    if talentNames and talentNames[entry.name] and not learnedTalents[entry.name] and (not seen or not seen[entry.name]) then
        AddMissing(entry.name)
    end

    return missing ~= nil, missing
end

local function GetLocalizedPassiveText(spellID)
    if not spellID then return nil end
    local passive
    if C_Spell and C_Spell.IsSpellPassive then
        passive = C_Spell.IsSpellPassive(spellID)
    elseif IsSpellPassive then
        passive = IsSpellPassive(spellID)
    elseif IsPassiveSpell then
        passive = IsPassiveSpell(spellID)
    end
    if not passive then return nil end
    return _G.SPELL_PASSIVE or _G.PASSIVE or "Passive"
end

function TrainerSpells:GetBookItemName(book)
    if not book then return nil end
    local itemName = book.itemID and ((C_Item and C_Item.GetItemInfo and C_Item.GetItemInfo(book.itemID)) or (GetItemInfo and GetItemInfo(book.itemID)))
    if not itemName and book.itemID and C_Item and C_Item.RequestLoadItemDataByID then
        C_Item.RequestLoadItemDataByID(book.itemID)
    end
    return itemName or book.itemName or (book.itemID and tostring(book.itemID))
end

function TrainerSpells:FormatBookSource(book)
    if not book then return nil end
    if book.sourceKey then return TrainerSpells:Trans(book.sourceKey) end
    local zoneName = (book.areaID and C_Map and C_Map.GetAreaInfo and C_Map.GetAreaInfo(book.areaID)) or book.zone
    if book.npc and zoneName then return book.npc .. " (" .. zoneName .. ")" end
    return book.npc or zoneName
end

function TrainerSpells:EntryMatchesSearch(entry, search)
    if not search or search == "" then return true end
    if entry.name and entry.name:lower():find(search, 1, true) then return true end
    if entry.level and tostring(entry.level):find(search, 1, true) then return true end
    if entry.levelReq and tostring(entry.levelReq):find(search, 1, true) then return true end
    if entry.source and entry.source:lower():find(search, 1, true) then return true end
    if entry.bookItem then
        local bookLabel = TrainerSpells:Trans("LID_BOOK")
        if bookLabel and bookLabel:lower():find(search, 1, true) then return true end
        local bookName = TrainerSpells:GetBookItemName(entry.bookItem)
        if bookName and bookName:lower():find(search, 1, true) then return true end
        local bookSource = TrainerSpells:FormatBookSource(entry.bookItem)
        if bookSource and bookSource:lower():find(search, 1, true) then return true end
    end
    for _, location in ipairs(entry.sourceLocations or {}) do
        if location.npcName and location.npcName:lower():find(search, 1, true) then return true end
        if location.questName and location.questName:lower():find(search, 1, true) then return true end
        if location.zoneName and location.zoneName:lower():find(search, 1, true) then return true end
    end
    return false
end

function TrainerSpells:SortEntries(list)
    table.sort(list, function(a, b)
        if a.level ~= b.level then return a.level < b.level end
        local aQuest = a.questReward and (a.questStart and a.questStart.questID or 0) or math.huge
        local bQuest = b.questReward and (b.questStart and b.questStart.questID or 0) or math.huge
        if aQuest ~= bQuest then return aQuest < bQuest end
        return a.key < b.key
    end)
end

function TrainerSpells:OpenWorldMapAt(uiMapID)
    if not WorldMapFrame then return end
    if TrainerSpells.HasProtectedPanelShown() then
        if WorldMapFrame:IsShown() and WorldMapFrame.SetMapID then WorldMapFrame:SetMapID(uiMapID) end
        return
    end
    if WorldMapFrame.HandleUserActionOpenSelf then
        if C_Map.OpenWorldMap then
            C_Map.OpenWorldMap(uiMapID)
        elseif OpenWorldMap then
            OpenWorldMap(uiMapID)
        end
        return
    end
    if not WorldMapFrame:IsShown() then
        if ToggleWorldMap then ToggleWorldMap() elseif ShowUIPanel then ShowUIPanel(WorldMapFrame) else WorldMapFrame:Show() end
    end
    if WorldMapFrame.SetMapID then WorldMapFrame:SetMapID(uiMapID) end
end

function TrainerSpells:SetMapWaypoint(location)
    if not location or not location.uiMapID or location.uiMapID <= 0 or not location.x or not location.y then return false end
    if TrainerSpells:HasWaypointSupport() and TrainerSpells:SetTrackedWaypoint(location.uiMapID, location.x / 100, location.y / 100) then
        if not (InCombatLockdown and InCombatLockdown()) then TrainerSpells:OpenWorldMapAt(location.uiMapID) end
        return true
    end

    if TomTom and TomTom.AddWaypoint then
        TomTom:AddWaypoint(location.uiMapID, location.x / 100, location.y / 100, {
            title = location.questName or location.npcName or location.name,
            persistent = false,
            minimap = true,
            world = true,
            crazy = true,
        })
        return true
    end

    return false
end

TrainerSpells:EnableWaypointFallback(function() return TrainerSpells_Character end)
local ignoreMenuFrame
local ignoreMenuEntry
local function IgnoreMenu_Initialize(sel, level, rootDescription, entry)
    entry = entry or ignoreMenuEntry
    if not entry then return end
    local function CreateInfo()
        return rootDescription and {} or UIDropDownMenu_CreateInfo()
    end

    local function AddButton(info)
        if rootDescription then
            if info.isTitle then
                rootDescription:CreateTitle(info.text)
            else
                rootDescription:CreateButton(info.text, info.func)
            end
        else
            UIDropDownMenu_AddButton(info, level)
        end
    end

    local professionKey = entry.professionKey
    local isProfessionSpell = professionKey ~= nil

    local rankSubtext = GetLocalizedRankText(entry.spellID, entry.rankNum, entry.hasRealRank)
    local rankText = rankSubtext and (" " .. rankSubtext) or ""
    local info = CreateInfo()
    info.text = entry.name .. rankText
    info.isTitle = true
    info.notCheckable = true
    AddButton(info)
    if isProfessionSpell then
        local spellIgnored = TrainerSpells_IsProfessionSpellIgnored and TrainerSpells_IsProfessionSpellIgnored(entry.spellID, professionKey)
        info = CreateInfo()
        local isRecipeView = entry.isProfessionRecipe
        if isRecipeView then
            info.text = spellIgnored and TrainerSpells:Trans("LID_STOPIGNORINGTHISRECIPE") or TrainerSpells:Trans("LID_IGNORINGTHISRECIPE")
        else
            info.text = spellIgnored and TrainerSpells:Trans("LID_STOPIGNORINGTHISSKILL") or TrainerSpells:Trans("LID_IGNORINGTHISSKILL")
        end

        info.notCheckable = true
        info.func = function()
            TrainerSpells_ToggleIgnoreProfessionSpell(entry.spellID, professionKey)
            TrainerSpells_ProfessionRefresh()
        end

        AddButton(info)
    else
        local spellIgnored = TrainerSpells_IsIgnored(entry.spellID, entry.name)
        info = CreateInfo()
        info.text = spellIgnored and TrainerSpells:Trans("LID_STOPIGNORINGTHISRANK") or TrainerSpells:Trans("LID_IGNORINGTHISRANK")
        info.notCheckable = true
        info.func = function()
            TrainerSpells_ToggleIgnoreSpell(entry.spellID, entry.name)
            TrainerSpells_Refresh()
        end

        AddButton(info)
        local rankState = entry.rankIgnoreState or {hasIgnored = spellIgnored, hasUnignored = not spellIgnored}
        local hasHigherUnignored = false
        if entry.hasRealRank then
            for _, other in ipairs(rankState.entries or {}) do
                if other ~= entry and other.hasRealRank and other.rankNum >= entry.rankNum and not TrainerSpells_IsIgnored(other.spellID, other.name) then hasHigherUnignored = true end
            end
        end

        if hasHigherUnignored then
            info = CreateInfo()
            info.text = TrainerSpells:Trans("LID_IGNORETHISRANKANDHIGHER")
            info.notCheckable = true
            info.func = function()
                TrainerSpells_IgnoreRankAndHigher(entry, rankState.entries)
                TrainerSpells_Refresh()
            end

            AddButton(info)
        end

        if rankState.hasIgnored then
            info = CreateInfo()
            info.text = TrainerSpells:Trans("LID_STOPIGNOREINGALLRANKS")
            info.notCheckable = true
            info.func = function()
                TrainerSpells_SetIgnoreName(entry.name, false)
                TrainerSpells_Refresh()
            end

            AddButton(info)
        end
    end

    info = CreateInfo()
    info.text = TrainerSpells:Trans("LID_CANCEL")
    info.notCheckable = true
    AddButton(info)
end

if not (MenuUtil and MenuUtil.CreateContextMenu) then
    ignoreMenuFrame = CreateFrame("Frame", "TrainerSpellsIgnoreMenu", UIParent, "UIDropDownMenuTemplate")
    UIDropDownMenu_Initialize(ignoreMenuFrame, IgnoreMenu_Initialize, "MENU")
end
function TrainerSpells:ShowIgnoreMenu(anchor, entry)
    if MenuUtil and MenuUtil.CreateContextMenu then
        MenuUtil.CreateContextMenu(anchor, function(owner, rootDescription)
            IgnoreMenu_Initialize(owner, nil, rootDescription, entry)
        end)
        return
    end

    ignoreMenuEntry = entry
    ToggleDropDownMenu(1, nil, ignoreMenuFrame, "cursor", 0, 0)
    if DropDownList1 then
        DropDownList1:SetFrameStrata("TOOLTIP")
        DropDownList1:SetFrameLevel(600)
    end
end

local pendingSpellTooltipExtra
local function AddSpellTooltipExtra(tooltip, spellID)
    local extra = pendingSpellTooltipExtra
    if not extra or tooltip ~= GameTooltip then return false end
    if TrainerSpells:IsSecret(spellID) then return false end
    if spellID ~= extra.spellID then return false end
    if extra.missingRequirements and #extra.missingRequirements > 0 then tooltip:AddLine(TrainerSpells:Trans("LID_REQUIRES") .. ": " .. table.concat(extra.missingRequirements, ", "), 1, 0.2, 0.2, true) end
    if extra.showCost then
        local canAfford = not extra.cost or extra.cost == 0 or (GetMoney() or 0) >= extra.cost
        local costColor = canAfford and "|cffffffff" or "|cffff3333"
        if not extra.priceEntry or extra.priceEntry.baseCost == nil then tooltip:AddLine(TrainerSpells:Trans("LID_COSTS") .. ": " .. costColor .. FormatCost(extra.cost) .. "|r", 1, 1, 1) end
        if extra.priceEntry then TrainerSpells.Pricing.AddTooltip(tooltip, extra.priceEntry) end
        tooltip:AddLine(TrainerSpells:Trans("LID_OWNGOLD") .. ": " .. GetMoneyString(GetMoney() or 0, true), 1, 1, 1)
    end

    if extra.questReward then
        local start = extra.questStart
        local text = TrainerSpells:Trans("LID_QUEST_SPELL")
        if start then
            local title = C_QuestLog and C_QuestLog.GetTitleForQuestID and C_QuestLog.GetTitleForQuestID(start.questID)
            text = text .. ": " .. (title and title ~= "" and title or start.questName)
        end

        tooltip:AddLine(text, 1, 0.82, 0, true)
        if start and start.uiMapID then tooltip:AddLine(TrainerSpells:Trans("LID_LEFTCLICK_SETWAYPOINT"), 0.2, 1, 0.2) end
    end
    if extra.bookItem then
        local bookName = TrainerSpells:GetBookItemName(extra.bookItem)
        if bookName then tooltip:AddLine(bookName, 0.4, 0.8, 1, true) end
        local bookSource = TrainerSpells:FormatBookSource(extra.bookItem)
        if bookSource then tooltip:AddLine(TrainerSpells:Trans("LID_SOURCE") .. ": " .. bookSource, 0.9, 0.9, 0.9, true) end
    end
    if extra.source then tooltip:AddLine(TrainerSpells:Trans("LID_SOURCE") .. ": " .. extra.source, 0.9, 0.9, 0.9, true) end
    local classHint = extra.classReq and TrainerSpells.GetRecipeClassHint and TrainerSpells:GetRecipeClassHint(extra.classReq)
    if classHint then tooltip:AddLine(classHint, 1, 1, 1, true) end
    if extra.mountEntry and TrainerSpells.AddMountTooltip then TrainerSpells:AddMountTooltip(tooltip, extra.mountEntry) end
    return true
end

local pendingItemTooltipExtra
local function AddItemTooltipExtra(tooltip, itemID)
    local extra = pendingItemTooltipExtra
    if not extra or tooltip ~= GameTooltip then return false end
    if TrainerSpells:IsSecret(itemID) then return false end
    if itemID ~= extra.itemID then return false end
    if extra.previewHint then
        tooltip:AddLine(" ")
        tooltip:AddLine(TrainerSpells:Trans("LID_MOUNT_CLICK_PREVIEW"), 0.2, 1, 0.2)
    end
    if extra.lines then
        tooltip:AddLine(" ")
        for _, line in ipairs(extra.lines) do
            tooltip:AddLine(line.text, line.r or 1, line.g or 1, line.b or 1, true)
        end
    end
    return true
end

if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Spell, function(tooltip, tooltipData)
        if not pendingSpellTooltipExtra then return end
        AddSpellTooltipExtra(tooltip, tooltipData and tooltipData.id or TrainerSpells:GetTooltipSpellID(tooltip))
    end)
    if Enum.TooltipDataType.Item then
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip, tooltipData)
            if not pendingItemTooltipExtra then return end
            local itemID = tooltipData and tooltipData.id
            if not itemID and tooltip.GetItem then
                local _, link = tooltip:GetItem()
                itemID = link and tonumber(link:match("item:(%d+)"))
            end
            AddItemTooltipExtra(tooltip, itemID)
        end)
    end
elseif GameTooltip:HasScript("OnTooltipSetSpell") then
    GameTooltip:HookScript("OnTooltipSetSpell", function(tooltip)
        if AddSpellTooltipExtra(tooltip, TrainerSpells:GetTooltipSpellID(tooltip)) then tooltip:Show() end
    end)
end

if not (TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Item) and GameTooltip:HasScript("OnTooltipSetItem") then
    GameTooltip:HookScript("OnTooltipSetItem", function(tooltip)
        if not pendingItemTooltipExtra then return end
        local _, link = tooltip:GetItem()
        local itemID = link and tonumber(link:match("item:(%d+)"))
        if AddItemTooltipExtra(tooltip, itemID) then tooltip:Show() end
    end)
end
function TrainerSpells.CreateDetachedFrame(frameType, parent, template)
    local frame = CreateFrame(frameType, nil, nil, template)
    frame:SetParent(parent)
    return frame
end

function TrainerSpells.RunDetached(frame, func)
    local parent = frame:GetParent()
    if not parent or parent == UIParent or frame.compendiumHost or not (TrainerSpells.IsGamepadNavActive() or (TrainerSpells.IsGamepadUIEnabled and TrainerSpells.IsGamepadUIEnabled())) then
        func()
        return
    end

    local strata, level = frame:GetFrameStrata(), frame:GetFrameLevel()
    frame:SetParent(UIParent)
    func()
    frame:SetParent(parent)
    frame:SetFrameStrata(strata)
    frame:SetFrameLevel(level)
end

function TrainerSpells.SmartNavClick(frame)
    if frame:IsObjectType("EditBox") then
        frame:SetFocus()
        return
    end

    local onMouseDown = frame:GetScript("OnMouseDown")
    if onMouseDown then onMouseDown(frame, "LeftButton") end
    if frame:IsObjectType("Button") and frame:GetScript("OnClick") then
        frame:Click("LeftButton")
    else
        local onMouseUp = frame:GetScript("OnMouseUp")
        if onMouseUp then onMouseUp(frame, "LeftButton") end
    end
end

function TrainerSpells.IsGamepadNavActive()
    return SmartNavigation ~= nil and SmartNavigation.enabled == true
end

function TrainerSpells:CancelScrollBoxLoad(scrollBox)
    local state = scrollBox and scrollBox.tsLoadState
    if not state then return end
    state.token = state.token + 1
    state.loading = false
end

function TrainerSpells:SetScrollBoxItems(scrollBox, items, options)
    if not scrollBox then return end
    options = options or {}
    local owner = options.owner
    local detached = options.detached
    local immediate = options.immediate
    local state = scrollBox.tsLoadState
    if not state then
        state = {token = 0, warmed = 0}
        scrollBox.tsLoadState = state
    end

    state.token = state.token + 1
    state.loading = false
    state.incomplete = nil
    local function Apply()
        scrollBox:SetDataProvider(CreateDataProvider(items), ScrollBoxConstants.RetainScrollPosition)
        if immediate and ScrollBoxConstants.UpdateImmediately then scrollBox:FullUpdate(ScrollBoxConstants.UpdateImmediately) end
    end

    if detached and owner then
        TrainerSpells.RunDetached(owner, Apply)
    else
        Apply()
    end

    local rowHeight = math.max(10, options.rowHeight or self.RowHeight or 16)
    local boxHeight = scrollBox.GetHeight and scrollBox:GetHeight() or 480
    if boxHeight <= 0 then boxHeight = 480 end
    local visibleRows = math.min(#items, math.ceil(boxHeight / rowHeight) + 3)
    if visibleRows > state.warmed then state.warmed = visibleRows end
end

function TrainerSpells:CancelPrewarm(frame)
    local prewarm = frame and frame.tsPrewarm
    if prewarm and prewarm.finish then prewarm.finish(true) end
end

function TrainerSpells:StartIncrementalPrewarm(frame, scrollBox, config)
    if not frame or not scrollBox or not config then return end
    if not (TrainerSpells.IsGamepadNavActive() or (TrainerSpells.IsGamepadUIEnabled and TrainerSpells.IsGamepadUIEnabled())) then return end
    if frame:IsShown() or frame.compendiumHost or (frame.tsPrewarm and frame.tsPrewarm.active) then return end
    local targetHeight = math.max(200, math.min(900, config.getHeight and config.getHeight() or 520))
    local rowHeight = math.max(12, config.getRowHeight and config.getRowHeight() or 16)
    local targetRows = math.min(48, math.ceil(targetHeight / rowHeight) + 4)
    local loadState = scrollBox.tsLoadState
    if not loadState then
        loadState = {token = 0, warmed = 0}
        scrollBox.tsLoadState = loadState
    end
    if loadState.warmed >= targetRows then return end

    local dp = CreateDataProvider()
    local prewarm = {
        active = true,
        started = false,
        created = 0,
        target = targetRows,
        dp = dp,
        savedAlpha = frame:GetAlpha(),
    }

    local function Finish(aborted)
        if not prewarm.active then return end
        prewarm.active = false
        frame.tsPrewarm = nil
        TrainerSpells.RunDetached(frame, function()
            frame.prewarmingRows = true
            if not aborted then frame:Hide() end
            frame:SetAlpha(prewarm.savedAlpha or 1)
            if prewarm.started and (not scrollBox.GetDataProvider or scrollBox:GetDataProvider() == dp) then
                scrollBox:RemoveDataProvider()
            end
            if config.restore then config.restore() end
            frame.prewarmingRows = nil
        end)
    end

    prewarm.finish = Finish
    frame.tsPrewarm = prewarm

    local function Step()
        if not prewarm.active then return end
        if frame:IsShown() or frame.compendiumHost then
            Finish(true)
            return
        end

        TrainerSpells.RunDetached(frame, function()
            frame.prewarmingRows = true
            if not prewarm.started then
                prewarm.started = true
                if config.prepare then config.prepare() end
            end

            frame:SetAlpha(0)
            frame:Show()
            if prewarm.created == 0 then scrollBox:SetDataProvider(dp) end
            local count = math.min(4, prewarm.target - prewarm.created)
            local batch = {}
            for i = 1, count do
                batch[i] = {entry = {name = ""}}
            end

            if dp.InsertTable then
                dp:InsertTable(batch)
            else
                for i = 1, #batch do dp:Insert(batch[i]) end
            end

            prewarm.created = prewarm.created + count
            if prewarm.created > loadState.warmed then loadState.warmed = prewarm.created end
            if ScrollBoxConstants.UpdateImmediately then scrollBox:FullUpdate(ScrollBoxConstants.UpdateImmediately) end
            frame:Hide()
            frame:SetAlpha(prewarm.savedAlpha or 1)
            frame.prewarmingRows = nil
        end)

        if prewarm.created < prewarm.target and C_Timer then
            C_Timer.After(0, Step)
        else
            Finish(false)
        end
    end

    if C_Timer then
        C_Timer.After(0, Step)
    else
        Step()
    end
end

function TrainerSpells:PrepareGamepadNavigation(root, gamepad)
    if gamepad == nil then gamepad = TrainerSpells.IsGamepadNavActive() end
    if not gamepad and not root.tsGamepadDirty then return end
    root.tsGamepadDirty = gamepad and true or nil
    if root:IsObjectType("Button") or root:IsObjectType("EditBox") or root:GetScript("OnMouseUp") or root:GetScript("OnMouseDown") then root.tsGamepadClick = true end
    local onEnter, onLeave = root:GetScript("OnEnter"), root:GetScript("OnLeave")
    if gamepad then
        if onEnter or onLeave then
            root.tsOnEnter, root.tsOnLeave, root.tsFocusStripped = onEnter, onLeave, true
            root:SetScript("OnEnter", nil)
            root:SetScript("OnLeave", nil)
        end
    elseif root.tsFocusStripped and not onEnter and not onLeave then
        root:SetScript("OnEnter", root.tsOnEnter)
        root:SetScript("OnLeave", root.tsOnLeave)
        root.tsFocusStripped = nil
    end

    for _, child in ipairs({root:GetChildren()}) do
        self:PrepareGamepadNavigation(child, gamepad)
    end
end

TrainerSpells.GamepadRowTargetWidth = 24
TrainerSpells.GamepadRowInset = 10
function TrainerSpells:TryInsertChatLink(link)
    local insertLink = (ChatFrameUtil and ChatFrameUtil.InsertLink) or ChatEdit_InsertLink
    return link and insertLink and IsModifiedClick("CHATLINK") and insertLink(link)
end

function TrainerSpells:TryInsertSpellLink(spellID)
    if not spellID or not IsModifiedClick("CHATLINK") then return false end
    local getSpellLink = (C_Spell and C_Spell.GetSpellLink) or GetSpellLink
    return getSpellLink and self:TryInsertChatLink(getSpellLink(spellID))
end

function TrainerSpells:ApplyRowInteraction(rowFrame)
    local gamepad = TrainerSpells.IsGamepadNavActive()
    local onEnter, onLeave, onMouseUp = rowFrame:GetScript("OnEnter"), rowFrame:GetScript("OnLeave"), rowFrame:GetScript("OnMouseUp")
    rowFrame:SetScript("OnEnter", nil)
    rowFrame:SetScript("OnLeave", nil)
    rowFrame:SetScript("OnMouseUp", nil)
    rowFrame:EnableMouse(false)
    rowFrame.tsStandIns = rowFrame.tsStandIns or {}
    for _, standIn in pairs(rowFrame.tsStandIns) do
        standIn:Hide()
    end

    local locationClick
    if gamepad then
        for _, button in ipairs(rowFrame.locationButtons or {}) do
            if button:IsShown() then locationClick = locationClick or button:GetScript("OnClick") end
        end

        local button = rowFrame.collapseButton
        if button and button:IsShown() then
            local source = button:GetNormalTexture()
            local standIn = rowFrame.tsStandIns[button]
            if not standIn then
                standIn = rowFrame:CreateTexture(nil, "OVERLAY")
                standIn:SetAllPoints(button)
                rowFrame.tsStandIns[button] = standIn
            end

            standIn:SetTexture(source and source:GetTexture())
            if source then standIn:SetTexCoord(source:GetTexCoord()) end
            standIn:Show()
            button:Hide()
        end

        local recipeButton = rowFrame.recipeItemButton
        if recipeButton and recipeButton:IsShown() then
            local point, relativeTo, relativePoint, x, y = recipeButton:GetPoint(1)
            if point then recipeButton:SetPoint(point, relativeTo, relativePoint, x + TrainerSpells.GamepadRowInset, y) end
            local standIn = rowFrame.tsStandIns[recipeButton]
            if not standIn then
                standIn = rowFrame:CreateTexture(nil, "ARTWORK")
                standIn:SetAllPoints(recipeButton)
                rowFrame.tsStandIns[recipeButton] = standIn
            end

            standIn:SetTexture(recipeButton.icon:GetTexture())
            standIn:SetTexCoord(recipeButton.icon:GetTexCoord())
            standIn:Show()
            recipeButton:Hide()
        elseif rowFrame.icon:IsShown() then
            local point, relativeTo, relativePoint, x, y = rowFrame.icon:GetPoint(1)
            if point then rowFrame.icon:SetPoint(point, relativeTo, relativePoint, x + TrainerSpells.GamepadRowInset, y) end
        end
    end

    if not (onEnter or onMouseUp or locationClick) then
        if rowFrame.hitButton then rowFrame.hitButton:Hide() end
        return
    end

    local hit = GetRowHitButton(rowFrame)
    hit:SetFrameLevel(rowFrame:GetFrameLevel())
    hit:ClearAllPoints()
    hit:SetPoint("TOPLEFT", rowFrame, "TOPLEFT", 0, 0)
    hit:SetPoint("BOTTOMLEFT", rowFrame, "BOTTOMLEFT", 0, 0)
    if gamepad then
        hit:SetWidth(TrainerSpells.GamepadRowTargetWidth)
    else
        hit:SetPoint("TOPRIGHT", rowFrame, "TOPRIGHT", 0, 0)
        hit:SetPoint("BOTTOMRIGHT", rowFrame, "BOTTOMRIGHT", 0, 0)
    end

    hit:GetHighlightTexture():SetAlpha(gamepad and 1 or 0)
    hit.tsFocusStripped, hit.tsOnEnter, hit.tsOnLeave = nil, nil, nil
    hit:SetScript("OnEnter", onEnter and function() onEnter(rowFrame) end or nil)
    hit:SetScript("OnLeave", onLeave and function() onLeave(rowFrame) end or nil)
    hit:SetScript("OnMouseUp", function(_, button)
        if onMouseUp and onMouseUp(rowFrame, button) then return end
        if locationClick and button == "LeftButton" then locationClick() end
    end)

    hit:EnableMouse(true)
    hit:Show()
end

function TrainerSpells:ApplyRowStripe(rowFrame, elementData)
    if not rowFrame.tsStripe then
        rowFrame.tsStripe = rowFrame:CreateTexture(nil, "BACKGROUND", nil, -8)
    end

    local index = rowFrame.GetElementDataIndex and rowFrame:GetElementDataIndex()
    if elementData.isHeader or not index then
        rowFrame.tsStripe:Hide()
        return
    end

    rowFrame.tsStripe:ClearAllPoints()
    rowFrame.tsStripe:SetPoint("TOPLEFT", rowFrame, "TOPLEFT", (elementData.rowDepth or 0) * 16, 0)
    rowFrame.tsStripe:SetPoint("BOTTOMRIGHT", rowFrame, "BOTTOMRIGHT", 0, 0)

    rowFrame.tsStripe:SetColorTexture(1, 1, 1, index % 2 == 1 and 0.03 or 0.06)
    rowFrame.tsStripe:Show()
end

function TrainerSpells.GetRowCategoryBackground(rowFrame)
    local categoryBackground = rowFrame.categoryBackground
    if not categoryBackground then
        categoryBackground = TrainerSpells.CreateDetachedFrame("Frame", rowFrame, "BackdropTemplate")
        categoryBackground:SetAllPoints()
        categoryBackground:SetFrameLevel(math.max(0, rowFrame:GetFrameLevel() - 1))
        categoryBackground:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            edgeSize = 12,
            insets = {
                left = 2,
                right = 2,
                top = 2,
                bottom = 2
            }
        })

        categoryBackground:SetBackdropColor(0, 0, 0, 0.5)
        categoryBackground:SetBackdropBorderColor(0, 0, 0, 0.5)
        categoryBackground:EnableMouse(false)
        categoryBackground:Hide()
        rowFrame.categoryBackground = categoryBackground
    end

    return categoryBackground
end

function TrainerSpells:InitScrollRow(rowFrame, elementData, rowHeight)
    rowFrame.tsFocusStripped, rowFrame.tsOnEnter, rowFrame.tsOnLeave = nil, nil, nil
    local Colors = TrainerSpells.UIColors
    if not rowFrame.icon then
        GetRowHitButton(rowFrame)
        GetRowCollapseButton(rowFrame)
        GetRowLocationButton(rowFrame, 3)
        GetRowRewardButton(rowFrame, 4)
        GetRowRecipeItemButton(rowFrame)
        local icon = rowFrame:CreateTexture(nil, "ARTWORK")
        icon:SetPoint("LEFT", rowFrame, "LEFT", 4, 0)
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        rowFrame.icon = icon
        local nameFS = rowFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        nameFS:SetJustifyH("LEFT")
        nameFS:SetWordWrap(false)
        rowFrame.nameFS = nameFS
        local levelFS = rowFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        levelFS:SetPoint("RIGHT", rowFrame, "RIGHT", -4, 0)
        levelFS:SetJustifyH("RIGHT")
        rowFrame.levelFS = levelFS
        local countFS = rowFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        countFS:SetJustifyH("CENTER")
        countFS:SetWordWrap(false)
        rowFrame.countFS = countFS
        local costFS = rowFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        costFS:SetJustifyH("RIGHT")
        costFS:SetWordWrap(false)
        rowFrame.costFS = costFS
        local sourceFS = rowFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        sourceFS:SetJustifyH("RIGHT")
        sourceFS:SetWordWrap(false)
        rowFrame.sourceFS = sourceFS
        rowFrame:HookScript("OnSizeChanged", FitRowLevel)
    end

    local icon, nameFS, levelFS = rowFrame.icon, rowFrame.nameFS, rowFrame.levelFS
    local countFS, costFS, sourceFS = rowFrame.countFS, rowFrame.costFS, rowFrame.sourceFS
    local iconSize = math.max(8, math.min(MAX_ICON_SIZE, (rowFrame:GetHeight() or TrainerSpells.RowHeight) - 4))
    local fontSize = math.max(8, math.min(14, (rowHeight or TrainerSpells.RowHeight) - 4))
    SetFontSize(nameFS, fontSize)
    SetFontSize(levelFS, fontSize)
    icon:SetSize(iconSize, iconSize)
    icon:ClearAllPoints()
    icon:SetPoint("LEFT", rowFrame, "LEFT", 4, 0)
    rowFrame:EnableMouse(false)
    rowFrame:SetScript("OnEnter", nil)
    rowFrame:SetScript("OnLeave", nil)
    rowFrame:SetScript("OnMouseUp", nil)
    if rowFrame.collapseButton then rowFrame.collapseButton:Hide() end
    if rowFrame.recipeItemButton then rowFrame.recipeItemButton:Hide() end
    if rowFrame.locationButtons then
        for _, button in ipairs(rowFrame.locationButtons) do
            button:Hide()
        end
    end

    if rowFrame.rewardButtons then
        for _, button in ipairs(rowFrame.rewardButtons) do
            button:Hide()
        end
    end

    if rowFrame.categoryBackground then rowFrame.categoryBackground:Hide() end
    icon:Show()
    icon:SetTexture(nil)
    nameFS:ClearAllPoints()
    nameFS:SetPoint("LEFT", icon, "RIGHT", 6, 0)
    nameFS:SetPoint("RIGHT", levelFS, "LEFT", -4, 0)
    nameFS:SetJustifyH("LEFT")
    nameFS:SetText("")
    levelFS:ClearAllPoints()
    levelFS:SetPoint("RIGHT", rowFrame, "RIGHT", -4, 0)
    levelFS:SetText("")
    rowFrame.levelFull, rowFrame.levelShort = nil, nil
    countFS:Hide()
    countFS:SetText("")
    costFS:Hide()
    costFS:SetWidth(0)
    costFS:SetText("")
    sourceFS:Hide()
    sourceFS:SetText("")
    if elementData.isHeader then
        local categoryBackground = TrainerSpells.GetRowCategoryBackground(rowFrame)
        local categoryInset = math.max(0, ((rowFrame:GetHeight() or TrainerSpells.HeaderHeight) - TrainerSpells.HeaderHeight) / 2)
        categoryBackground:ClearAllPoints()
        categoryBackground:SetPoint("TOPLEFT", rowFrame, "TOPLEFT", (elementData.headerDepth or 0) * 16, -categoryInset)
        categoryBackground:SetPoint("BOTTOMRIGHT", rowFrame, "BOTTOMRIGHT", 0, categoryInset)
        categoryBackground:Show()
        icon:Hide()
        SetFontSize(nameFS, fontSize)
        local textInset = elementData.groupKey and (COLLAPSE_BUTTON_SIZE + 6) or 4
        local rightAnchor, rightPoint, rightGap = categoryBackground, "RIGHT", -4
        if elementData.totalCost ~= nil then
            local canAfford = elementData.totalCost == 0 or (GetMoney() or 0) >= elementData.totalCost
            local costColor = canAfford and "|cffffffff" or "|cffff3333"
            SetFontSize(costFS, fontSize)
            costFS:ClearAllPoints()
            costFS:SetPoint("RIGHT", categoryBackground, "RIGHT", -4, 0)
            costFS:SetText(costColor .. TrainerSpells.Pricing.Text(elementData.baseCost, elementData.totalCost, elementData.baseCostEstimated, costColor) .. "|r")
            costFS:SetWidth(math.ceil(costFS:GetUnboundedStringWidth()) + 2)
            costFS:Show()
            rightAnchor, rightPoint, rightGap = costFS, "LEFT", -12
        end

        if elementData.spellCount then
            local countText
            if elementData.countKind == "entry" then
                countText = TrainerSpells:Trans("LID_ENTRIESCOUNT"):format(elementData.spellCount)
            else
                local singular = elementData.countKind == "skill" and (_G.SKILL or "Skill") or (_G.SPELL or "Spell")
                local plural = elementData.countKind == "skill" and (_G.SKILLS or "Skills") or (_G.SPELLS or "Spells")
                countText = elementData.spellCount .. " " .. (elementData.spellCount == 1 and singular or plural)
            end
            SetFontSize(countFS, fontSize)
            countFS:ClearAllPoints()
            countFS:SetPoint("RIGHT", rightAnchor, rightPoint, rightGap, 0)
            countFS:SetText(elementData.color .. countText .. "|r")
            countFS:SetWidth(math.ceil(countFS:GetUnboundedStringWidth()) + 2)
            countFS:Show()
            rightAnchor, rightPoint, rightGap = countFS, "LEFT", -10
        end

        nameFS:ClearAllPoints()
        nameFS:SetPoint("TOPLEFT", categoryBackground, "TOPLEFT", textInset, 0)
        nameFS:SetPoint("BOTTOMLEFT", categoryBackground, "BOTTOMLEFT", textInset, 0)
        nameFS:SetPoint("RIGHT", rightAnchor, rightPoint, rightGap, 0)
        nameFS:SetJustifyH("LEFT")
        nameFS:SetJustifyV("MIDDLE")
        UpdateCollapseButton(rowFrame, elementData, nameFS)
        local prefix = elementData.prefixText and (Colors.PET_HEADER .. "[" .. elementData.prefixText .. "] |r") or ""
        nameFS:SetText(prefix .. elementData.color .. elementData.text .. "|r")

        if elementData.totalCost or elementData.groupKey then
            rowFrame:EnableMouse(true)
            rowFrame:SetScript("OnEnter", function(sel)
                if not elementData.totalCost then return end
                GameTooltip:SetOwner(sel, "ANCHOR_RIGHT")
                GameTooltip:AddLine(elementData.text)
                local canAfford = elementData.totalCost == 0 or (GetMoney() or 0) >= elementData.totalCost
                local costColor = canAfford and "|cffffffff" or "|cffff3333"
                if elementData.baseCost == nil then GameTooltip:AddLine(TrainerSpells:Trans("LID_TOTALCOST") .. ": " .. costColor .. FormatCost(elementData.totalCost) .. "|r", 1, 1, 1) end
                TrainerSpells.Pricing.AddTooltip(GameTooltip, {cost = elementData.totalCost, baseCost = elementData.baseCost, baseCostEstimated = elementData.baseCostEstimated, priceFaction = elementData.priceFaction, priceDiscount = elementData.priceDiscount, priceEligible = elementData.priceEligible})
                GameTooltip:AddLine(TrainerSpells:Trans("LID_OWNGOLD") .. ": " .. GetMoneyString(GetMoney() or 0, true), 1, 1, 1)
                GameTooltip:Show()
            end)

            rowFrame:SetScript("OnLeave", GameTooltip_Hide)
            rowFrame:SetScript("OnMouseUp", function(sel, button) if button == "LeftButton" and elementData.groupKey then ToggleGroup(elementData.groupKey) end end)
        end
    elseif elementData.initRow then
        elementData.initRow(rowFrame, elementData, icon, nameFS, levelFS)
    elseif elementData.isClassTrainer then
        local entry = elementData.entry
        if elementData.rowDepth and elementData.rowDepth > 0 then
            icon:ClearAllPoints()
            icon:SetPoint("LEFT", rowFrame, "LEFT", 4 + (elementData.rowDepth * 16), 0)
        end
        if entry.displayID and SetPortraitTextureFromCreatureDisplayID then
            SetPortraitTextureFromCreatureDisplayID(icon, entry.displayID)
        else
            icon:SetTexture(entry.icon or TrainerSpells:GetAddonIcon())
        end
        local nameColor = entry.starter and "|cffff8c00" or TrainerSpells.UIColors.SPELL_NAME
        local petLabel = entry.petLabel and ("  |cff9d9d9d<" .. entry.petLabel .. ">|r") or ""
        nameFS:SetText(nameColor .. entry.name .. "|r" .. petLabel)
        local starterLabel = entry.starter and "|cffff8c00≤ 6|r  " or ""
        levelFS:SetText(starterLabel .. ("%.1f, %.1f"):format(entry.location.x, entry.location.y))
        rowFrame:EnableMouse(true)
        rowFrame:SetScript("OnEnter", function(sel)
            GameTooltip:SetOwner(sel, "ANCHOR_RIGHT")
            GameTooltip:SetText(entry.name)
            if entry.petLabel then GameTooltip:AddLine("<" .. entry.petLabel .. ">", 0.62, 0.62, 0.62) end
            GameTooltip:AddLine(entry.zoneName, 1, 1, 1)
            GameTooltip:AddLine(("%s: %.1f, %.1f"):format(TrainerSpells:Trans("LID_COORDINATES"), entry.location.x, entry.location.y), 1, 0.82, 0)
            if entry.starter then GameTooltip:AddLine(TrainerSpells:Trans("LID_TRAINS_THROUGH_LEVEL_6"), 1, 0.5, 0.2) end
            GameTooltip:AddLine(TrainerSpells:Trans("LID_LEFTCLICK_SETWAYPOINT"), 0.2, 1, 0.2)
            GameTooltip:Show()
        end)
        rowFrame:SetScript("OnLeave", GameTooltip_Hide)
        rowFrame:SetScript("OnMouseUp", function(_, button)
            if button == "LeftButton" then TrainerSpells:SetClassTrainerWaypoint(entry) end
        end)
    elseif elementData.isNearestTrainer then
        icon:ClearAllPoints()
        icon:SetPoint("LEFT", rowFrame, "LEFT", 4 + ((elementData.rowDepth or 0) * 16), 0)
        icon:SetTexture(elementData.icon or 134269)
        local title = TrainerSpells:Trans("LID_NEARESTPROFTRAINER"):format(elementData.rankName)
        nameFS:SetText("|cff33ff99" .. title .. "|r")
        local nearest = elementData.nearest
        levelFS:SetText(nearest and (nearest.name .. "  |cff9d9d9d" .. nearest.zoneName .. "|r") or "|cff9d9d9d-|r")
        rowFrame:EnableMouse(true)
        rowFrame:SetScript("OnEnter", function(sel)
            GameTooltip:SetOwner(sel, "ANCHOR_RIGHT")
            GameTooltip:SetText(title)
            GameTooltip:AddLine(TrainerSpells:Trans("LID_NEARESTPROFTRAINER_DESC"), 1, 1, 1, true)
            if nearest then
                GameTooltip:AddLine(" ")
                GameTooltip:AddLine(nearest.name)
                if nearest.petLabel then GameTooltip:AddLine("<" .. nearest.petLabel .. ">", 0.62, 0.62, 0.62) end
                GameTooltip:AddLine(nearest.zoneName, 1, 1, 1)
                GameTooltip:AddLine(("%s: %.1f, %.1f"):format(TrainerSpells:Trans("LID_COORDINATES"), nearest.location.x, nearest.location.y), 1, 0.82, 0)
            end
            GameTooltip:AddLine(TrainerSpells:Trans("LID_LEFTCLICK_SETWAYPOINT"), 0.2, 1, 0.2)
            GameTooltip:Show()
        end)
        rowFrame:SetScript("OnLeave", GameTooltip_Hide)
        rowFrame:SetScript("OnMouseUp", function(_, button)
            if button ~= "LeftButton" then return end
            local current = elementData.findNearest and elementData.findNearest() or nearest
            TrainerSpells.TrainerLocations.SetNearestWaypoint(current, "LID_NOPROFTRAINER")
        end)
    elseif elementData.isWeaponSkill then
        local entry = elementData.entry
        if elementData.rowDepth and elementData.rowDepth > 0 then
            icon:ClearAllPoints()
            icon:SetPoint("LEFT", rowFrame, "LEFT", 4 + (elementData.rowDepth * 16), 0)
        end

        icon:SetTexture(entry.icon)
        nameFS:SetText(elementData.color .. entry.name .. "|r")
        nameFS:ClearAllPoints()
        nameFS:SetPoint("LEFT", icon, "RIGHT", 6, 0)
        nameFS:SetPoint("RIGHT", rowFrame, "CENTER", -6, 0)
        local levelText = entry.level > 1 and (elementData.color .. TrainerSpells:Trans("LID_LVL") .. " " .. entry.level .. "|r  ") or ""
        if elementData.showCost and entry.cost then
            local canAfford = entry.cost == 0 or (GetMoney() or 0) >= entry.cost
            local costColor = canAfford and "|cffffffff" or "|cffff3333"
            levelFS:SetText(levelText .. costColor .. GetMoneyString(entry.cost, true) .. "|r")
        else
            levelFS:SetText(levelText)
        end

        local locationSize = math.max(12, math.min(24, (rowFrame:GetHeight() or TrainerSpells.RowHeight) - 4))
        for index, location in ipairs(entry.locations) do
            local locationInfo = location
            local button = GetRowLocationButton(rowFrame, index)
            button:ClearAllPoints()
            button:SetPoint("LEFT", rowFrame, "CENTER", (index - 1) * (locationSize + 3), 0)
            button:SetSize(locationSize, locationSize)
            button.icon:SetTexture(location.icon)
            button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            button:SetScript("OnEnter", function(sel)
                GameTooltip:SetOwner(sel, "ANCHOR_RIGHT")
                GameTooltip:SetText(locationInfo.npcName or locationInfo.name)
                GameTooltip:AddLine(locationInfo.name, 1, 1, 1)
                if locationInfo.x and locationInfo.y then
                    GameTooltip:AddLine(("%s: %.1f, %.1f"):format(TrainerSpells:Trans("LID_COORDINATES"), locationInfo.x, locationInfo.y), 1, 0.82, 0)
                    GameTooltip:AddLine(TrainerSpells:Trans("LID_LEFTCLICK_SETWAYPOINT"), 0.2, 1, 0.2)
                end
                GameTooltip:Show()
            end)

            button:SetScript("OnLeave", GameTooltip_Hide)
            button:SetScript("OnClick", function()
                TrainerSpells:SetWeaponTrainerWaypoint(locationInfo)
            end)
            button:Show()
        end

        rowFrame:EnableMouse(true)
        rowFrame:SetScript("OnEnter", function(sel)
            GameTooltip:SetOwner(sel, "ANCHOR_RIGHT")
            GameTooltip:SetSpellByID(entry.spellID)
            GameTooltip:Show()
        end)

        rowFrame:SetScript("OnLeave", GameTooltip_Hide)
    elseif elementData.isMount then
        local entry = elementData.entry
        if elementData.rowDepth and elementData.rowDepth > 0 then
            icon:ClearAllPoints()
            icon:SetPoint("LEFT", rowFrame, "LEFT", 4 + (elementData.rowDepth * 16), 0)
        end

        icon:SetTexture(entry.icon)
        local prefix = entry.isQuest and "|TInterface\\GossipFrame\\AvailableQuestIcon:0|t " or ""
        local zoneText = entry.isQuest and entry.zoneName and entry.zoneName ~= "" and (" |cff9d9d9d(" .. entry.zoneName .. ")|r") or ""
        nameFS:SetText(prefix .. elementData.color .. entry.name .. "|r" .. zoneText)
        local levelText = entry.level and entry.level > 1 and (elementData.color .. TrainerSpells:Trans("LID_LVL") .. " " .. entry.level .. "|r  ") or ""
        if entry.isQuest then
            if entry.known then
                levelFS:SetText(levelText .. elementData.color .. TrainerSpells:Trans("LID_MOUNT_COMPLETED") .. "|r")
            else
                levelFS:SetText(levelText .. "|cff00ff00" .. TrainerSpells:Trans("LID_MOUNT_FREE") .. "|r")
            end
        elseif entry.baseCost and entry.baseCost > 0 then
            local priceText = TrainerSpells.Pricing and TrainerSpells.Pricing.Text(entry.baseCost, entry.cost, false, entry.known and elementData.color or nil) or GetMoneyString(entry.cost or entry.baseCost, true)
            levelFS:SetText(levelText .. priceText)
        else
            levelFS:SetText(levelText)
        end

        nameFS:ClearAllPoints()
        nameFS:SetPoint("LEFT", icon, "RIGHT", 6, 0)
        local locations = entry.locations or {}
        local shown = math.min(#locations, 3)
        local rightAnchor = levelFS
        if shown > 0 then
            local locationSize = math.max(12, math.min(20, (rowFrame:GetHeight() or TrainerSpells.RowHeight) - 4))
            for index = 1, shown do
                local locationInfo = locations[index]
                local button = GetRowLocationButton(rowFrame, index)
                button:SetFrameLevel(rowFrame:GetFrameLevel() + 1)
                button:ClearAllPoints()
                button:SetPoint("RIGHT", levelFS, "LEFT", -6 - ((index - 1) * (locationSize + 3)), 0)
                button:SetSize(locationSize, locationSize)
                if locationInfo.questID then
                    button.icon:SetTexture("Interface\\GossipFrame\\AvailableQuestIcon")
                    button.icon:SetTexCoord(0, 1, 0, 1)
                else
                    button.icon:SetTexture("Interface\\Icons\\INV_Misc_Map_01")
                    button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
                end

                button.tsWaypointLocation = locationInfo
                button:SetScript("OnEnter", function(sel)
                    TrainerSpells.SecureMapClick.Attach(sel)
                    GameTooltip:SetOwner(sel, "ANCHOR_RIGHT")
                    GameTooltip:SetText(locationInfo.npcName or locationInfo.questName or TrainerSpells:Trans("LID_SOURCE"))
                    if locationInfo.questName and locationInfo.npcName then GameTooltip:AddLine(locationInfo.questName, 1, 0.82, 0) end
                    GameTooltip:AddLine(locationInfo.zoneName or tostring(locationInfo.uiMapID), 1, 1, 1)
                    if locationInfo.x and locationInfo.y then
                        GameTooltip:AddLine(("%s: %.1f, %.1f"):format(TrainerSpells:Trans("LID_COORDINATES"), locationInfo.x, locationInfo.y), 1, 0.82, 0)
                        GameTooltip:AddLine(TrainerSpells:Trans("LID_LEFTCLICK_SETWAYPOINT"), 0.2, 1, 0.2)
                    end
                    GameTooltip:Show()
                end)
                button:SetScript("OnLeave", GameTooltip_Hide)
                button:SetScript("OnClick", function() TrainerSpells:SetMapWaypoint(locationInfo) end)
                button:Show()
            end

            rightAnchor = rowFrame.locationButtons[shown]
        end

        local rewards = entry.rewards or {}
        local rewardCount = math.min(#rewards, 6)
        if rewardCount > 0 then
            local rewardSize = math.max(12, math.min(20, (rowFrame:GetHeight() or TrainerSpells.RowHeight) - 4))
            for index = 1, rewardCount do
                local itemID = rewards[index]
                local button = GetRowRewardButton(rowFrame, index)
                local rewardIcon = (C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(itemID)) or (GetItemIcon and GetItemIcon(itemID)) or 134400
                button:SetFrameLevel(rowFrame:GetFrameLevel() + 1)
                button:ClearAllPoints()
                button:SetPoint("RIGHT", rightAnchor, "LEFT", -6 - ((rewardCount - index) * (rewardSize + 2)), 0)
                button:SetSize(rewardSize, rewardSize)
                button.icon:SetTexture(rewardIcon)
                button:SetScript("OnEnter", function(sel)
                    pendingSpellTooltipExtra = nil
                    pendingItemTooltipExtra = {itemID = itemID, previewHint = true}
                    GameTooltip:SetOwner(sel, "ANCHOR_RIGHT")
                    GameTooltip:SetItemByID(itemID)
                    GameTooltip:Show()
                end)
                button:SetScript("OnLeave", function(sel)
                    pendingItemTooltipExtra = nil
                    GameTooltip_Hide(sel)
                end)
                button:SetScript("OnClick", function() TrainerSpells:PreviewMountItem(itemID) end)
                button:Show()
            end

            rightAnchor = rowFrame.rewardButtons[1]
        end

        nameFS:SetPoint("RIGHT", rightAnchor, "LEFT", -6, 0)

        rowFrame:EnableMouse(true)
        rowFrame:SetScript("OnEnter", function(sel)
            pendingItemTooltipExtra = nil
            GameTooltip:SetOwner(sel, "ANCHOR_RIGHT")
            if entry.isQuest or not entry.spellID then
                pendingSpellTooltipExtra = nil
                if TrainerSpells.AddMountTooltip then TrainerSpells:AddMountTooltip(GameTooltip, entry) end
                GameTooltip:Show()
            else
                pendingSpellTooltipExtra = {spellID = entry.spellID, mountEntry = entry}
                GameTooltip:SetSpellByID(entry.spellID)
                GameTooltip:Show()
            end
        end)

        rowFrame:SetScript("OnLeave", function(sel)
            pendingSpellTooltipExtra = nil
            GameTooltip_Hide(sel)
        end)

        rowFrame:SetScript("OnMouseUp", function(_, button)
            if button ~= "LeftButton" then return end
            if entry.spellID and TrainerSpells:TryInsertSpellLink(entry.spellID) then return true end
            if locations[1] then TrainerSpells:SetMapWaypoint(locations[1]) end
        end)
    else
        local entry = elementData.entry
        local leftInset = 4 + ((elementData.rowDepth or 0) * 16)
        if entry.recipeItemID then
            local bookButton = GetRowRecipeItemButton(rowFrame)
            local bookIcon = (C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(entry.recipeItemID)) or 133735
            bookButton:SetFrameLevel(rowFrame:GetFrameLevel() + 1)
            bookButton:ClearAllPoints()
            bookButton:SetPoint("LEFT", rowFrame, "LEFT", leftInset, 0)
            bookButton:SetSize(iconSize, iconSize)
            bookButton.icon:SetTexture(bookIcon)
            bookButton:SetScript("OnEnter", function(sel)
                GameTooltip:SetOwner(sel, "ANCHOR_RIGHT")
                GameTooltip:SetItemByID(entry.recipeItemID)
                GameTooltip:Show()
            end)
            bookButton:SetScript("OnLeave", GameTooltip_Hide)
            bookButton:SetScript("OnClick", function(sel, mouseButton)
                if mouseButton == "LeftButton" then
                    local getItemInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
                    local itemLink = getItemInfo and select(2, getItemInfo(entry.recipeItemID))
                    if TrainerSpells:TryInsertChatLink(itemLink) then return end
                elseif mouseButton == "RightButton" and not entry.levelText then
                    TrainerSpells:ShowIgnoreMenu(sel, entry)
                end
            end)
            bookButton:Show()
            icon:ClearAllPoints()
            icon:SetPoint("LEFT", bookButton, "RIGHT", 3, 0)
            leftInset = leftInset + iconSize + 3
        elseif elementData.rowDepth and elementData.rowDepth > 0 then
            icon:ClearAllPoints()
            icon:SetPoint("LEFT", rowFrame, "LEFT", leftInset, 0)
        end
        icon:SetTexture(entry.icon)
        local rankSubtext = GetLocalizedRankText(entry.spellID, entry.rankNum, entry.hasRealRank)
        local passiveSubtext = GetLocalizedPassiveText(entry.spellID)
        local subtexts = {}
        if rankSubtext then table.insert(subtexts, rankSubtext) end
        if passiveSubtext and passiveSubtext ~= rankSubtext then table.insert(subtexts, passiveSubtext) end
        local rankText = #subtexts > 0 and (" " .. Colors.RANK .. "(" .. table.concat(subtexts, ") (") .. ")|r") or ""
        local nameColor = elementData.dimName and Colors.DIM_NAME or Colors.SPELL_NAME
        nameFS:SetText(nameColor .. entry.name .. "|r" .. rankText)
        if entry.levelText then
            rowFrame.levelFull = entry.levelText
            levelFS:SetText(rowFrame.levelFull)
        elseif elementData.showLevel then
            if elementData.levelLabel then
                local levelPrefix = entry.levelReq and (TrainerSpells:Trans("LID_LVL") .. " " .. entry.levelReq .. " ") or ""
                local levelColor = elementData.colorLevel and elementData.color or Colors.RANK
                rowFrame.levelFull = levelColor .. levelPrefix .. elementData.levelLabel .. " " .. entry.level .. "|r"
            else
                rowFrame.levelFull = GetLevelDiffColorCode(entry.level) .. "Level " .. entry.level .. "|r"
                rowFrame.levelShort = GetLevelDiffColorCode(entry.level) .. entry.level .. "|r"
            end
            levelFS:SetText(rowFrame.levelFull)
        end

        if elementData.costColumn then
            SetFontSize(costFS, fontSize)
            costFS:ClearAllPoints()
            costFS:SetPoint("RIGHT", rowFrame, "RIGHT", -4, 0)
            costFS:Show()
            costFS:SetWidth(GetCostColumnWidth(costFS, elementData.costColumn, fontSize))
            if entry.questReward then
                costFS:SetText("|cffffd100!|r")
            elseif entry.bookItem then
                costFS:SetText("|cff66ccff" .. TrainerSpells:Trans("LID_BOOK") .. "|r")
            elseif entry.baseCost ~= nil or (entry.cost and entry.cost > 0) then
                local costColor = elementData.dimName and Colors.DIM_NAME or ((GetMoney() or 0) >= entry.cost and "|cffffffff" or "|cffff3333")
                costFS:SetText(costColor .. TrainerSpells.Pricing.Text(entry.baseCost, entry.cost, entry.baseCostEstimated, costColor) .. "|r")
            else
                costFS:SetText("")
            end

            levelFS:ClearAllPoints()
            levelFS:SetPoint("RIGHT", costFS, "LEFT", -12, 0)
        end

        if (entry.isProfessionRecipe or entry.isGatherable) and entry.source then
            SetFontSize(sourceFS, fontSize)
            sourceFS:ClearAllPoints()
            sourceFS:SetPoint("RIGHT", levelFS, "LEFT", -8, 0)
            sourceFS:SetWidth(math.max(80, math.min(150, (rowFrame:GetWidth() or 420) * 0.32)))
            local eventName = entry.eventKey and TrainerSpells.GetRecipeEventName and TrainerSpells:GetRecipeEventName(entry.eventKey)
            local eventColor = eventName and TrainerSpells:IsRecipeEventKnownActive(entry.eventKey) and "|cff40ff40" or "|cffff8040"
            sourceFS:SetText((eventName and (eventColor .. "[" .. eventName .. "]|r ") or "") .. "|cffaaaaaa" .. entry.source .. "|r")
            sourceFS:Show()
            nameFS:ClearAllPoints()
            nameFS:SetPoint("LEFT", icon, "RIGHT", 6, 0)
            nameFS:SetPoint("RIGHT", sourceFS, "LEFT", -8, 0)
        end

        local locations = nil
        if entry.sourceLocations and #entry.sourceLocations > 0 then
            locations = {}
            for _, loc in ipairs(entry.sourceLocations) do
                if loc.uiMapID and loc.uiMapID > 0 and loc.x and loc.y then table.insert(locations, loc) end
            end
        end

        if locations and #locations > 0 then
            local locationSize = math.max(12, math.min(20, (rowFrame:GetHeight() or TrainerSpells.RowHeight) - 4))
            local shown = math.min(3, #locations)
            for index = 1, shown do
                local locationInfo = locations[index]
                local button = GetRowLocationButton(rowFrame, index)
                button:ClearAllPoints()
                button:SetPoint("RIGHT", levelFS, "LEFT", -6 - ((index - 1) * (locationSize + 3)), 0)
                button:SetSize(locationSize, locationSize)
                if locationInfo.questID then
                    button.icon:SetTexture("Interface\\GossipFrame\\AvailableQuestIcon")
                    button.icon:SetTexCoord(0, 1, 0, 1)
                else
                    button.icon:SetTexture("Interface\\Icons\\INV_Misc_Map_01")
                    button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
                end

                button.tsWaypointLocation = locationInfo
                button:SetScript("OnEnter", function(sel)
                    TrainerSpells.SecureMapClick.Attach(sel)
                    GameTooltip:SetOwner(sel, "ANCHOR_RIGHT")
                    GameTooltip:SetText(locationInfo.questName or locationInfo.npcName or TrainerSpells:Trans("LID_SOURCE"))
                    if locationInfo.questName and locationInfo.npcName then GameTooltip:AddLine(locationInfo.npcName, 1, 0.82, 0) end
                    GameTooltip:AddLine(locationInfo.zoneName or (C_Map and C_Map.GetAreaInfo and C_Map.GetAreaInfo(locationInfo.uiMapID)) or tostring(locationInfo.uiMapID), 1, 1, 1)
                    GameTooltip:AddLine(("%s: %.1f, %.1f"):format(TrainerSpells:Trans("LID_COORDINATES"), locationInfo.x, locationInfo.y), 1, 0.82, 0)
                    local classHint = (locationInfo.class or entry.classReq) and TrainerSpells.GetRecipeClassHint and TrainerSpells:GetRecipeClassHint(locationInfo.class or entry.classReq)
                    if classHint then GameTooltip:AddLine(classHint, 1, 1, 1, true) end
                    GameTooltip:AddLine(TrainerSpells:Trans("LID_LEFTCLICK_SETWAYPOINT"), 0.2, 1, 0.2)
                    GameTooltip:Show()
                end)
                button:SetScript("OnLeave", GameTooltip_Hide)
                button:SetScript("OnClick", function() TrainerSpells:SetMapWaypoint(locationInfo) end)
                button:Show()
            end

            sourceFS:ClearAllPoints()
            sourceFS:SetPoint("RIGHT", rowFrame.locationButtons[shown], "LEFT", -5, 0)
            if not sourceFS:IsShown() then nameFS:SetPoint("RIGHT", rowFrame.locationButtons[shown], "LEFT", -5, 0) end
        end

        if sourceFS:IsShown() then rowFrame.levelShort = nil end
        rowFrame.levelNameLeft = leftInset + iconSize + 6
        FitRowLevel(rowFrame)

        rowFrame:EnableMouse(true)
        rowFrame:SetScript("OnEnter", function(sel)
            GameTooltip:SetOwner(sel, "ANCHOR_RIGHT")
            local showCost = elementData.showCostTooltip and entry.cost ~= nil
            if entry.spellID then
                pendingSpellTooltipExtra = {
                    spellID = entry.spellID,
                    showCost = showCost,
                    cost = entry.cost,
                    priceEntry = entry,
                    source = entry.source,
                    classReq = entry.classReq,
                    questReward = entry.questReward,
                    questStart = entry.questStart,
                    bookItem = entry.bookItem,
                    missingRequirements = entry.missingRequirements,
                }

                GameTooltip:SetSpellByID(entry.spellID)
            elseif entry.itemID then
                pendingSpellTooltipExtra = nil
                pendingItemTooltipExtra = entry.tooltipLines and {itemID = entry.itemID, lines = entry.tooltipLines} or nil
                GameTooltip:SetItemByID(entry.itemID)
            else
                pendingSpellTooltipExtra = nil
                pendingItemTooltipExtra = nil
                GameTooltip:SetText(entry.name)
                if entry.missingRequirements and #entry.missingRequirements > 0 then GameTooltip:AddLine(TrainerSpells:Trans("LID_REQUIRES") .. ": " .. table.concat(entry.missingRequirements, ", "), 1, 0.2, 0.2, true) end
                if showCost then
                    local canAfford = not entry.cost or entry.cost == 0 or (GetMoney() or 0) >= entry.cost
                    local costColor = canAfford and "|cffffffff" or "|cffff3333"
                    if entry.baseCost == nil then GameTooltip:AddLine(TrainerSpells:Trans("LID_COSTS") .. ": " .. costColor .. FormatCost(entry.cost) .. "|r", 1, 1, 1) end
                    TrainerSpells.Pricing.AddTooltip(GameTooltip, entry)
                    GameTooltip:AddLine(TrainerSpells:Trans("LID_OWNGOLD") .. ": " .. GetMoneyString(GetMoney() or 0, true), 1, 1, 1)
                end

                if entry.bookItem then
                    local bookName = TrainerSpells:GetBookItemName(entry.bookItem)
                    if bookName then GameTooltip:AddLine(bookName, 0.4, 0.8, 1, true) end
                    local bookSource = TrainerSpells:FormatBookSource(entry.bookItem)
                    if bookSource then GameTooltip:AddLine(TrainerSpells:Trans("LID_SOURCE") .. ": " .. bookSource, 0.9, 0.9, 0.9, true) end
                end
                if entry.source then GameTooltip:AddLine(TrainerSpells:Trans("LID_SOURCE") .. ": " .. entry.source, 0.9, 0.9, 0.9, true) end
                local classHint = entry.classReq and TrainerSpells.GetRecipeClassHint and TrainerSpells:GetRecipeClassHint(entry.classReq)
                if classHint then GameTooltip:AddLine(classHint, 1, 1, 1, true) end
            end

            local eventHint = entry.eventKey and TrainerSpells.GetRecipeEventHint and TrainerSpells:GetRecipeEventHint(entry.eventKey)
            if eventHint then GameTooltip:AddLine(eventHint, 1, 1, 1, true) end
            if entry.details then GameTooltip:AddLine(entry.details, 1, 1, 1, true) end
            GameTooltip:Show()
        end)

        rowFrame:SetScript("OnLeave", function(sel)
            pendingSpellTooltipExtra = nil
            pendingItemTooltipExtra = nil
            GameTooltip_Hide(sel)
        end)

        rowFrame:SetScript("OnMouseUp", function(sel, button)
            if button == "LeftButton" then
                local itemLink = entry.itemLink
                if not itemLink and entry.itemID then
                    local getItemInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
                    itemLink = getItemInfo and select(2, getItemInfo(entry.itemID))
                end
                if TrainerSpells:TryInsertChatLink(itemLink) or TrainerSpells:TryInsertSpellLink(entry.spellID) then return true end
            end
            if button == "LeftButton" and entry.questStart and entry.questStart.uiMapID then
                TrainerSpells:SetMapWaypoint(entry.questStart)
            elseif button == "RightButton" and not entry.levelText and not entry.isGatherable then
                TrainerSpells:ShowIgnoreMenu(sel, entry)
            end
        end)
    end
end

TrainerSpells.TextTheme = {
    TEXT = {0.25, 0.13, 0},
    DIM = {0.45, 0.38, 0.3},
    PAGE_BRIGHTNESS = 0.8,
    LIGHT_THRESHOLD = 0.4,
    TARGET_LUMINANCE = 0.35,
    BOOK_TEXTURES = {"BookBGLeft", "BookBGRight", "BookBGHalved"},
    ROW_FONTS = {"nameFS", "levelFS", "countFS", "costFS", "sourceFS"},
}

function TrainerSpells:IsOnLightBackground(frame)
    if not frame then return false end
    local book = PlayerSpellsFrame and PlayerSpellsFrame.SpellBookFrame
    local own = frame
    while own and own ~= book do
        if own.tsLightBackground ~= nil then return own.tsLightBackground end
        own = own:GetParent()
    end
    if not book then return false end
    local parent = frame
    while parent and parent ~= book do
        if parent.tsLightBackground ~= nil then return parent.tsLightBackground end
        parent = parent:GetParent()
    end
    if not parent then return false end
    local theme, brightness = self.TextTheme, 0
    for _, key in ipairs(theme.BOOK_TEXTURES) do
        local texture = book[key]
        if texture and texture:IsShown() then
            local r, g, b, a = texture:GetVertexColor()
            brightness = math.max(brightness, (0.299 * r + 0.587 * g + 0.114 * b) * (a or 1) * theme.PAGE_BRIGHTNESS)
        end
    end
    return brightness >= theme.LIGHT_THRESHOLD
end

function TrainerSpells:ToLightBackgroundColor(r, g, b)
    local theme = self.TextTheme
    local high, low = math.max(r, g, b), math.min(r, g, b)
    if high - low < 0.15 then
        local t = math.max(0, math.min(1, (1 - high) / 0.5))
        local text, dim = theme.TEXT, theme.DIM
        return text[1] + (dim[1] - text[1]) * t, text[2] + (dim[2] - text[2]) * t, text[3] + (dim[3] - text[3]) * t
    end
    local luminance = 0.299 * r + 0.587 * g + 0.114 * b
    local scale = luminance > theme.TARGET_LUMINANCE and theme.TARGET_LUMINANCE / luminance or 1
    return r * scale, g * scale, b * scale
end

function TrainerSpells:ToLightBackgroundText(text)
    if type(text) ~= "string" or text == "" then return text end
    return (text:gsub("|c(%x%x)(%x%x)(%x%x)(%x%x)", function(alpha, r, g, b)
        local nr, ng, nb = self:ToLightBackgroundColor(tonumber(r, 16) / 255, tonumber(g, 16) / 255, tonumber(b, 16) / 255)
        return ("|c%s%02x%02x%02x"):format(alpha, math.floor(nr * 255 + 0.5), math.floor(ng * 255 + 0.5), math.floor(nb * 255 + 0.5))
    end))
end

function TrainerSpells:ApplyFontStringTheme(fontString, light)
    if not fontString then return end
    if not fontString.tsBaseColor then fontString.tsBaseColor = {fontString:GetTextColor()} end
    if not fontString.tsBaseShadow then
        local r, g, b, a = fontString:GetShadowColor()
        local x, y = fontString:GetShadowOffset()
        fontString.tsBaseShadow = {r or 0, g or 0, b or 0, a or 1, x or 0, y or 0}
    end
    local base, shadow = fontString.tsBaseColor, fontString.tsBaseShadow
    local font, size, flags = fontString:GetFont()
    if light then
        if flags and flags:find("OUTLINE", 1, true) then
            local plainFlags = flags:gsub("THICKOUTLINE", ""):gsub("OUTLINE", ""):gsub("^,+", ""):gsub(",+$", "")
            if fontString:SetFont(font, size, plainFlags) then fontString.tsOutlineFlags = flags end
        end
        fontString:SetTextColor(self:ToLightBackgroundColor(base[1], base[2], base[3]))
        fontString:SetShadowColor(0, 0, 0, 0)
        fontString:SetShadowOffset(0, 0)
    else
        if fontString.tsOutlineFlags then
            fontString:SetFont(font, size, fontString.tsOutlineFlags)
            fontString.tsOutlineFlags = nil
        end
        fontString:SetTextColor(base[1], base[2], base[3], base[4])
        fontString:SetShadowColor(shadow[1], shadow[2], shadow[3], shadow[4])
        fontString:SetShadowOffset(shadow[5], shadow[6])
    end
end

function TrainerSpells:ApplyPanelTextTheme(frame, extraFontStrings)
    if not frame then return end
    local light = self:IsOnLightBackground(frame)
    for _, region in ipairs({frame:GetRegions()}) do
        if region:GetObjectType() == "FontString" then self:ApplyFontStringTheme(region, light) end
    end
    for _, fontString in ipairs(extraFontStrings or {}) do
        if fontString then self:ApplyFontStringTheme(fontString, light) end
    end
end

function TrainerSpells:ApplyRowTextTheme(rowFrame, elementData)
    local light = not elementData.isHeader and self:IsOnLightBackground(rowFrame)
    for _, key in ipairs(self.TextTheme.ROW_FONTS) do
        self:ApplyFontStringTheme(rowFrame[key], light)
    end
    if not light then return end
    for _, key in ipairs(self.TextTheme.ROW_FONTS) do
        local fontString = rowFrame[key]
        if fontString then fontString:SetText(self:ToLightBackgroundText(fontString:GetText())) end
    end
    if rowFrame.levelFull then
        rowFrame.levelFull = self:ToLightBackgroundText(rowFrame.levelFull)
        rowFrame.levelShort = self:ToLightBackgroundText(rowFrame.levelShort)
        FitRowLevel(rowFrame)
    end
end

TrainerSpells.BuildScrollRow = TrainerSpells.InitScrollRow
function TrainerSpells:InitScrollRow(rowFrame, elementData, rowHeight)
    self:BuildScrollRow(rowFrame, elementData, rowHeight)
    self:ApplyRowTextTheme(rowFrame, elementData)
end

do
    local perfActive = false
    local perfData = {}
    local perfCounts = {}
    local perfFrame
    local function WrapPerf(tbl, key, label)
        local orig = tbl and tbl[key]
        if type(orig) ~= "function" then return end
        tbl[key] = function(...)
            local t0 = debugprofilestop()
            local r1, r2, r3, r4, r5, r6, r7 = orig(...)
            local dt = debugprofilestop() - t0
            perfData[label] = (perfData[label] or 0) + dt
            perfCounts[label] = (perfCounts[label] or 0) + 1
            return r1, r2, r3, r4, r5, r6, r7
        end
    end

    SLASH_TRAINERSPELLSPERF1 = "/tsperf"
    SlashCmdList["TRAINERSPELLSPERF"] = function()
        if perfActive then
            perfActive = false
            if perfFrame then perfFrame:SetScript("OnUpdate", nil) end
            print("TrainerSpells perf OFF")
            return
        end

        perfActive = true
        if not perfFrame then
            WrapPerf(TrainerSpells, "InitScrollRow", "InitRow")
            WrapPerf(TrainerSpells, "BuildScrollRow", "RowBody")
            WrapPerf(TrainerSpells, "ApplyRowTextTheme", "Theme")
            WrapPerf(TrainerSpells, "ApplyRowStripe", "Stripe")
            WrapPerf(TrainerSpells, "ApplyRowInteraction", "Interact")
            WrapPerf(TrainerSpells, "PrepareGamepadNavigation", "Gamepad")
            WrapPerf(TrainerSpells, "GetRowCategoryBackground", "Backdrop")
            WrapPerf(TrainerSpells, "SetScrollBoxItems", "SetItems")
            WrapPerf(TrainerSpells, "RunDetached", "Detach")
            WrapPerf(TrainerSpells, "AppendRecipeSourceItems", "SrcGrp")
            WrapPerf(TrainerSpells, "ClassifyEntriesAsync", "ClassAsync")
            WrapPerf(TrainerSpells, "GetSpellInfo", "SpellInfo")
            for _, sbName in ipairs({"TrainerSpellsProfessionScrollBox", "TrainerSpellsScrollBox"}) do
                local sb = _G[sbName]
                if sb then
                    WrapPerf(sb, "SetDataProvider", "SetDP")
                    WrapPerf(sb, "FullUpdate", "FullUp")
                    WrapPerf(sb, "Update", "SBUp")
                    local v = sb.GetView and sb:GetView()
                    if v then
                        WrapPerf(v, "RecalculateExtentWithPadding", "VExt")
                        WrapPerf(v, "ValidateDataRange", "VRange")
                        WrapPerf(v, "InvokeInitializers", "VInit")
                        WrapPerf(v, "AcquireInternal", "VAcq")
                        WrapPerf(v, "Release", "VRel")
                    end
                end
            end
            perfFrame = CreateFrame("Frame")
        end

        local last = debugprofilestop()
        perfFrame:SetScript("OnUpdate", function()
            local now = debugprofilestop()
            local dt = now - last
            last = now
            if dt > 50 then
                local parts = {}
                for k, v in pairs(perfData) do
                    if v >= 1 then table.insert(parts, k .. "=" .. math.floor(v) .. "ms(" .. (perfCounts[k] or 0) .. ")") end
                end
                table.sort(parts)
                print("TSPERF frame=" .. math.floor(dt) .. "ms " .. table.concat(parts, " "))
            end
            wipe(perfData)
            wipe(perfCounts)
        end)
        print("TrainerSpells perf ON (taintLog=" .. tostring(GetCVar and GetCVar("taintLog")) .. " scriptProfile=" .. tostring(GetCVar and GetCVar("scriptProfile")) .. " gamepad=" .. tostring(TrainerSpells.IsGamepadNavActive()) .. ")")
    end
end
