local _, TrainerSpells = ...
TrainerSpells_Global = TrainerSpells_Global or {}
TrainerSpells_Global.characters = TrainerSpells_Global.characters or {}
local RECIPE_ITEM_CLASS = Enum and Enum.ItemClass and Enum.ItemClass.Recipe or 9
local RECIPE_SUBCLASS_TO_PROFESSION = {
    [1] = "Leatherworking",
    [2] = "Tailoring",
    [3] = "Engineering",
    [4] = "Blacksmithing",
    [5] = "Cooking",
    [6] = "Alchemy",
    [7] = "First Aid",
    [8] = "Enchanting",
    [9] = "Fishing",
    [10] = "Jewelcrafting",
    [11] = "Inscription"
}

local function GetCharacterRecord()
    local key, name, realm = TrainerSpells:GetPlayerCharacterKey()
    if not key then return end
    if not realm then
        for otherKey, other in pairs(TrainerSpells_Global.characters) do
            if otherKey ~= key and type(other) == "table" and other.name == name then TrainerSpells_Global.characters[otherKey] = nil end
        end
    end

    local record = TrainerSpells_Global.characters[key] or {}
    TrainerSpells_Global.characters[key] = record
    record.name = name
    record.realm = realm
    record.class = select(2, UnitClass("player"))
    record.professions = record.professions or {}
    record.updatedAt = time and time() or nil
    return record, key
end

local function UpdateProfessionRecord(record, professionKey, professionName, skillLevel, maxSkillLevel)
    if not record or not professionKey then return nil end
    local profession = record.professions[professionKey] or {}
    record.professions[professionKey] = profession
    profession.name = professionName or TrainerSpells:GetProfessionName(professionKey)
    profession.skillLevel = skillLevel or profession.skillLevel or 0
    profession.maxSkillLevel = maxSkillLevel or profession.maxSkillLevel or 0
    profession.recipes = profession.recipes or {}
    return profession
end

local function SyncProfessionRoster()
    if not GetProfessions or not GetProfessionInfo then return end
    local record = GetCharacterRecord()
    if not record then return end
    local professionIndices = {GetProfessions()}
    local seen = {}
    local found = false
    for slot = 1, 6 do
        local professionIndex = professionIndices[slot]
        if professionIndex then
            local professionName, _, skillLevel, maxSkillLevel, _, _, skillLineID = GetProfessionInfo(professionIndex)
            local professionKey = TrainerSpells:GetProfessionKey(professionName, skillLineID)
            if professionKey then
                UpdateProfessionRecord(record, professionKey, professionName, skillLevel, maxSkillLevel)
                seen[professionKey] = true
                found = true
            end
        end
    end

    if found then
        for professionKey in pairs(record.professions) do
            if not seen[professionKey] then record.professions[professionKey] = nil end
        end
    end
end

local function GetOpenProfession()
    local professionInfo = C_TradeSkillUI and C_TradeSkillUI.GetBaseProfessionInfo and C_TradeSkillUI.GetBaseProfessionInfo()
    if type(professionInfo) == "table" then
        local professionName = professionInfo.parentProfessionName or professionInfo.professionName or professionInfo.name
        local professionKey = TrainerSpells:GetProfessionKey(nil, professionInfo.parentProfessionID)
            or TrainerSpells:GetProfessionKey(professionName, professionInfo.professionID)
        if professionKey then return professionKey, professionName, professionInfo.skillLevel, professionInfo.maxSkillLevel, professionInfo end
    end

    if GetTradeSkillLine then
        local professionName, skillLevel, maxSkillLevel = GetTradeSkillLine()
        if professionName and professionName ~= "" then return TrainerSpells:GetProfessionKey(professionName), professionName, skillLevel, maxSkillLevel end
    end
end

local function GetModernKnownRecipes(professionInfo)
    if not C_TradeSkillUI then return nil end
    if C_TradeSkillUI.GetProfessionSpells and professionInfo and professionInfo.profession and professionInfo.professionID then
        local ok, knownSpells = pcall(C_TradeSkillUI.GetProfessionSpells, professionInfo.profession, professionInfo.professionID)
        if ok and type(knownSpells) == "table" and next(knownSpells) then
            local known = {}
            for _, recipeID in pairs(knownSpells) do
                known[recipeID] = true
            end
            return known
        end
    end

    if not C_TradeSkillUI.GetAllRecipeIDs or not C_TradeSkillUI.GetRecipeInfo then return nil end
    local recipeIDs = C_TradeSkillUI.GetAllRecipeIDs()
    if type(recipeIDs) ~= "table" or not next(recipeIDs) then return nil end
    local known = {}
    for _, recipeID in pairs(recipeIDs) do
        local recipeInfo = C_TradeSkillUI.GetRecipeInfo(recipeID)
        if recipeInfo and recipeInfo.learned then known[recipeID] = true end
    end
    return known
end

local function GetLegacyKnownRecipes()
    if not GetNumTradeSkills or not GetTradeSkillInfo or not GetTradeSkillRecipeLink then return nil end
    local known = {}
    local found = false
    for index = 1, GetNumTradeSkills() do
        local _, skillType = GetTradeSkillInfo(index)
        if skillType and skillType ~= "header" and skillType ~= "subheader" then
            local link = GetTradeSkillRecipeLink(index)
            local recipeID = link and tonumber(link:match("enchant:(%d+)") or link:match("spell:(%d+)"))
            if recipeID then
                known[recipeID] = true
                found = true
            end
        end
    end
    return found and known or nil
end

function TrainerSpells:SyncOpenProfessionRecipes()
    SyncProfessionRoster()
    local professionKey, professionName, skillLevel, maxSkillLevel, professionInfo = GetOpenProfession()
    if not professionKey then return end
    local knownRecipes = GetModernKnownRecipes(professionInfo) or GetLegacyKnownRecipes()
    if not knownRecipes then return end
    local record = GetCharacterRecord()
    if not record then return end
    local profession = UpdateProfessionRecord(record, professionKey, professionName, skillLevel, maxSkillLevel)
    profession.recipes = knownRecipes
    profession.recipesScanned = true
    profession.updatedAt = time and time() or nil
    if TrainerSpells.RefreshRecipeNameplates then TrainerSpells:RefreshRecipeNameplates() end
    if TrainerSpells.RefreshRecipeMapPins then TrainerSpells:RefreshRecipeMapPins() end
    if TrainerSpells.ScheduleProfessionRefresh then TrainerSpells:ScheduleProfessionRefresh() end
end

function TrainerSpells:GetSavedCharacterProfessions()
    if not self.GetPlayerCharacterKey or type(TrainerSpells_Global) ~= "table" or type(TrainerSpells_Global.characters) ~= "table" then return nil end
    local key = self:GetPlayerCharacterKey()
    local record = key and TrainerSpells_Global.characters[key]
    return record and record.professions or nil
end

function TrainerSpells:GetRecipeQualityColor(spellID)
    local quality = self.RecipeQualityData and self.RecipeQualityData[spellID]
    if quality == nil then return nil end
    local color = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
    if color and color.hex then return color.hex end
    local getColor = C_Item and C_Item.GetItemQualityColor or GetItemQualityColor
    local _, _, _, hex = getColor and getColor(quality)
    if type(hex) == "string" and hex ~= "" then return "|c" .. hex end
    return nil
end

local recipeTwinsByName
local function GetRecipeTwins(name)
    if not recipeTwinsByName then
        recipeTwinsByName = {}
        for recipeID in pairs(TrainerSpells.SkillColorData or {}) do
            local recipeName = TrainerSpells:GetSpellInfo(recipeID)
            if recipeName and recipeName ~= "" then
                local list = recipeTwinsByName[recipeName] or {}
                recipeTwinsByName[recipeName] = list
                table.insert(list, recipeID)
            end
        end
    end
    return recipeTwinsByName[name]
end

local function IsRecipeIDKnown(spellID, savedRecipes)
    if C_TradeSkillUI and C_TradeSkillUI.GetRecipeInfo then
        local ok, info = pcall(C_TradeSkillUI.GetRecipeInfo, spellID)
        if ok and type(info) == "table" and info.learned == true then return true end
    end
    if IsPlayerSpell and IsPlayerSpell(spellID) then return true end
    if C_SpellBook and C_SpellBook.IsSpellKnown and C_SpellBook.IsSpellKnown(spellID) then return true end
    if IsSpellKnown and IsSpellKnown(spellID) then return true end
    return savedRecipes ~= nil and savedRecipes[spellID] ~= nil
end

function TrainerSpells:IsRecipeKnown(spellID, professionKey, savedProfessions)
    if type(spellID) ~= "number" then return false end
    savedProfessions = savedProfessions or self:GetSavedCharacterProfessions()
    local savedProf = professionKey and savedProfessions and savedProfessions[professionKey]
    local savedRecipes = savedProf and type(savedProf.recipes) == "table" and savedProf.recipes or nil
    if IsRecipeIDKnown(spellID, savedRecipes) then return true end
    local name = self:GetSpellInfo(spellID)
    if not name or name == "" then return false end
    for _, twinID in ipairs(GetRecipeTwins(name) or {}) do
        if twinID ~= spellID and IsRecipeIDKnown(twinID, savedRecipes) then return true end
    end
    return false
end

local function GetRecipeSpellID(tooltipData, itemLink)
    local learnLineType = Enum and Enum.TooltipDataLineType and Enum.TooltipDataLineType.ItemSpellTriggerLearn or 38
    for _, line in ipairs(tooltipData and tooltipData.lines or {}) do
        if line.type == learnLineType then
            if line.spellID then return line.spellID end
            for _, argument in ipairs(line.args or {}) do
                if argument.field == "spellID" and argument.intVal then return argument.intVal end
            end
        end
    end

    local _, spellID
    if C_Item and C_Item.GetItemSpell then
        _, spellID = C_Item.GetItemSpell(itemLink)
    elseif GetItemSpell then
        _, spellID = GetItemSpell(itemLink)
    end
    return spellID
end

local function GetItemClass(itemLink)
    if C_Item and C_Item.GetItemInfoInstant then
        local _, _, _, _, _, itemClassID, itemSubclassID = C_Item.GetItemInfoInstant(itemLink)
        return itemClassID, itemSubclassID
    end

    if GetItemInfoInstant then
        local _, _, _, _, _, itemClassID, itemSubclassID = GetItemInfoInstant(itemLink)
        return itemClassID, itemSubclassID
    end
end

local function GetRecipeProfession(recipeID, itemSubclassID)
    if C_TradeSkillUI and C_TradeSkillUI.GetTradeSkillLineForRecipe then
        local _, _, professionName = pcall(C_TradeSkillUI.GetTradeSkillLineForRecipe, recipeID)
        local professionKey = professionName and TrainerSpells:GetProfessionKey(professionName)
        if professionKey then return professionKey end
    end

    for professionKey, levels in pairs(TrainerSpells_RecipeData or {}) do
        for _, recipes in pairs(levels) do
            if recipes[recipeID] then return professionKey end
        end
    end
    return RECIPE_SUBCLASS_TO_PROFESSION[itemSubclassID]
end

local function GetCharacterDisplayName(character, currentRealm)
    if character.realm and character.realm ~= "" and character.realm ~= currentRealm then return character.name .. "-" .. character.realm end
    return character.name
end

local function IsCurrentCharacterRecipeKnown(recipeID)
    if C_TradeSkillUI and C_TradeSkillUI.GetRecipeInfo then
        local ok, recipeInfo = pcall(C_TradeSkillUI.GetRecipeInfo, recipeID)
        if ok and recipeInfo then return recipeInfo.learned and true or false end
    end

    if C_SpellBook and C_SpellBook.IsSpellKnown then return C_SpellBook.IsSpellKnown(recipeID) and true or nil end
    if IsSpellKnown then return IsSpellKnown(recipeID) and true or nil end
end

local recipeClassBySpell
local recipeClassByItem
local function IndexRecipeClassBucket(recipes)
    for spellID, data in pairs(recipes) do
        if type(data) == "table" and data.class then
            recipeClassBySpell[spellID] = data.class
            if data.recipeItemID then recipeClassByItem[data.recipeItemID] = data.class end
            for _, id in ipairs(data.recipeItemIDs or {}) do
                recipeClassByItem[id] = data.class
            end
        end
    end
end

local function GetRecipeClassReq(recipeID, itemID)
    if not recipeClassBySpell then
        recipeClassBySpell = {}
        recipeClassByItem = {}
        for _, skillLevels in pairs(TrainerSpellsBuiltin_ProfessionRecipe or {}) do
            for _, recipes in pairs(skillLevels) do
                IndexRecipeClassBucket(recipes)
            end
        end
    end

    if itemID and recipeClassByItem[itemID] then return recipeClassByItem[itemID] end
    if recipeID and recipeClassBySpell[recipeID] then return recipeClassBySpell[recipeID] end
    return nil
end

local function GetTooltipItemID(tooltipData, itemLink)
    local itemID = tooltipData and tooltipData.id
    if itemID then return tonumber(itemID) end
    if type(itemLink) == "string" then return tonumber(itemLink:match("item:(%d+)")) end
end

local function AddRecipeKnowledgeToTooltip(tooltip, tooltipData)
    local itemLink = tooltipData and tooltipData.hyperlink
    if not itemLink and tooltip.GetItem then _, itemLink = tooltip:GetItem() end
    local itemID = GetTooltipItemID(tooltipData, itemLink)
    if not itemLink and not itemID then return end
    local itemClassID, itemSubclassID = GetItemClass(itemLink or itemID)
    if itemClassID ~= RECIPE_ITEM_CLASS then return end
    local recipeID = itemLink and GetRecipeSpellID(tooltipData, itemLink) or nil
    local classReq = GetRecipeClassReq(recipeID, itemID)
    local classHint = classReq and TrainerSpells.GetRecipeClassHint and TrainerSpells:GetRecipeClassHint(classReq) or nil
    local missing = {}
    local professionKey = recipeID and GetRecipeProfession(recipeID, itemSubclassID) or nil
    local playerSkill
    if recipeID and professionKey then
        local currentKey, _, currentRealm = TrainerSpells:GetPlayerCharacterKey()
        local isForever = TrainerSpells:IsForever()
        local currentChar = currentKey and TrainerSpells_Global.characters[currentKey]
        local currentProf = currentChar and currentChar.professions and currentChar.professions[professionKey]
        if currentProf and tonumber(currentProf.skillLevel) then playerSkill = tonumber(currentProf.skillLevel) end
        for characterKey, character in pairs(TrainerSpells_Global.characters) do
            if not isForever or character.name and character.name:find(" ", 1, true) then
                local profession = character.professions and character.professions[professionKey]
                local known
                if characterKey == currentKey then known = IsCurrentCharacterRecipeKnown(recipeID) end
                if known == nil and profession and profession.recipes then known = profession.recipes[recipeID] and true or false end
                if profession and profession.recipesScanned and known == false then table.insert(missing, GetCharacterDisplayName(character, currentRealm)) end
            end
        end
    end

    if classHint or #missing > 0 then
        tooltip:AddLine(" ")
        if classHint then tooltip:AddLine(classHint, 1, 1, 1, true) end
        if #missing > 0 then
            table.sort(missing)
            tooltip:AddLine(TrainerSpells:Trans("LID_RECIPE_NOT_LEARNED_BY") .. ": " .. table.concat(missing, ", "), 1, 0.82, 0, true)
        end
    end

    if recipeID and TrainerSpells.SkillBar and TrainerSpells.SkillBar.AppendRecipeItemTooltip then
        TrainerSpells.SkillBar.AppendRecipeItemTooltip(tooltip, recipeID, playerSkill)
    end
end

if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, AddRecipeKnowledgeToTooltip)
elseif GameTooltip and GameTooltip:HasScript("OnTooltipSetItem") then
    GameTooltip:HookScript("OnTooltipSetItem", function(tooltip) AddRecipeKnowledgeToTooltip(tooltip) end)
end

local eventFrame = CreateFrame("Frame")
local professionSyncScheduled = false
local function ScheduleOpenProfessionSync()
    if professionSyncScheduled then return end
    if C_Timer then
        professionSyncScheduled = true
        C_Timer.After(0, function()
            professionSyncScheduled = false
            TrainerSpells:SyncOpenProfessionRecipes()
        end)
    else
        TrainerSpells:SyncOpenProfessionRecipes()
    end
end

for _, event in ipairs({"PLAYER_LOGIN", "SKILL_LINES_CHANGED", "TRADE_SKILL_SHOW", "TRADE_SKILL_UPDATE", "LEARNED_SPELL_IN_SKILL_LINE", "LEARNED_SPELL_IN_TAB", "PLAYER_LOGOUT", "NEW_RECIPE_LEARNED"}) do
    TrainerSpells:RegisterEvent(eventFrame, event)
end

eventFrame:SetScript("OnEvent", function(_, event, arg1)
    if event == "PLAYER_LOGIN" then
        if C_Timer then
            C_Timer.After(1, SyncProfessionRoster)
        else
            SyncProfessionRoster()
        end
    elseif event == "TRADE_SKILL_SHOW" or event == "TRADE_SKILL_UPDATE" then
        ScheduleOpenProfessionSync()
    elseif event == "NEW_RECIPE_LEARNED" or event == "LEARNED_SPELL_IN_SKILL_LINE" or event == "LEARNED_SPELL_IN_TAB" then
        local recipeID = tonumber(arg1)
        local professionKey = recipeID and GetRecipeProfession(recipeID)
        if professionKey then
            SyncProfessionRoster()
            local record = GetCharacterRecord()
            local profession = record and UpdateProfessionRecord(record, professionKey)
            if profession then profession.recipes[recipeID] = true end
        end

        ScheduleOpenProfessionSync()
    else
        SyncProfessionRoster()
    end
end)
