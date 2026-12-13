local _, TrainerSpells = ...

local _, _, _, tocVersion = GetBuildInfo()
local interfaceVersion = tonumber(tocVersion) or 0
local isForever = TrainerSpells.Pricing and TrainerSpells.Pricing.IsForever and TrainerSpells.Pricing.IsForever() or false
local isTBC = not isForever and interfaceVersion >= 20000
local isWrath = not isForever and interfaceVersion >= 30000
local isCata = not isForever and interfaceVersion >= 40000
local isMists = not isForever and interfaceVersion >= 50000

local function AppendNodes(target, entries)
    for _, entry in ipairs(entries) do
        table.insert(target, entry)
    end
end

local herbalism = {
    {itemID = 2447, name = "Peacebloom", skill = 1},
    {itemID = 765, name = "Silverleaf", skill = 1},
    {itemID = 2449, name = "Earthroot", skill = 15},
    {itemID = 785, name = "Mageroyal", skill = 50},
    {itemID = 2452, name = "Swiftthistle", skill = 50, bonus = true, from = {785, 2450}},
    {itemID = 2450, name = "Briarthorn", skill = 70},
    {itemID = 3820, name = "Stranglekelp", skill = 85},
    {itemID = 2453, name = "Bruiseweed", skill = 100},
    {itemID = 3355, name = "Wild Steelbloom", skill = 115},
    {itemID = 3369, name = "Grave Moss", skill = 120},
    {itemID = 3356, name = "Kingsblood", skill = 125},
    {itemID = 3357, name = "Liferoot", skill = 150},
    {itemID = 3818, name = "Fadeleaf", skill = 160},
    {itemID = 3821, name = "Goldthorn", skill = 170},
    {itemID = 3358, name = "Khadgar's Whisker", skill = 185},
    {itemID = 3819, name = "Wintersbite", skill = 195},
    {itemID = 4625, name = "Firebloom", skill = 205},
    {itemID = 8831, name = "Purple Lotus", skill = 210},
    {itemID = 8153, name = "Wildvine", skill = 210, bonus = true, from = {8831}},
    {itemID = 8836, name = "Arthas' Tears", skill = 220},
    {itemID = 8838, name = "Sungrass", skill = 230},
    {itemID = 8839, name = "Blindweed", skill = 235},
    {itemID = 8845, name = "Ghost Mushroom", skill = 245},
    {itemID = 8846, name = "Gromsblood", skill = 250},
    {itemID = 13464, name = "Golden Sansam", skill = 260},
    {itemID = 13463, name = "Dreamfoil", skill = 270},
    {itemID = 13465, name = "Mountain Silversage", skill = 280},
    {itemID = 13466, name = "Plaguebloom", skill = 285},
    {itemID = 13467, name = "Icecap", skill = 290},
    {itemID = 13468, name = "Black Lotus", skill = 300},
}

if isForever then
    AppendNodes(herbalism, {
        {itemID = 248823, name = "Marefoil", skill = 300},
        {itemID = 248821, name = "Demonsage", skill = 300},
        {itemID = 248822, name = "Death Lotus", skill = 300, bonus = true, from = {248823, 248821}},
    })
end

if isTBC then
    AppendNodes(herbalism, {
        {itemID = 22710, name = "Bloodthistle", skill = 1},
        {itemID = 22785, name = "Felweed", skill = 300},
        {itemID = 22794, name = "Fel Lotus", skill = 300, bonus = true, grey = 475, fromKey = "LID_GATHER_OUTLAND_HERBS"},
        {itemID = 22786, name = "Dreaming Glory", skill = 315},
        {itemID = 22787, name = "Ragveil", skill = 325},
        {itemID = 22789, name = "Terocone", skill = 325},
        {itemID = 22788, name = "Flame Cap", skill = 335},
        {itemID = 22790, name = "Ancient Lichen", skill = 340},
        {itemID = 22791, name = "Netherbloom", skill = 350},
        {itemID = 22792, name = "Nightmare Vine", skill = 365},
        {itemID = 22793, name = "Mana Thistle", skill = 375},
    })
end

if isWrath then
    AppendNodes(herbalism, {
        {itemID = 36901, name = "Goldclover", skill = 350},
        {itemID = 37921, name = "Deadnettle", skill = 350, bonus = true, from = {36901, 36904, 36907}},
        {itemID = 36904, name = "Tiger Lily", skill = 375},
        {itemID = 36907, name = "Talandra's Rose", skill = 385},
        {itemID = 39970, name = "Fire Leaf", skill = 390},
        {itemID = 36903, name = "Adder's Tongue", skill = 400},
        {itemID = 36905, name = "Lichbloom", skill = 425},
        {itemID = 36906, name = "Icethorn", skill = 435},
        {itemID = 36908, name = "Frost Lotus", skill = 450, bonus = true, grey = 550, fromKey = "LID_GATHER_NORTHREND_HERBS"},
    })
end

if isCata then
    AppendNodes(herbalism, {
        {itemID = 52983, name = "Cinderbloom", skill = 425},
        {itemID = 52984, name = "Stormvine", skill = 425},
        {itemID = 52985, name = "Azshara's Veil", skill = 425},
        {itemID = 52986, name = "Heartblossom", skill = 475},
        {itemID = 52988, name = "Whiptail", skill = 500},
        {itemID = 52987, name = "Twilight Jasmine", skill = 525},
    })
end

if isMists then
    AppendNodes(herbalism, {
        {itemID = 72234, name = "Green Tea Leaf", skill = 500},
        {itemID = 72237, name = "Rain Poppy", skill = 525},
        {itemID = 72235, name = "Silkweed", skill = 545},
        {itemID = 72238, name = "Golden Lotus", skill = 550, bonus = true, grey = 700, fromKey = "LID_GATHER_PANDARIA_HERBS"},
        {itemID = 79010, name = "Snow Lily", skill = 575},
        {itemID = 79011, name = "Fool's Cap", skill = 600},
    })
end

local mining = {
    {itemID = 2770, name = "Copper Ore", skill = 1},
    {itemID = 2771, name = "Tin Ore", skill = isCata and 50 or 65},
    {itemID = 3340, name = "Incendicite Ore", skill = 65},
    {itemID = 2775, name = "Silver Ore", skill = 75},
    {itemID = 2772, name = "Iron Ore", skill = 125},
    {itemID = 5833, name = "Indurium Ore", skill = 150},
    {itemID = 2776, name = "Gold Ore", skill = 155},
    {itemID = 4278, name = "Lesser Bloodstone Ore", skill = 155},
    {itemID = 3858, name = "Mithril Ore", skill = 175},
    {itemID = 7911, name = "Truesilver Ore", skill = 230},
    {itemID = 11370, name = "Dark Iron Ore", skill = 230},
    {itemID = 10620, name = "Thorium Ore", variantKey = "LID_GATHER_SMALL", skill = isCata and 230 or 245},
    {itemID = 10620, name = "Thorium Ore", variantKey = "LID_GATHER_RICH", skill = isCata and 255 or 275},
}

if isForever then
    AppendNodes(mining, {
        {itemID = 248815, name = "Heavy Thorium Ore", skill = 300},
    })
end

if isTBC then
    AppendNodes(mining, {
        {itemID = 23424, name = "Fel Iron Ore", skill = 300},
        {itemID = 23425, name = "Adamantite Ore", skill = 325},
        {itemID = 23427, name = "Eternium Ore", skill = 325, bonus = true, from = {23424, 23425, 23426}},
        {itemID = 23425, name = "Adamantite Ore", variantKey = "LID_GATHER_RICH", skill = 350},
        {itemID = 23426, name = "Khorium Ore", skill = 375},
    })
end

if isWrath then
    AppendNodes(mining, {
        {itemID = 36909, name = "Cobalt Ore", skill = 350},
        {itemID = 36909, name = "Cobalt Ore", variantKey = "LID_GATHER_RICH", skill = 375},
        {itemID = 36912, name = "Saronite Ore", skill = 400},
        {itemID = 36912, name = "Saronite Ore", variantKey = "LID_GATHER_RICH", skill = 425},
        {itemID = 36910, name = "Titanium Ore", skill = 450},
    })
end

if isCata then
    AppendNodes(mining, {
        {itemID = 53038, name = "Obsidium Ore", skill = 425},
        {itemID = 53038, name = "Obsidium Ore", variantKey = "LID_GATHER_RICH", skill = 450},
        {itemID = 52185, name = "Elementium Ore", skill = 475},
        {itemID = 52185, name = "Elementium Ore", variantKey = "LID_GATHER_RICH", skill = 500},
        {itemID = 52183, name = "Pyrite Ore", skill = 525},
    })
end

if isMists then
    AppendNodes(mining, {
        {itemID = 72092, name = "Ghost Iron Ore", skill = 500},
        {itemID = 72092, name = "Ghost Iron Ore", variantKey = "LID_GATHER_RICH", skill = 550},
        {itemID = 72093, name = "Kyparite", skill = 550},
        {itemID = 72094, name = "Black Trillium Ore", skill = 600},
        {itemID = 72103, name = "White Trillium Ore", skill = 600},
    })
end

local skinning = {
    {itemID = 2934, name = "Ruined Leather Scraps", skill = 1, mobMin = 1, mobMax = 10, noSkillColors = true},
    {itemID = 2318, name = "Light Leather", skill = 1, mobMin = 1, mobMax = 20, noSkillColors = true},
    {itemID = 2319, name = "Medium Leather", skill = 100, mobMin = 20, mobMax = 30, noSkillColors = true},
    {itemID = 4234, name = "Heavy Leather", skill = 150, mobMin = 30, mobMax = 40, noSkillColors = true},
    {itemID = 4304, name = "Thick Leather", skill = 200, mobMin = 40, mobMax = 50, noSkillColors = true},
    {itemID = 8170, name = "Rugged Leather", skill = 250, mobMin = 50, mobMax = 60, noSkillColors = true},
    {itemID = 15417, name = "Devilsaur Leather", skill = 270, mobMin = 54, mobMax = 56, noSkillColors = true},
    {itemID = 17012, name = "Core Leather", skill = 310, mobMin = 62, mobMax = 63, noSkillColors = true},
}

if isTBC then
    AppendNodes(skinning, {
        {itemID = 21887, name = "Knothide Leather", skill = 300, mobMin = 60, mobMax = 70, noSkillColors = true},
    })
end

if isWrath then
    AppendNodes(skinning, {
        {itemID = 33568, name = "Borean Leather", skill = 350, mobMin = 70, mobMax = 80, noSkillColors = true},
    })
end

if isCata then
    AppendNodes(skinning, {
        {itemID = 52976, name = "Savage Leather", skill = 425, mobMin = 80, mobMax = 85, noSkillColors = true},
    })
end

if isMists then
    AppendNodes(skinning, {
        {itemID = 72120, name = "Exotic Leather", skill = 500, mobMin = 85, mobMax = 90, noSkillColors = true},
    })
end

TrainerSpells.GatheringData = {
    Herbalism = herbalism,
    Mining = mining,
    Skinning = skinning,
}
