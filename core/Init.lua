local _, TrainerSpells = ...
TrainerSpells.DebugTrainerEnabled = false
function TrainerSpells:DebugTrainer(fmt, ...)
    if not TrainerSpells.DebugTrainerEnabled then return end
    TrainerSpells:MSG(("|cff3399ffTrainerSpells Debug:|r " .. fmt):format(...))
end

local _, _, _, tocVersion = GetBuildInfo()
local INTERFACE_VERSION = tonumber(tocVersion) or 0
local FIRST_VERSION_WITHOUT_CLASS_TRAINERS = 50000
function TrainerSpells:HasClassTrainers()
    return INTERFACE_VERSION < FIRST_VERSION_WITHOUT_CLASS_TRAINERS
end

function TrainerSpells.IsGamepadUIEnabled()
    return InputUtil ~= nil and InputUtil.IsGamepadUIEnabled ~= nil and InputUtil.IsGamepadUIEnabled() == true
end

TrainerSpells_Data = TrainerSpells_Data or {}
TrainerSpells_Ignored = TrainerSpells_Ignored or {}
TrainerSpells_IgnoredNames = TrainerSpells_IgnoredNames or {}
TrainerSpells_IgnoredProfessions = TrainerSpells_IgnoredProfessions or {}
TrainerSpells_Character = TrainerSpells_Character or {}
TrainerSpells_Character.collapsedGroups = TrainerSpells_Character.collapsedGroups or {}
TrainerSpells_Character.learnedSpellsPet = TrainerSpells_Character.learnedSpellsPet or {}
if TrainerSpells_Character.showIgnoredInTrainer == nil then TrainerSpells_Character.showIgnoredInTrainer = false end
TrainerSpells_Character.rowHeight = TrainerSpells_Character.rowHeight or 32
TrainerSpells_Character.weaponGrouping = TrainerSpells_Character.weaponGrouping or "weapon"
TrainerSpells_Character.recipeGrouping = TrainerSpells_Character.recipeGrouping or "skill"
if TrainerSpells_Character.hideLearnedRecipes == nil then TrainerSpells_Character.hideLearnedRecipes = true end
if TrainerSpells_Character.hideInactiveEventRecipes == nil then TrainerSpells_Character.hideInactiveEventRecipes = true end
if TrainerSpells_Character.hideLowerProfessionTrainers == nil then TrainerSpells_Character.hideLowerProfessionTrainers = true end
if TrainerSpells_Character.hideLearnedWeaponSkills == nil then TrainerSpells_Character.hideLearnedWeaponSkills = true end
if TrainerSpells_Character.hideLearnedMounts == nil then TrainerSpells_Character.hideLearnedMounts = true end
if TrainerSpells_Character.mountsOwnRaceOnly == nil then TrainerSpells_Character.mountsOwnRaceOnly = true end
if TrainerSpells_Character.beastHideLearned == nil then TrainerSpells_Character.beastHideLearned = true end
if TrainerSpells_Character.hideStarterClassTrainers == nil then TrainerSpells_Character.hideStarterClassTrainers = false end
TrainerSpells_PetData = TrainerSpells_PetData or {}
TrainerSpells_PetTrainerData = TrainerSpells_PetTrainerData or {}
TrainerSpells_ProfessionData = TrainerSpells_ProfessionData or {}
TrainerSpells_RecipeData = TrainerSpells_RecipeData or {}
TrainerSpells:SetAddonOutput()
local BEAST_TRAINING_SPELL_ID = 5149
local PET_TRAINER_SKILL_LINE = ""
local trainingSpellInfo = C_Spell.GetSpellInfo(BEAST_TRAINING_SPELL_ID)
if trainingSpellInfo and trainingSpellInfo.name then PET_TRAINER_SKILL_LINE = trainingSpellInfo.name end
local PROFESSION_SKILL_LINES = {}
local PROFESSION_NAME_TO_KEY = {}
local PROFESSION_KEY_TO_NAME = {}
local PROFESSION_SPELLS = {
    ["Alchemy"] = 3101,
    ["Archaeology"] = 78670,
    ["Blacksmithing"] = 9785,
    ["Cooking"] = 18260,
    ["Enchanting"] = 7413,
    ["Engineering"] = 4036,
    ["First Aid"] = 7924,
    ["Fishing"] = 7620,
    ["Herbalism"] = 13614,
    ["Inscription"] = 45357,
    ["Leatherworking"] = 10662,
    ["Mining"] = 2575,
    ["Skinning"] = 10768,
    ["Tailoring"] = 3910,
    ["Jewelcrafting"] = 28897,
}

local RIDING_SPELL_IDS = {
    [824] = true,
    [825] = true,
    [826] = true,
    [828] = true,
    [10861] = true,
    [10906] = true,
    [10907] = true,
    [18995] = true,
    [33388] = true,
    [33391] = true,
    [34090] = true,
    [34091] = true,
    [54197] = true,
    [90265] = true,
    [90266] = true,
    [90267] = true,
    [115913] = true,
}

local WEAPON_SKILL_SPELL_IDS = {
    [196] = true,
    [197] = true,
    [198] = true,
    [199] = true,
    [200] = true,
    [201] = true,
    [202] = true,
    [227] = true,
    [264] = true,
    [266] = true,
    [1180] = true,
    [2567] = true,
    [5011] = true,
    [15590] = true,
}

local SUPERSEDED_BY_SPELLS = {
    [5487] = {9634},
    [33943] = {40120},
}

local function IsDirectPlayerSpellKnown(spellID)
    if type(spellID) ~= "number" or not IsPlayerSpell then return false end
    local ok, known = pcall(IsPlayerSpell, spellID)
    return ok and known and true or false
end

function TrainerSpells:IsSpellSuperseded(spellID, bookRanks)
    local replacements = SUPERSEDED_BY_SPELLS[spellID]
    if not replacements then return false end
    for _, replacementID in ipairs(replacements) do
        if IsDirectPlayerSpellKnown(replacementID) then return true end
        if bookRanks then
            local name = self:GetSpellInfo(replacementID)
            if name and bookRanks[name] then return true end
        end
    end
    return false
end

function TrainerSpells:IsPlayerSpellKnown(spellID, bookRanks)
    if IsDirectPlayerSpellKnown(spellID) then return true end
    return self:IsSpellSuperseded(spellID, bookRanks)
end

for key, spellID in pairs(PROFESSION_SPELLS) do
    local spellInfo = C_Spell.GetSpellInfo(spellID)
    if spellInfo and spellInfo.name then
        PROFESSION_SKILL_LINES[spellInfo.name] = true
        PROFESSION_NAME_TO_KEY[spellInfo.name] = key
        PROFESSION_KEY_TO_NAME[key] = spellInfo.name
    end
end

function TrainerSpells:GetProfessionName(key)
    return PROFESSION_KEY_TO_NAME[key]
end

local PROFESSION_KEY_BY_SKILL_LINE = {
    [129] = "First Aid",
    [164] = "Blacksmithing",
    [165] = "Leatherworking",
    [171] = "Alchemy",
    [182] = "Herbalism",
    [184] = "Cooking",
    [186] = "Mining",
    [197] = "Tailoring",
    [202] = "Engineering",
    [333] = "Enchanting",
    [356] = "Fishing",
    [393] = "Skinning",
    [755] = "Jewelcrafting",
    [773] = "Inscription",
    [794] = "Archaeology",
}

function TrainerSpells:GetProfessionKey(name, skillLineID)
    return PROFESSION_KEY_BY_SKILL_LINE[skillLineID] or PROFESSION_NAME_TO_KEY[name]
end

local PROFESSION_ICON_SPELLS = {
    ["Herbalism"] = 2368,
}

function TrainerSpells:GetProfessionIcon(key)
    local spellID = PROFESSION_ICON_SPELLS[key] or PROFESSION_SPELLS[key]
    local spellInfo = spellID and C_Spell.GetSpellInfo(spellID)
    return spellInfo and spellInfo.iconID
end

function TrainerSpells:DetectTrainerProfession()
    if not GetNumTrainerServices or not GetTrainerServiceSkillLine then return nil end
    for i = 1, GetNumTrainerServices() do
        local skillLine = GetTrainerServiceSkillLine(i)
        if skillLine and PROFESSION_SKILL_LINES[skillLine] then return PROFESSION_NAME_TO_KEY[skillLine] or skillLine, skillLine end
    end
    return nil
end

function TrainerSpells:IsPetTrainerSkillLine(skillLine)
    return skillLine == PET_TRAINER_SKILL_LINE
end

function TrainerSpells:IsRidingSpell(spellID)
    return RIDING_SPELL_IDS[spellID] == true
end

function TrainerSpells:IsWeaponSkillSpell(spellID)
    return WEAPON_SKILL_SPELL_IDS[spellID] == true
end

local function RemoveNonClassSpells(spells)
    if type(spells) ~= "table" then return end
    for spellID in pairs(spells) do
        if TrainerSpells:IsRidingSpell(spellID) or TrainerSpells:IsWeaponSkillSpell(spellID) then spells[spellID] = nil end
    end
end

function TrainerSpells:RemoveNonClassSpellsFromClassData()
    for _, levels in pairs(TrainerSpells_Data) do
        if type(levels) == "table" then
            for _, spells in pairs(levels) do RemoveNonClassSpells(spells) end
        end
    end
end

TrainerSpells.ScanTooltip = CreateFrame("GameTooltip", "TrainerSpellsScanTooltip", nil, "GameTooltipTemplate")
TrainerSpells.ScanTooltip:SetOwner(WorldFrame, "ANCHOR_NONE")
function TrainerSpells:IsSaneSpellID(spellID)
    return type(spellID) == "number" and spellID > 0 and spellID < 2000000
end

TrainerSpells.SpellInfoCache = {}
function TrainerSpells:GetSpellInfo(spell)
    if spell == nil then return nil end
    if not C_Spell or not C_Spell.GetSpellInfo then
        if GetSpellInfo then return GetSpellInfo(spell) end

        return nil
    end
    if type(spell) == "number" then
        local cached = self.SpellInfoCache[spell]
        if cached then return cached[1], cached[2], cached[3], cached[4], cached[5], cached[6], cached[7] end
    end

    local info = C_Spell.GetSpellInfo(spell)
    if not info then return nil end
    if type(spell) == "number" and info.name and info.name ~= "" then
        self.SpellInfoCache[spell] = {info.name, nil, info.iconID, info.castTime, info.minRange, info.maxRange, info.spellID}
    end
    return info.name, nil, info.iconID, info.castTime, info.minRange, info.maxRange, info.spellID
end

function TrainerSpells:GetTooltipSpellID(tooltip)
    if tooltip.GetSpell then
        local _, spellID = tooltip:GetSpell()
        return spellID
    end

    if TooltipUtil and TooltipUtil.GetDisplayedSpell then
        local _, spellID = TooltipUtil.GetDisplayedSpell(tooltip)
        return spellID
    end
end

local SERVICE_TYPES = {
    available = true,
    unavailable = true,
    used = true
}

function TrainerSpells:GetTrainerServiceInfo(i)
    local name, second, third, fourth, fifth, category = GetTrainerServiceInfo(i)
    if SERVICE_TYPES[second] then
        local levelReq = fourth or 0
        if levelReq == 0 and GetTrainerServiceLevelReq then levelReq = GetTrainerServiceLevelReq(i) or 0 end
        return name, fifth, second, levelReq, third, category
    end

    local levelReq = GetTrainerServiceLevelReq and GetTrainerServiceLevelReq(i) or 0
    local icon = GetTrainerServiceIcon and GetTrainerServiceIcon(i)
    return name, second, third, levelReq, icon, nil
end

function TrainerSpells:GetSpellIDForService(i, requireExactMatch)
    local scanTooltip = TrainerSpells.ScanTooltip
    local spellID
    if scanTooltip.GetSpell then
        scanTooltip:ClearLines()
        scanTooltip:SetTrainerService(i)
        spellID = TrainerSpells:GetTooltipSpellID(scanTooltip)
    elseif C_TooltipInfo and C_TooltipInfo.GetTrainerService then
        local tooltipData = C_TooltipInfo.GetTrainerService(i)
        if tooltipData and tooltipData.type == Enum.TooltipDataType.Spell then spellID = tooltipData.id end
    end

    if not spellID and not requireExactMatch then
        local name = GetTrainerServiceInfo(i)
        if name then
            local _, _, _, _, _, _, foundSpellID = TrainerSpells:GetSpellInfo(name)
            if type(foundSpellID) == "number" and foundSpellID > 0 then spellID = foundSpellID end
        end
    end
    return spellID
end

function TrainerSpells:GetSpellLevelLearned(spellID)
    if not spellID then return nil end
    if C_Spell and C_Spell.GetSpellLevelLearned then
        local level = C_Spell.GetSpellLevelLearned(spellID)
        if level and level > 0 then return level end
    end

    if GetSpellLevelLearned then
        local level = GetSpellLevelLearned(spellID)
        if level and level > 0 then return level end
    end
end

function TrainerSpells:GetSkillReqForService(i)
    if not GetTrainerServiceSkillReq then return 0 end
    local _, skillReq = GetTrainerServiceSkillReq(i)
    return skillReq or 0
end

function TrainerSpells:ExpandAllTrainerHeaders()
    if not GetNumTrainerServices or not GetTrainerServiceInfo or not ExpandTrainerSkillLine then return end
    local i = 1
    while i <= GetNumTrainerServices() do
        local _, _, category, expanded = GetTrainerServiceInfo(i)
        if category == "header" and not expanded then ExpandTrainerSkillLine(i) end
        i = i + 1
    end
end

function TrainerSpells:EnsurePath(class, level)
    TrainerSpells_Data[class] = TrainerSpells_Data[class] or {}
    TrainerSpells_Data[class][level] = TrainerSpells_Data[class][level] or {}
    return TrainerSpells_Data[class][level]
end

function TrainerSpells:EnsurePetTrainerPath(class, level)
    TrainerSpells_PetTrainerData[class] = TrainerSpells_PetTrainerData[class] or {}
    TrainerSpells_PetTrainerData[class][level] = TrainerSpells_PetTrainerData[class][level] or {}
    return TrainerSpells_PetTrainerData[class][level]
end

function TrainerSpells:EnsureProfessionPath(profession, skillReq)
    TrainerSpells_ProfessionData[profession] = TrainerSpells_ProfessionData[profession] or {}
    TrainerSpells_ProfessionData[profession][skillReq] = TrainerSpells_ProfessionData[profession][skillReq] or {}
    return TrainerSpells_ProfessionData[profession][skillReq]
end

function TrainerSpells:EnsureRecipePath(profession, skillReq)
    TrainerSpells_RecipeData[profession] = TrainerSpells_RecipeData[profession] or {}
    TrainerSpells_RecipeData[profession][skillReq] = TrainerSpells_RecipeData[profession][skillReq] or {}
    return TrainerSpells_RecipeData[profession][skillReq]
end

function TrainerSpells:EnsurePetPath(pet, level)
    TrainerSpells_PetData[pet] = TrainerSpells_PetData[pet] or {}
    TrainerSpells_PetData[pet][level] = TrainerSpells_PetData[pet][level] or {}
    return TrainerSpells_PetData[pet][level]
end

function TrainerSpells:ApplyPageTexture(tex)
    local info = C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo("spellbook-Page-Right-C60")
    if not info then return false end
    local l, r, t, b = info.leftTexCoord, info.rightTexCoord, info.topTexCoord, info.bottomTexCoord
    local w, h = r - l, b - t
    tex:SetTexture(info.file or info.filename)
    tex:SetTexCoord(l + w * 0.2, r - w * 0.2, t + h * 0.2, b - h * 0.2)
    tex:SetVertexColor(1, 1, 1, 1)
    return true
end

function TrainerSpells:AddScrollBackground(scrollBox)
    if scrollBox.tsBackground then return end
    local bg = scrollBox:CreateTexture(nil, "BACKGROUND", nil, -8)
    if not self:ApplyPageTexture(bg) then bg:Hide(); return end
    bg:SetAllPoints(scrollBox)
    scrollBox.tsBackground = bg
end

function TrainerSpells:GetPlayerClass()
    if not UnitClass then return nil end
    local _, classToken = UnitClass("player")
    return classToken
end

function TrainerSpells:ClassMatches(classReq, playerClass)
    if not classReq or not playerClass then return true end
    if type(classReq) ~= "table" then return classReq == playerClass end
    for _, token in ipairs(classReq) do
        if token == playerClass then return true end
    end

    return false
end

function TrainerSpells:GetLocalizedClassName(classReq)
    if not classReq then return nil end
    local names = _G.LOCALIZED_CLASS_NAMES_MALE or _G.LOCALIZED_CLASS_NAMES_FEMALE
    if type(classReq) ~= "table" then return (names and names[classReq]) or classReq end
    local list = {}
    for _, token in ipairs(classReq) do
        table.insert(list, (names and names[token]) or token)
    end

    return #list > 0 and table.concat(list, ", ") or nil
end

function TrainerSpells:GetRecipeClassHint(classReq)
    local name = self:GetLocalizedClassName(classReq)
    if not name or name == "" then return nil end
    local text = string.format(self:Trans("LID_RECIPE_VENDOR_CLASS_ONLY"), name)
    if self:ClassMatches(classReq, self:GetPlayerClass()) then return "|cffffd100" .. text .. "|r" end

    return "|cffff4040" .. text .. "|r"
end
