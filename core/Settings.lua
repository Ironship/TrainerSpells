local _, TrainerSpells = ...
TrainerSpells.LANGUAGES = {{"English", "enUS"}, {"Deutsch", "deDE"}, {"Español (España)", "esES"}, {"Español (México)", "esMX"}, {"Français", "frFR"}, {"Italiano", "itIT"}, {"한국어", "koKR"}, {"Português (Brasil)", "ptBR"}, {"Русский", "ruRU"}, {"简体中文", "zhCN"}, {"繁體中文", "zhTW"}}
TrainerSpells.LanguageNames = {}
for _, info in ipairs(TrainerSpells.LANGUAGES) do
    TrainerSpells.LanguageNames[info[2]] = info[1]
end

function TrainerSpells:GetLanguage()
    local lang = type(TrainerSpells_Global) == "table" and TrainerSpells_Global.language or nil
    if lang ~= nil and self.LanguageNames[lang] ~= nil then return lang end
    if self.LanguageNames[GetLocale()] ~= nil then return GetLocale() end
    return "enUS"
end

function TrainerSpells:GetLanguageName(lang)
    lang = lang or self:GetLanguage()
    return self.LanguageNames[lang] or lang
end

function TrainerSpells:SetLanguage(lang)
    if self.LanguageNames[lang] == nil or lang == self:GetLanguage() then return end
    TrainerSpells_Global = TrainerSpells_Global or {}
    if lang == GetLocale() then
        TrainerSpells_Global.language = nil
    else
        TrainerSpells_Global.language = lang
    end

    self:RefreshLanguage()
end

TrainerSpells.LibTrans = TrainerSpells.Trans
function TrainerSpells:Trans(key, lang, ...)
    return TrainerSpells.LibTrans(self, key, lang or TrainerSpells:GetLanguage(), ...)
end

function TrainerSpells:RefreshLanguage()
    local win = self.SettingsWindow
    if win then
        local shown = win:IsShown()
        local point = {win:GetPoint(1)}
        local width, height = win:GetSize()
        win:Hide()
        self.SettingsWindow = nil
        self.SettingCheckboxes = {}
        if shown then
            self:ToggleSettings()
            local newWin = self.SettingsWindow
            if newWin and point[1] then
                newWin:ClearAllPoints()
                newWin:SetPoint(unpack(point))
                newWin:SetSize(width, height)
            end
        end
    end

    if self.WhatsNew then self.WhatsNew:RefreshLanguage() end
    if self.UpdateRecipeMapPinsLanguage then self:UpdateRecipeMapPinsLanguage() end
    if self.SkillBar and self.SkillBar.Refresh then self.SkillBar.Refresh() end
    if TrainerSpells_Refresh then TrainerSpells_Refresh() end
    if TrainerSpells_ProfessionRefresh then TrainerSpells_ProfessionRefresh() end
end

function TrainerSpells:AddLanguageButton(win)
    local function SelectLanguage(lang)
        self:SetLanguage(lang)
        if win:IsShown() then win:Raise() end
    end

    local function LanguageMenu(_, root)
        root:CreateTitle(self:Trans("LID_LANGUAGE"))
        for _, info in ipairs(self.LANGUAGES) do
            local lang = info[2]
            root:CreateRadio(format("%s (%s)", info[1], lang), function() return self:GetLanguage() == lang end, function() SelectLanguage(lang) end)
        end
    end

    local parent = win.titleBar or win
    local button
    if self:GetWoWBuild() == "RETAIL" and self:CheckTemplates("WowStyle1DropdownTemplate") then
        button = CreateFrame("DropdownButton", nil, parent, "WowStyle1DropdownTemplate")
        button:SetScale(0.8)
        button:SetSize(162.5, 25)
        button:SetPoint("TOPLEFT", parent, "TOPLEFT", 10, -1.25)
        button:SetSelectionText(function() return self:GetLanguageName() end)
        button:SetTooltip(function(tooltip) tooltip:SetText(self:Trans("LID_LANGUAGE")) end)
        button:SetupMenu(LanguageMenu)
    else
        button = self:CreateButton(nil, parent)
        button:SetSize(130, 20)
        button:SetPoint("TOPLEFT", parent, "TOPLEFT", 7, -2)
        button.Arrow = button:CreateTexture(nil, "OVERLAY")
        button.Arrow:SetTexture("Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up")
        button.Arrow:SetSize(16, 16)
        button.Arrow:SetPoint("RIGHT", button, "RIGHT", -2, 0)
        button:SetScript("OnClick", function(sel)
            if MenuUtil and MenuUtil.CreateContextMenu then
                MenuUtil.CreateContextMenu(sel, LanguageMenu)
            else
                local current = 1
                for i, info in ipairs(self.LANGUAGES) do
                    if info[2] == self:GetLanguage() then current = i end
                end

                SelectLanguage(self.LANGUAGES[current % #self.LANGUAGES + 1][2])
            end
        end)

        button:SetScript("OnEnter", function(sel)
            GameTooltip:SetOwner(sel, "ANCHOR_RIGHT")
            GameTooltip:SetText(self:Trans("LID_LANGUAGE"))
            GameTooltip:Show()
        end)

        button:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end

    local function RefreshButton()
        button:SetText(self:GetLanguageName())
    end

    RefreshButton()
    win.Language = button
    return RefreshButton
end

TrainerSpells.TabSettings = {}
TrainerSpells.TabSettingKeys = {"spellbook", "class", "pet", "beasts", "trainers", "weapons", "mounts", "professions", "profession_skill", "profession_recipes", "profession_trainers", "compendium_class", "compendium_professions"}
TrainerSpells.SharedTabSettings = {
    TRAINERSPELLS_COMPENDIUM_CLASS = "compendium_class",
    TRAINERSPELLS_COMPENDIUM_PROFESSIONS = "compendium_professions"
}

function TrainerSpells:LoadTabSettings()
    for _, key in ipairs(self.TabSettingKeys) do
        self.TabSettings[key] = TrainerSpells_Character[key] ~= false
    end
end

TrainerSpells:LoadTabSettings()
TrainerSpells.TabSettingListeners = {}
TrainerSpells.SettingCheckboxes = {}
function TrainerSpells:OnTabSettingsChanged(listener)
    table.insert(self.TabSettingListeners, listener)
end

function TrainerSpells:ApplyTabSettings()
    if not self.SettingsReady then return end
    self:LoadTabSettings()
    for _, listener in ipairs(self.TabSettingListeners) do
        local ok, err = pcall(listener)
        if not ok and geterrorhandler then geterrorhandler()(err) end
    end

    self:RegisterCompendiumTabs()
    if self.SettingsWindow and self.SettingsWindow.UpdateDependencies then self.SettingsWindow:UpdateDependencies() end
end

TrainerSpells:RegisterSharedSettings({
    keys = {"TRAINERSPELLS_COMPENDIUM_CLASS", "TRAINERSPELLS_COMPENDIUM_PROFESSIONS"},
    getDB = function() return TrainerSpells_Character end,
    get = function(key) return TrainerSpells_Character[TrainerSpells.SharedTabSettings[key]] ~= false end,
    set = function(key, value) TrainerSpells_Character[TrainerSpells.SharedTabSettings[key]] = value end,
    onChange = function(key, value)
        local checkbox = TrainerSpells.SettingCheckboxes[TrainerSpells.SharedTabSettings[key]]
        if checkbox and checkbox.SetChecked then checkbox:SetChecked(value ~= false) end
        TrainerSpells:ApplyTabSettings()
    end
})

function TrainerSpells:IsTabEnabled(key)
    return self.TabSettings[key] ~= false
end

function TrainerSpells:FilterTabViews(views, prefix)
    local visible = {}
    for _, entry in ipairs(views) do
        if self:IsTabEnabled((prefix or "") .. (entry.view or entry.mode)) then table.insert(visible, entry) end
    end
    return visible
end

function TrainerSpells:HasSpellbookTabs()
    local _, classToken = UnitClass("player")
    return self:IsTabEnabled("class") or self:IsTabEnabled("trainers") and self.BuildClassTrainerItems ~= nil or self:IsTabEnabled("weapons") and self.BuildWeaponSkillItems ~= nil or self:IsTabEnabled("mounts") and self.BuildMountItems ~= nil or self:IsTabEnabled("pet") and self:HasPetClassData(classToken) or self:IsTabEnabled("beasts") and self.BuildBeastItems ~= nil
end

function TrainerSpells:GetTabLayout(key)
    return TrainerSpells_Character and TrainerSpells_Character[key] == "tabs" and "tabs" or "combined"
end

function TrainerSpells:HasProfessionTabs()
    return self:IsTabEnabled("profession_skill") or self:IsTabEnabled("profession_recipes") or self:IsTabEnabled("profession_trainers")
end

function TrainerSpells:GetSettingsWindowTitle()
    return format("|T%s:20:20|t TrainerSpells v%s", self:GetAddonIcon(), self:GetAddonVersion())
end

function TrainerSpells:GetSettingsWindow()
    if not self.SettingsWindow then
        local win = self:CreateUIWindow({
            name = "TrainerSpellsSettings",
            title = self:GetSettingsWindowTitle(),
            width = 520,
            height = 600,
            navigation = true
        })

        self.SettingsWindow = win
        self:AddLanguageButton(win)
        win:AddSearch()
        local discord = "https://discord.gg/ccgyNzSnfF"
        local footer = win:AddFooter({
            height = 24
        })

        footer.Discord = CreateFrame("EditBox", "TrainerSpellsSettingsDiscord", footer, "InputBoxTemplate")
        footer.Discord:SetPoint("LEFT", footer, "LEFT", 12, 0)
        footer.Discord:SetSize(220, 20)
        footer.Discord:SetAutoFocus(false)
        footer.Discord:SetText(discord)
        footer.Discord:SetCursorPosition(0)
        footer.Discord:SetScript("OnTextChanged", function(sel, userInput)
            if userInput then
                sel:SetText(discord)
                sel:HighlightText()
            end
        end)

        footer.Discord:SetScript("OnEditFocusGained", function(sel) sel:HighlightText() end)
        footer.Discord:SetScript("OnEscapePressed", function(sel) sel:ClearFocus() end)
        win:AddCategory({
            label = "LID_GENERAL",
            key = "general"
        })

        win:AddCheckbox({
            label = "LID_SHOWMINIMAPBUTTON",
            added = "2026-10-07",
            value = TrainerSpells_Character.showMinimapButton ~= false,
            func = function(value)
                TrainerSpells_Character.showMinimapButton = value
                if value then
                    self:ShowMMBtn("TrainerSpells")
                else
                    self:HideMMBtn("TrainerSpells")
                end
            end
        })

        if self.WhatsNew then self.WhatsNew:AddSettingsCheckbox(win, "2026-11-12") end
        if self.Pricing.IsForever() then self:AddTrainAllSetting(win) end

        if self.HunterBeasts then
            win:AddCheckbox({
                label = "LID_SHOW_BEAST_TOOLTIPS",
                added = "2026-11-09",
                value = TrainerSpells_Character.showBeastTooltips ~= false,
                func = function(value) TrainerSpells_Character.showBeastTooltips = value end
            })
        end

        win:AddCheckbox({
            label = "LID_RECIPE_TOOLTIPS",
            tooltip = "LID_RECIPE_TOOLTIPS_DESC",
            added = "2026-12-09",
            value = TrainerSpells_Character.recipeTooltips ~= false,
            func = function(value) TrainerSpells_Character.recipeTooltips = value end
        })

        if self.AutoRanks then
            local autoRanks = self.AutoRanks.Settings()
            win:AddCategory({
                label = "LID_SETTINGS_AUTORANKS",
                key = "autoranks",
                added = "2026-11-04"
            })

            local autoRanksBox = win:AddCheckbox({
                label = "LID_AUTORANKS",
                added = "2026-11-04",
                value = autoRanks.autoSpellRanks,
                func = function(value)
                    TrainerSpells_Character.autoSpellRanks = value
                    win:UpdateDependencies()
                    if value then self.AutoRanks.Schedule(0.2) end
                end
            })

            local reportBox = win:AddCheckbox({
                label = "LID_AUTORANKS_REPORT",
                added = "2026-11-04",
                value = autoRanks.autoSpellRanksReport,
                func = function(value) TrainerSpells_Character.autoSpellRanksReport = value end
            })

            win:AddDependency(reportBox, function() return TrainerSpells_Character.autoSpellRanks ~= false end)
            win:AddRequirement(reportBox, autoRanksBox)
        end

        win:AddCategory({
            label = "LID_SETTINGS_PRICES",
            key = "prices"
        })

        win:AddDropdown({
            label = "LID_SETTINGS_PRICEDISPLAY",
            added = "2026-10-07",
            value = TrainerSpells.Pricing.GetDisplayMode(),
            choices = {
                {
                    value = "both",
                    label = "LID_SETTINGS_PRICEDISPLAY_BOTH"
                },
                {
                    value = "discounted",
                    label = "LID_SETTINGS_PRICEDISPLAY_DISCOUNTED"
                },
                {
                    value = "base",
                    label = "LID_SETTINGS_PRICEDISPLAY_BASE"
                }
            },
            func = function(value)
                TrainerSpells_Character.priceDisplay = value
                if TrainerSpells_Refresh then TrainerSpells_Refresh() end
                if TrainerSpells_ProfessionRefresh then TrainerSpells_ProfessionRefresh() end
            end
        })

        for _, category in ipairs({
            {
                label = "LID_SETTINGS_SPELLBOOK",
                key = "spellbook",
                layout = "spellbookLayout",
                compendium = "compendium_class",
                compendiumLabel = "LID_SETTINGS_COMPENDIUM_CLASS",
                options = {{"class", "LID_CLASSTRAINER"}, {"pet", "LID_PETTRAINING"}, {"beasts", "LID_BEASTS"}, {"trainers","LID_CLASSTRAINERS"}, {"weapons", "LID_SETTINGS_WEAPONS"}, {"mounts", "LID_SETTINGS_MOUNTS", "2026-12-08"}}
            },
            {
                label = "LID_PROFESSIONS",
                key = "professions",
                layout = "professionLayout",
                compendium = "compendium_professions",
                compendiumLabel = "LID_SETTINGS_COMPENDIUM_PROFESSIONS",
                options = {{"profession_skill", "LID_PROFESSION_FROMTRAINER"}, {"profession_recipes", "LID_PROFESSION_OTHERRECIPES"}, {"profession_trainers", "LID_PROFESSION_FINDTRAINER"}}
            }
        }) do
            win:AddCategory({
                label = category.label,
                key = category.key
            })

            local function AddParent(key, label)
                local checkbox = win:AddCheckbox({
                    label = label,
                    added = "2026-10-07",
                    value = TrainerSpells_Character[key] ~= false,
                    func = function(value)
                        TrainerSpells_Character[key] = value
                        for sharedKey, setting in pairs(self.SharedTabSettings) do
                            if setting == key then self:SetSharedSetting(sharedKey, value) end
                        end

                        self:ApplyTabSettings()
                    end
                })

                self.SettingCheckboxes[key] = checkbox
                return checkbox
            end

            local layout = win:AddDropdown({
                label = "LID_SETTINGS_LAYOUT",
                value = self:GetTabLayout(category.layout),
                choices = {
                    {
                        value = "combined",
                        label = "LID_SETTINGS_LAYOUT_COMBINED"
                    },
                    {
                        value = "tabs",
                        label = "LID_SETTINGS_LAYOUT_TABS"
                    }
                },
                func = function(value)
                    TrainerSpells_Character[category.layout] = value
                    self:ApplyTabSettings()
                end
            })

            win:AddDependency(layout, function() return TrainerSpells_Character[category.key] ~= false end, 0)
            local addonTab = AddParent(category.key, "LID_SETTINGS_ADDONTAB")
            local children = {}
            for _, option in ipairs(category.options) do
                local key = option[1]
                local checkbox = win:AddCheckbox({
                    label = option[2],
                    added = option[3] or "2026-10-07",
                    value = TrainerSpells_Character[key] ~= false,
                    func = function(value)
                        TrainerSpells_Character[key] = value
                        self:ApplyTabSettings()
                    end
                })

                self.SettingCheckboxes[key] = checkbox
                win:AddDependency(checkbox, function() return TrainerSpells_Character[category.key] ~= false or TrainerSpells_Character[category.compendium] ~= false end)
                table.insert(children, checkbox)
            end

            local compendiumTab = AddParent(category.compendium, category.compendiumLabel)
            for _, checkbox in ipairs(children) do
                win:AddRequirement(checkbox, addonTab)
                win:AddRequirement(checkbox, compendiumTab)
            end

            if category.key == "professions" and self.CraftPricing then
                local pricing = self.CraftPricing
                local blocked = pricing.IsSkillUpForeverLoaded()
                local skillHeader = win:AddCategory({
                    label = "LID_SETTINGS_SKILLUP",
                    key = "professions_skillup",
                    sub = true,
                    desc = blocked and "LID_SKILLUP_FOREVER_CONFLICT" or nil,
                    added = "2026-12-10"
                })
                if blocked and skillHeader and skillHeader.Desc then skillHeader.Desc:SetTextColor(1, 0.65, 0.2) end

                local function RefreshSkillUI()
                    win:UpdateDependencies()
                    if self.SkillBar and self.SkillBar.Refresh then self.SkillBar.Refresh() end
                end

                local listBox = win:AddCheckbox({
                    label = "LID_SETTINGS_SKILLUP_LIST",
                    tooltip = blocked and "LID_SKILLUP_FOREVER_CONFLICT" or "LID_SETTINGS_SKILLUP_LIST_DESC",
                    added = "2026-12-10",
                    value = not blocked and TrainerSpells_Character.skillUpList ~= false,
                    func = function(value)
                        TrainerSpells_Character.skillUpList = value
                        RefreshSkillUI()
                    end
                })

                local detailBox = win:AddCheckbox({
                    label = "LID_SETTINGS_SKILLUP_DETAIL",
                    tooltip = blocked and "LID_SKILLUP_FOREVER_CONFLICT" or "LID_SETTINGS_SKILLUP_DETAIL_DESC",
                    added = "2026-12-10",
                    value = not blocked and TrainerSpells_Character.skillUpDetail ~= false,
                    func = function(value)
                        TrainerSpells_Character.skillUpDetail = value
                        RefreshSkillUI()
                    end
                })

                if listBox.SetMotionScriptsWhileDisabled then listBox:SetMotionScriptsWhileDisabled(true) end
                if detailBox.SetMotionScriptsWhileDisabled then detailBox:SetMotionScriptsWhileDisabled(true) end

                local priceSourceDropdown = win:AddDropdown({
                    label = "LID_SETTINGS_CRAFT_PRICESOURCE",
                    added = "2026-12-10",
                    value = pricing.GetPriceSourceMode(),
                    choices = {
                        {
                            value = "auto",
                            label = "LID_SETTINGS_PRICESOURCE_AUTO"
                        },
                        {
                            value = "tsm",
                            label = "LID_SETTINGS_PRICESOURCE_TSM"
                        },
                        {
                            value = "auctionator",
                            label = "LID_SETTINGS_PRICESOURCE_AUCTIONATOR"
                        }
                    },
                    func = function(value)
                        TrainerSpells_Character.craftPriceSource = value
                        if self.SkillBar and self.SkillBar.Refresh then self.SkillBar.Refresh() end
                    end
                })

                win:AddDependency(listBox, function()
                    local isBlocked = pricing.IsSkillUpForeverLoaded()
                    if isBlocked then listBox:SetChecked(false) end
                    return not isBlocked
                end, 0)

                win:AddDependency(detailBox, function()
                    local isBlocked = pricing.IsSkillUpForeverLoaded()
                    if isBlocked then detailBox:SetChecked(false) end
                    return not isBlocked
                end, 0)

                win:AddDependency(priceSourceDropdown, function()
                    return not pricing.IsSkillUpForeverLoaded() and (TrainerSpells_Character.skillUpList ~= false or TrainerSpells_Character.skillUpDetail ~= false)
                end, 0)
            end
        end

        if self.RefreshRecipeNameplates then
            local function RefreshNameplates()
                self:RefreshRecipeNameplates()
            end

            win:AddCategory({
                label = "LID_SETTINGS_NAMEPLATES",
                key = "nameplates",
                added = "2026-12-03"
            })

            local nameplateBox = win:AddCheckbox({
                label = "LID_RECIPE_NAMEPLATES",
                tooltip = "LID_RECIPE_NAMEPLATES_DESC",
                added = "2026-12-03",
                value = TrainerSpells_Character.recipeNameplates == true,
                func = function(value)
                    TrainerSpells_Character.recipeNameplates = value
                    win:UpdateDependencies()
                    RefreshNameplates()
                end
            })

            local anchorDropdown = win:AddDropdown({
                label = "LID_RECIPE_NAMEPLATE_ANCHOR",
                added = "2026-12-03",
                value = TrainerSpells_Character.recipeNameplateAnchor or "TOP",
                choices = {
                    {
                        value = "TOP",
                        label = "LID_RECIPE_NAMEPLATE_TOP"
                    },
                    {
                        value = "LEFT",
                        label = "LID_RECIPE_NAMEPLATE_LEFT"
                    },
                    {
                        value = "RIGHT",
                        label = "LID_RECIPE_NAMEPLATE_RIGHT"
                    }
                },
                func = function(value)
                    TrainerSpells_Character.recipeNameplateAnchor = value
                    RefreshNameplates()
                end
            })

            local offsetXSlider = win:AddSlider({
                label = "LID_RECIPE_NAMEPLATE_X",
                added = "2026-12-03",
                min = -60,
                max = 60,
                step = 1,
                value = tonumber(TrainerSpells_Character.recipeNameplateX) or 0,
                func = function(value)
                    TrainerSpells_Character.recipeNameplateX = value
                    RefreshNameplates()
                end
            })

            local offsetYSlider = win:AddSlider({
                label = "LID_RECIPE_NAMEPLATE_Y",
                added = "2026-12-03",
                min = -40,
                max = 40,
                step = 1,
                value = tonumber(TrainerSpells_Character.recipeNameplateY) or 0,
                func = function(value)
                    TrainerSpells_Character.recipeNameplateY = value
                    RefreshNameplates()
                end
            })

            local sizeSlider = win:AddSlider({
                label = "LID_RECIPE_NAMEPLATE_SIZE",
                added = "2026-12-03",
                min = 8,
                max = 40,
                step = 1,
                value = tonumber(TrainerSpells_Character.recipeNameplateSize) or 18,
                func = function(value)
                    TrainerSpells_Character.recipeNameplateSize = value
                    RefreshNameplates()
                end
            })

            local function IsNameplatesEnabled()
                return TrainerSpells_Character.recipeNameplates == true
            end

            for _, control in ipairs({anchorDropdown, offsetXSlider, offsetYSlider, sizeSlider}) do
                win:AddDependency(control, IsNameplatesEnabled)
                win:AddRequirement(control, nameplateBox)
            end
        end

        win:UpdateDependencies()
        win:Layout()
    end

    return self.SettingsWindow
end

function TrainerSpells:ToggleSettings()
    self:GetSettingsWindow():Toggle()
end

function TrainerSpells:AddTrainAllSetting(win, inNotice)
    local checkbox = win:AddCheckbox({
        label = "LID_TRAIN_ALL",
        added = "2026-11-12",
        tooltip = "LID_TRAIN_ALL_TOOLTIP",
        whatsNewControl = not inNotice and function(noticeWindow) return self:AddTrainAllSetting(noticeWindow, true) end,
        value = self:IsTrainAllEnabled(),
        func = function(value)
            TrainerSpells_Character.enableTrainAll = value
            if self.TrainAllSettingsCheckbox then self.TrainAllSettingsCheckbox:SetChecked(value) end
            if self.TrainAllNoticeCheckbox then self.TrainAllNoticeCheckbox:SetChecked(value) end
            if self.RefreshTrainerSelectionList then self.RefreshTrainerSelectionList() end
        end
    })
    if inNotice then
        self.TrainAllNoticeCheckbox = checkbox
    else
        self.TrainAllSettingsCheckbox = checkbox
    end

    return checkbox
end

function TrainerSpells:IsTrainAllEnabled()
    return TrainerSpells_Character.enableTrainAll == true
end

function TrainerSpells:InitializeSettings()
    TrainerSpells_Global = TrainerSpells_Global or {}
    TrainerSpells_Global.whatsNew = TrainerSpells_Global.whatsNew or {}
    self.WhatsNew = self:CreateUIWhatsNew({
        name = "TrainerSpellsWhatsNew",
        title = self:GetSettingsWindowTitle(),
        db = TrainerSpells_Global.whatsNew,
        since = "2026-11-12",
        getSettings = function() return self:GetSettingsWindow() end,
        addLanguageButton = function(win) return self:AddLanguageButton(win) end
    })

    self:LoadTabSettings()
    self.SettingsReady = true
    if TrainerSpells_Character.showMinimapButton == nil then TrainerSpells_Character.showMinimapButton = true end
    self:CreateMinimapButton({
        name = "TrainerSpells",
        icon = TrainerSpells:GetAddonIcon(),
        dbtab = TrainerSpells_Character,
        dbkey = "showMinimapButton",
        vTT = {{"TrainerSpells"}, {self:Trans("LID_SETTINGS_OPEN")}, {self:Trans("LID_SHIFTRIGHTCLICK"), self:Trans("LID_HIDEMINIMAPBUTTON")}},
        funcL = function() self:ToggleSettings() end,
        funcR = function() self:ToggleSettings() end,
        funcSR = function()
            TrainerSpells_Character.showMinimapButton = false
            self:HideMMBtn("TrainerSpells")
        end
    })

    self:AddSlash("ts", function() self:ToggleSettings() end)
    self:AddSlash("trainerspells", function() self:ToggleSettings() end)
    if self.RegisterBlizzOptions then
        self:RegisterBlizzOptions(function()
            local win = self:GetSettingsWindow()
            win:Show()
            win:Raise()
        end)
    end

    self:ApplyTabSettings()
end
