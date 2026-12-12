local _, TrainerSpells = ...
local DEFAULT_RECIPE_ICON = "Interface\\Icons\\INV_Scroll_03"
local MAPUTILS_CATEGORY_ID = "TrainerSpellsRecipes"
local MAX_PIN_RECIPES = 15
local MAX_UNIT_RECIPES = 8
local RMP = {
	byMap = nil,
	byNpc = nil,
	indexFaction = nil,
	indexRace = nil,
	indexClass = nil,
	owned = {},
	ownedDirty = true,
	pending = false,
	registered = false,
	shownTooltips = setmetatable({}, {__mode = "k"}),
}

function RMP.IsSecret(value)
	return issecretvalue ~= nil and issecretvalue(value) == true
end

function RMP.Plain(func, ...)
	local ok, value = pcall(func, ...)
	if not ok or RMP.IsSecret(value) then return nil end

	return value
end

function RMP.FactionMatches(faction, playerFaction)
	return not faction or faction == "Neutral" or not playerFaction or faction == playerFaction
end

function RMP.RaceMatches(race, playerRace)
	if not race or not playerRace then return true end
	if type(race) ~= "table" then return race == playerRace end
	for _, token in ipairs(race) do
		if token == playerRace then return true end
	end

	return false
end

function RMP.ClassMatches(classReq, playerClass)
	if TrainerSpells.ClassMatches then return TrainerSpells:ClassMatches(classReq, playerClass) end
	if not classReq or not playerClass then return true end
	if type(classReq) ~= "table" then return classReq == playerClass end
	for _, token in ipairs(classReq) do
		if token == playerClass then return true end
	end

	return false
end

function RMP.GetLocationKind(loc)
	if loc.questID then return "quest" end
	if loc.taught then return "taught" end
	if loc.drop then return "drop" end

	return "vendor"
end

function RMP.AddMapEntry(byMap, loc, professionKey, requiredSkill, spellID, icon, eventKey, classReq)
	if loc.drop or loc.worldDrop then return end
	local mapID = tonumber(loc.uiMapID)
	local x, y = tonumber(loc.x), tonumber(loc.y)
	if not mapID or mapID <= 0 or not x or not y or (x == 0 and y == 0) then return end
	local mapGroups = byMap[mapID]
	if mapGroups == nil then
		mapGroups = {list = {}, byKey = {}}
		byMap[mapID] = mapGroups
	end

	local npcKey = loc.npcID and ("npc:" .. tostring(loc.npcID)) or ("name:" .. tostring(loc.npcName or "") .. ":" .. tostring(math.floor(x * 10 + 0.5)) .. ":" .. tostring(math.floor(y * 10 + 0.5)))
	local group = mapGroups.byKey[npcKey]
	if group == nil then
		group = {
			id = npcKey,
			npcID = loc.npcID,
			name = loc.npcName or loc.questName or TrainerSpells:Trans("LID_RECIPE_VENDOR"),
			x = x / 100,
			y = y / 100,
			kind = RMP.GetLocationKind(loc),
			eventKey = TrainerSpells.GetLocationEventKey and TrainerSpells:GetLocationEventKey(loc) or nil,
			recipes = {},
			seenSpell = {},
		}
		mapGroups.byKey[npcKey] = group
		table.insert(mapGroups.list, group)
	end

	if not group.seenSpell[spellID] then
		group.seenSpell[spellID] = true
		table.insert(group.recipes, {
			spellID = spellID,
			profession = professionKey,
			requiredSkill = tonumber(requiredSkill) or 0,
			icon = icon,
			eventKey = eventKey,
			classReq = classReq,
		})
	end
end

function RMP.AddNpcEntry(byNpc, loc, professionKey, requiredSkill, spellID, icon, eventKey, classReq)
	if loc.worldDrop then return end
	local npcID = tonumber(loc.npcID)
	if not npcID then return end
	local bucket = byNpc[npcID]
	if bucket == nil then
		bucket = {recipes = {}, seenSpell = {}}
		byNpc[npcID] = bucket
	end

	if not bucket.seenSpell[spellID] then
		bucket.seenSpell[spellID] = true
		table.insert(bucket.recipes, {
			spellID = spellID,
			profession = professionKey,
			requiredSkill = tonumber(requiredSkill) or 0,
			icon = icon,
			eventKey = eventKey,
			classReq = classReq,
		})
	end
end

function RMP.IndexRecipe(byMap, byNpc, professionKey, requiredSkill, spellID, data, playerFaction, playerRace, playerClass)
	if type(data) ~= "table" or type(data.sourceLocations) ~= "table" then return end
	if not RMP.FactionMatches(data.faction, playerFaction) or not RMP.RaceMatches(data.race, playerRace) or not RMP.ClassMatches(data.class, playerClass) then return end
	local eventKey = TrainerSpells.GetRecipeEventKey and TrainerSpells:GetRecipeEventKey(data) or nil
	for _, loc in ipairs(data.sourceLocations) do
		if type(loc) == "table" and RMP.FactionMatches(loc.faction, playerFaction) and RMP.ClassMatches(loc.class, playerClass) then
			local classReq = loc.class or data.class
			RMP.AddMapEntry(byMap, loc, professionKey, requiredSkill, spellID, data.icon, eventKey, classReq)
			RMP.AddNpcEntry(byNpc, loc, professionKey, requiredSkill, spellID, data.icon, eventKey, classReq)
		end
	end
end

function RMP.BuildIndexes()
	local playerFaction = TrainerSpells.GetPlayerFaction and TrainerSpells:GetPlayerFaction() or nil
	local playerRace = TrainerSpells.GetPlayerRace and TrainerSpells:GetPlayerRace() or nil
	local playerClass = TrainerSpells.GetPlayerClass and TrainerSpells:GetPlayerClass() or nil
	if RMP.byMap ~= nil and RMP.byNpc ~= nil and RMP.indexFaction == playerFaction and RMP.indexRace == playerRace and RMP.indexClass == playerClass then return RMP.byMap, RMP.byNpc end
	local byMap = {}
	local byNpc = {}
	for professionKey, skillLevels in pairs(TrainerSpellsBuiltin_ProfessionRecipe or {}) do
		for requiredSkill, recipes in pairs(skillLevels) do
			for spellID, data in pairs(recipes) do
				RMP.IndexRecipe(byMap, byNpc, professionKey, requiredSkill, spellID, data, playerFaction, playerRace, playerClass)
			end
		end
	end

	RMP.byMap = byMap
	RMP.byNpc = byNpc
	RMP.indexFaction = playerFaction
	RMP.indexRace = playerRace
	RMP.indexClass = playerClass

	return byMap, byNpc
end

function RMP.RefreshOwnedProfessions()
	if not RMP.ownedDirty then return end
	RMP.ownedDirty = false
	wipe(RMP.owned)
	if GetProfessions and GetProfessionInfo then
		local indices = {GetProfessions()}
		for slot = 1, 10 do
			local index = indices[slot]
			if index then
				local name, _, skillLevel, _, _, _, skillLineID = GetProfessionInfo(index)
				local key = TrainerSpells:GetProfessionKey(name, skillLineID)
				if key then RMP.owned[key] = tonumber(skillLevel) or 0 end
			end
		end
	elseif GetNumSkillLines and GetSkillLineInfo then
		for index = 1, GetNumSkillLines() or 0 do
			local name, isHeader, _, skillRank = GetSkillLineInfo(index)
			if not isHeader and name then
				local key = TrainerSpells:GetProfessionKey(name)
				if key then RMP.owned[key] = tonumber(skillRank) or 0 end
			end
		end
	end
end

function RMP.HasAnyProfession()
	RMP.RefreshOwnedProfessions()

	return next(RMP.owned) ~= nil
end

function RMP.GetSavedProfessions()
	return TrainerSpells.GetSavedCharacterProfessions and TrainerSpells:GetSavedCharacterProfessions() or nil
end

function RMP.IsRecipeKnown(spellID, professionKey, savedProfessions)
	return TrainerSpells.IsRecipeKnown and TrainerSpells:IsRecipeKnown(spellID, professionKey, savedProfessions) or false
end

function RMP.CompareRecipes(a, b)
	if a.profession ~= b.profession then return a.profession < b.profession end
	if a.requiredSkill ~= b.requiredSkill then return a.requiredSkill < b.requiredSkill end

	return a.spellID < b.spellID
end

function RMP.IsEventHidden(eventKey)
	return eventKey ~= nil and TrainerSpells.IsRecipeEventHidden ~= nil and TrainerSpells:IsRecipeEventHidden(eventKey)
end

function RMP.IsLocationAbsent(eventKey)
	return eventKey ~= nil and TrainerSpells.IsRecipeEventActive ~= nil and not TrainerSpells:IsRecipeEventActive(eventKey)
end

function RMP.CollectMissing(recipes, savedProfessions)
	local missing = {}
	for _, recipe in ipairs(recipes) do
		local skill = RMP.owned[recipe.profession]
		if skill ~= nil and skill >= (recipe.requiredSkill or 0) and not RMP.IsEventHidden(recipe.eventKey) and not RMP.IsRecipeKnown(recipe.spellID, recipe.profession, savedProfessions) then table.insert(missing, recipe) end
	end

	if #missing > 1 then table.sort(missing, RMP.CompareRecipes) end

	return missing
end

function RMP.ResolveRecipeDisplay(recipe)
	local name, icon
	if TrainerSpells.GetSpellInfo and recipe.spellID then
		local spellName, _, spellIcon = TrainerSpells:GetSpellInfo(recipe.spellID)
		name = spellName
		icon = spellIcon
	end

	icon = recipe.icon or icon or DEFAULT_RECIPE_ICON
	name = name or ("#" .. tostring(recipe.spellID))

	return name, icon
end

function RMP.FormatRecipeLine(recipe)
	local name, icon = RMP.ResolveRecipeDisplay(recipe)
	local nameColor = TrainerSpells.GetRecipeQualityColor and TrainerSpells:GetRecipeQualityColor(recipe.spellID)
	if nameColor then name = nameColor .. name .. "|r" end
	local profName = TrainerSpells.GetProfessionName and TrainerSpells:GetProfessionName(recipe.profession) or recipe.profession
	local reqSkill = recipe.requiredSkill or 0
	local skill = RMP.owned[recipe.profession] or 0
	local color = skill >= reqSkill and "|cff40ff40" or "|cffffd100"
	local suffix = reqSkill > 0 and string.format("%s(%s %d)|r", color, profName, reqSkill) or string.format("%s(%s)|r", color, profName)

	return string.format("|T%s:14:14:0:0:64:64:4:60:4:60|t %s %s", tostring(icon), name, suffix)
end

function RMP.GetSubtitle(kind)
	if kind == "taught" then return TrainerSpells:Trans("LID_RECIPE_TEACHER") end
	if kind == "quest" then return TrainerSpells:Trans("LID_RECIPE_QUEST") end

	return TrainerSpells:Trans("LID_RECIPE_VENDOR")
end

function RMP.GetMapPins(mapID)
	RMP.RefreshOwnedProfessions()
	if next(RMP.owned) == nil then return nil end
	local byMap = RMP.BuildIndexes()
	local mapGroups = byMap[mapID]
	if mapGroups == nil then return nil end
	local savedProfessions = RMP.GetSavedProfessions()
	local pins = {}
	for _, group in ipairs(mapGroups.list) do
		local missing = RMP.IsLocationAbsent(group.eventKey) and {} or RMP.CollectMissing(group.recipes, savedProfessions)
		if #missing > 0 then
			local icon = DEFAULT_RECIPE_ICON
			if #missing == 1 then
				local _, singleIcon = RMP.ResolveRecipeDisplay(missing[1])
				icon = singleIcon
			end

			table.insert(pins, {
				id = group.id,
				x = group.x,
				y = group.y,
				name = group.name,
				icon = icon,
				data = {
					kind = group.kind,
					eventKey = group.eventKey,
					missing = missing,
				},
			})
		end
	end

	if #pins == 0 then return nil end

	return pins
end

function RMP.PopulatePinTooltip(tooltip, entry)
	tooltip:AddLine(entry.name or TrainerSpells:Trans("LID_RECIPE_VENDOR"), 1, 1, 1)
	local data = entry.data
	if type(data) ~= "table" or type(data.missing) ~= "table" then return end
	tooltip:AddLine(RMP.GetSubtitle(data.kind), 0.6, 0.6, 0.6)
	local eventHint = data.eventKey and TrainerSpells.GetRecipeEventHint and TrainerSpells:GetRecipeEventHint(data.eventKey)
	if eventHint then tooltip:AddLine(eventHint, 1, 1, 1, true) end
	local total = #data.missing
	local shown = math.min(total, MAX_PIN_RECIPES)
	for index = 1, shown do
		local recipe = data.missing[index]
		tooltip:AddLine(RMP.FormatRecipeLine(recipe), 1, 1, 1)
		local classHint = recipe.classReq and TrainerSpells.GetRecipeClassHint and TrainerSpells:GetRecipeClassHint(recipe.classReq)
		if classHint then tooltip:AddLine("   " .. classHint, 1, 1, 1, true) end
	end

	if total > shown then tooltip:AddLine(string.format(TrainerSpells:Trans("LID_RECIPE_MORE"), total - shown), 0.7, 0.7, 0.7) end
end

function RMP.RegisterWithMapUtils()
	local api = _G["MapUtilsAPI"]
	if type(api) ~= "table" or type(api.RegisterPinCategory) ~= "function" then return false end
	local ok = api.RegisterPinCategory(MAPUTILS_CATEGORY_ID, {
		label = TrainerSpells:Trans("LID_RECIPE_MAP_PINS"),
		icon = DEFAULT_RECIPE_ICON,
		defaultZone = true,
		defaultWorld = true,
		minimap = true,
		defaultMinimap = true,
		available = RMP.HasAnyProfession,
		getPins = RMP.GetMapPins,
		onTooltip = RMP.PopulatePinTooltip,
	})
	RMP.registered = ok == true

	return RMP.registered
end

function RMP.RefreshNow()
	RMP.pending = false
	local api = _G["MapUtilsAPI"]
	if type(api) ~= "table" then return end
	if not RMP.registered then
		RMP.RegisterWithMapUtils()
	elseif type(api.RefreshPinCategory) == "function" then
		api.RefreshPinCategory(MAPUTILS_CATEGORY_ID)
	end
end

function RMP.ScheduleRefresh()
	if RMP.pending then return end
	if C_Timer and C_Timer.After then
		RMP.pending = true
		C_Timer.After(0.2, RMP.RefreshNow)
	else
		RMP.RefreshNow()
	end
end

function TrainerSpells:RefreshRecipeMapPins()
	RMP.ownedDirty = true
	RMP.ScheduleRefresh()
end

function TrainerSpells:UpdateRecipeMapPinsLanguage()
	if RMP.registered then RMP.RegisterWithMapUtils() end
end

function RMP.IsUnitTooltipEnabled()
	return TrainerSpells_Character == nil or TrainerSpells_Character.recipeTooltips ~= false
end

function RMP.GetNpcID(unit)
	if unit == nil or RMP.IsSecret(unit) or type(unit) ~= "string" then return nil end
	if RMP.Plain(UnitIsPlayer, unit) ~= false then return nil end
	local guid = RMP.Plain(UnitGUID, unit)
	if type(guid) ~= "string" then return nil end
	local unitType, _, _, _, _, npcID = strsplit("-", guid)
	if unitType ~= "Creature" and unitType ~= "Vehicle" then return nil end

	return tonumber(npcID)
end

function RMP.AddUnitTooltip(tooltip)
	if tooltip ~= GameTooltip or RMP.shownTooltips[tooltip] or not RMP.IsUnitTooltipEnabled() then return end
	if not tooltip.GetUnit then return end
	local ok, _, unit = pcall(tooltip.GetUnit, tooltip)
	if not ok then return end
	local npcID = RMP.GetNpcID(unit)
	if not npcID then return end
	RMP.RefreshOwnedProfessions()
	if next(RMP.owned) == nil then return end
	local _, byNpc = RMP.BuildIndexes()
	local bucket = byNpc[npcID]
	if bucket == nil then return end
	local missing = RMP.CollectMissing(bucket.recipes, RMP.GetSavedProfessions())
	if #missing == 0 then return end
	RMP.shownTooltips[tooltip] = true
	tooltip:AddLine(" ")
	tooltip:AddLine(TrainerSpells:Trans("LID_UNLEARNED_RECIPES"), 1, 0.82, 0)
	local total = #missing
	local shown = math.min(total, MAX_UNIT_RECIPES)
	for index = 1, shown do
		local recipe = missing[index]
		tooltip:AddLine(RMP.FormatRecipeLine(recipe), 1, 1, 1)
		local classHint = recipe.classReq and TrainerSpells.GetRecipeClassHint and TrainerSpells:GetRecipeClassHint(recipe.classReq)
		if classHint then tooltip:AddLine("   " .. classHint, 1, 1, 1, true) end
	end

	if total > shown then tooltip:AddLine(string.format(TrainerSpells:Trans("LID_RECIPE_MORE"), total - shown), 0.7, 0.7, 0.7) end
	tooltip:Show()
end

if GameTooltip then
	GameTooltip:HookScript("OnTooltipCleared", function(tooltip) RMP.shownTooltips[tooltip] = nil end)
	if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Unit then
		TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, RMP.AddUnitTooltip)
	end

	if GameTooltip:HasScript("OnTooltipSetUnit") then GameTooltip:HookScript("OnTooltipSetUnit", RMP.AddUnitTooltip) end
end

RMP.RegisterWithMapUtils()

local frame = CreateFrame("Frame")
for _, event in ipairs({"ADDON_LOADED", "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "SKILL_LINES_CHANGED", "LEARNED_SPELL_IN_SKILL_LINE", "LEARNED_SPELL_IN_TAB", "NEW_RECIPE_LEARNED", "TRADE_SKILL_SHOW", "TRADE_SKILL_UPDATE", "SPELLS_CHANGED"}) do
	pcall(frame.RegisterEvent, frame, event)
end

frame:SetScript("OnEvent", function(_, event, arg1)
	if event == "ADDON_LOADED" then
		if arg1 == "MapUtils" then RMP.RegisterWithMapUtils() end
	elseif event == "PLAYER_LOGIN" then
		RMP.RegisterWithMapUtils()
		TrainerSpells:RefreshRecipeMapPins()
	else
		TrainerSpells:RefreshRecipeMapPins()
	end
end)
