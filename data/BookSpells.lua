local _, TrainerSpells = ...
local _, _, _, tocVersion = GetBuildInfo()
local interfaceVersion = tonumber(tocVersion) or 0
local isForever = TrainerSpells.Pricing and TrainerSpells.Pricing.IsForever and TrainerSpells.Pricing.IsForever() or (interfaceVersion >= 16000 and interfaceVersion < 20000)

TrainerSpells.BookSpells = {
    DRUID = {
        [21849] = {level = 50, rank = 1, itemID = 17682, itemName = "Book: Gift of the Wild", sourceKey = "LID_BOOK_SOURCE_WORLDDROP"},
        [21850] = {level = 60, rank = 2, itemID = 17683, itemName = "Book: Gift of the Wild II", sourceKey = "LID_BOOK_SOURCE_WORLDDROP"},
        [31018] = {level = 60, rank = 5, itemID = 24101, itemName = "Book of Ferocious Bite V", npc = "The Beast", areaID = 1583, zone = "Blackrock Spire"},
    },
    HUNTER = {
        [19801] = isForever and {level = 60, itemID = 16665, itemName = "Tome of Tranquilizing Shot", npc = "Tracker Stillwind", zone = "Hyjal Summit"} or {level = 60, itemID = 16665, itemName = "Tome of Tranquilizing Shot", npc = "Lucifron", areaID = 2717, zone = "Molten Core"},
    },
    MAGE = {
        [23028] = {level = 56, rank = 1, itemID = 18600, itemName = "Tome of Arcane Brilliance", sourceKey = "LID_BOOK_SOURCE_WORLDDROP"},
        [28609] = {level = 60, rank = 5, itemID = 22890, itemName = "Tome of Frost Ward V", sourceKey = "LID_BOOK_SOURCE_WORLDDROP"},
        [28612] = {level = 60, rank = 7, itemID = 22897, itemName = "Tome of Conjure Food VII", npc = "Archivist Galford", areaID = 2017, zone = "Stratholme"},
    },
    PALADIN = {},
    PRIEST = {
        [21562] = {level = 48, rank = 1, itemID = 17413, itemName = "Codex: Prayer of Fortitude", sourceKey = "LID_BOOK_SOURCE_WORLDDROP"},
        [21564] = {level = 60, rank = 2, itemID = 17414, itemName = "Codex: Prayer of Fortitude II", sourceKey = "LID_BOOK_SOURCE_WORLDDROP"},
        [27683] = {level = 60, rank = 1, itemID = 22393, itemName = "Codex: Prayer of Shadow Protection", sourceKey = "LID_BOOK_SOURCE_WORLDDROP"},
    },
    ROGUE = {
        [31016] = {level = 60, rank = 9, itemID = 24102, itemName = "Manual of Eviscerate IX", npc = "Blackhand Assassin", areaID = 1583, zone = "Blackrock Spire"},
    },
    SHAMAN = {
        [29228] = {level = 60, rank = 6, itemID = 23320, itemName = "Tablet of Flame Shock VI", npc = "Pyroguard Emberseer", areaID = 1583, zone = "Blackrock Spire"},
    },
    WARLOCK = {
        [28610] = {level = 60, rank = 4, itemID = 22891, itemName = "Grimoire of Shadow Ward IV", sourceKey = "LID_BOOK_SOURCE_WORLDDROP"},
    },
    WARRIOR = {},
}

if not isForever then
    local classicRaidBooks = {
        DRUID = {
            [25297] = {level = 60, rank = 11, itemID = 21294, itemName = "Book of Healing Touch XI", areaID = 3429, zone = "Ruins of Ahn'Qiraj"},
            [25298] = {level = 60, rank = 7, itemID = 21295, itemName = "Book of Starfire VII", areaID = 3429, zone = "Ruins of Ahn'Qiraj"},
            [25299] = {level = 60, rank = 11, itemID = 21296, itemName = "Book of Rejuvenation XI", areaID = 3429, zone = "Ruins of Ahn'Qiraj"},
        },
        HUNTER = {
            [25294] = {level = 60, rank = 5, itemID = 21304, itemName = "Guide: Multi-Shot V", areaID = 3429, zone = "Ruins of Ahn'Qiraj"},
            [25295] = {level = 60, rank = 9, itemID = 21306, itemName = "Guide: Serpent Sting IX", areaID = 3429, zone = "Ruins of Ahn'Qiraj"},
            [25296] = {level = 60, rank = 7, itemID = 21307, itemName = "Guide: Aspect of the Hawk VII", areaID = 3429, zone = "Ruins of Ahn'Qiraj"},
        },
        MAGE = {
            [25304] = {level = 60, rank = 11, itemID = 21214, itemName = "Tome of Frostbolt XI", areaID = 3429, zone = "Ruins of Ahn'Qiraj"},
            [25306] = {level = 60, rank = 12, itemID = 21279, itemName = "Tome of Fireball XII", areaID = 3429, zone = "Ruins of Ahn'Qiraj"},
            [25345] = {level = 60, rank = 8, itemID = 21280, itemName = "Tome of Arcane Missiles VIII", areaID = 3429, zone = "Ruins of Ahn'Qiraj"},
            [28271] = {level = 60, itemID = 22739, itemName = "Tome of Polymorph: Turtle", npc = "Gahz'ranka", areaID = 1977, zone = "Zul'Gurub"},
        },
        PALADIN = {
            [25290] = {level = 60, rank = 6, itemID = 21288, itemName = "Libram: Blessing of Wisdom VI", areaID = 3429, zone = "Ruins of Ahn'Qiraj"},
            [25291] = {level = 60, rank = 7, itemID = 21289, itemName = "Libram: Blessing of Might VII", areaID = 3429, zone = "Ruins of Ahn'Qiraj"},
            [25292] = {level = 60, rank = 9, itemID = 21290, itemName = "Libram: Holy Light IX", areaID = 3429, zone = "Ruins of Ahn'Qiraj"},
        },
        PRIEST = {
            [25314] = {level = 60, rank = 5, itemID = 21284, itemName = "Codex of Greater Heal V", areaID = 3429, zone = "Ruins of Ahn'Qiraj"},
            [25315] = {level = 60, rank = 10, itemID = 21285, itemName = "Codex of Renew X", areaID = 3429, zone = "Ruins of Ahn'Qiraj"},
            [25316] = {level = 60, rank = 5, itemID = 21287, itemName = "Codex of Prayer of Healing V", areaID = 3429, zone = "Ruins of Ahn'Qiraj"},
        },
        ROGUE = {
            [25300] = {level = 60, rank = 9, itemID = 21300, itemName = "Handbook of Backstab IX", areaID = 3429, zone = "Ruins of Ahn'Qiraj"},
            [25302] = {level = 60, rank = 5, itemID = 21303, itemName = "Handbook of Feint V", areaID = 3429, zone = "Ruins of Ahn'Qiraj"},
            [25347] = {level = 60, rank = 5, itemID = 21302, itemName = "Handbook of Deadly Poison V", areaID = 3429, zone = "Ruins of Ahn'Qiraj"},
        },
        SHAMAN = {
            [25357] = {level = 60, rank = 10, itemID = 21291, itemName = "Tablet of Healing Wave X", areaID = 3429, zone = "Ruins of Ahn'Qiraj"},
            [25359] = {level = 60, rank = 3, itemID = 21293, itemName = "Tablet of Grace of Air Totem III", areaID = 3429, zone = "Ruins of Ahn'Qiraj"},
            [25361] = {level = 60, rank = 5, itemID = 21292, itemName = "Tablet of Strength of Earth Totem V", areaID = 3429, zone = "Ruins of Ahn'Qiraj"},
        },
        WARLOCK = {
            [25307] = {level = 60, rank = 10, itemID = 21281, itemName = "Grimoire of Shadow Bolt X", areaID = 3429, zone = "Ruins of Ahn'Qiraj"},
            [25309] = {level = 60, rank = 8, itemID = 21282, itemName = "Grimoire of Immolate VIII", areaID = 3429, zone = "Ruins of Ahn'Qiraj"},
            [25311] = {level = 60, rank = 7, itemID = 21283, itemName = "Grimoire of Corruption VII", areaID = 3429, zone = "Ruins of Ahn'Qiraj"},
        },
        WARRIOR = {
            [25286] = {level = 60, rank = 9, itemID = 21297, itemName = "Manual of Heroic Strike IX", areaID = 3429, zone = "Ruins of Ahn'Qiraj"},
            [25288] = {level = 60, rank = 6, itemID = 21299, itemName = "Manual of Revenge VI", areaID = 3429, zone = "Ruins of Ahn'Qiraj"},
            [25289] = {level = 60, rank = 7, itemID = 21298, itemName = "Manual of Battle Shout VII", areaID = 3429, zone = "Ruins of Ahn'Qiraj"},
        },
    }
    for classToken, spells in pairs(classicRaidBooks) do
        TrainerSpells.BookSpells[classToken] = TrainerSpells.BookSpells[classToken] or {}
        for spellID, info in pairs(spells) do
            TrainerSpells.BookSpells[classToken][spellID] = info
        end
    end
end
