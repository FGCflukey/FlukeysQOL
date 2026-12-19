require "TimedActions/ISUpgradeContainer"
require "TimedActions/ISPaintContainer"
require "Moveables/ISMoveableSpriteProps"

local containerTypeDef = {
    ["crate"] = {
        kitType = "Carpentry",
        recipeName = "Crate",
        sprites = {
            [1] = "containers_0", [2] = "containers_1", [3] = "containers_2", [4] = "containers_3",
            [5] = "containers_4", [6] = "containers_5", [7] = "containers_6", [8] = "containers_7"
        }
    },
    ["white_crate"] = {
        kitType = "Carpentry",
        recipeName = "White Crate",
        sprites = {
            [1] = "containers_8", [2] = "containers_9", [3] = "containers_10", [4] = "containers_11",
            [5] = "containers_12", [6] = "containers_13", [7] = "containers_14", [8] = "containers_15"
        }
    },
    ["grey_crate"] = {
        kitType = "Carpentry",
        recipeName = "Grey Crate",
        sprites = {
            [1] = "containers_16", [2] = "containers_17", [3] = "containers_18", [4] = "containers_19",
            [5] = "containers_20", [6] = "containers_21", [7] = "containers_22", [8] = "containers_23"
        }
    },
    ["black_crate"] = {
        kitType = "Carpentry",
        recipeName = "Black Crate",
        sprites = {
            [1] = "containers_24", [2] = "containers_25", [3] = "containers_26", [4] = "containers_27",
            [5] = "containers_28", [6] = "containers_29", [7] = "containers_30", [8] = "containers_31"
        }
    },
    ["light_brown_crate"] = {
        kitType = "Carpentry",
        recipeName = "Light Brown Crate",
        sprites = {
            [1] = "containers_32", [2] = "containers_33", [3] = "containers_34", [4] = "containers_35",
            [5] = "containers_36", [6] = "containers_37", [7] = "containers_38", [8] = "containers_39"
        }
    },
    ["brown_crate"] = {
        kitType = "Carpentry",
        recipeName = "Brown Crate",
        sprites = {
            [1] = "containers_40", [2] = "containers_41", [3] = "containers_42", [4] = "containers_43",
            [5] = "containers_44", [6] = "containers_45", [7] = "containers_46", [8] = "containers_47"
        }
    },
    ["yellow_crate"] = {
        kitType = "Carpentry",
        recipeName = "Yellow Crate",
        sprites = {
            [1] = "containers_48", [2] = "containers_49", [3] = "containers_50", [4] = "containers_51",
            [5] = "containers_52", [6] = "containers_53", [7] = "containers_54", [8] = "containers_55"
        }
    },
    ["orange_crate"] = {
        kitType = "Carpentry",
        recipeName = "Orange Crate",
        sprites = {
            [1] = "containers_56", [2] = "containers_57", [3] = "containers_58", [4] = "containers_59",
            [5] = "containers_60", [6] = "containers_61", [7] = "containers_62", [8] = "containers_63"
        }
    },
    ["red_crate"] = {
        kitType = "Carpentry",
        recipeName = "Red Crate",
        sprites = {
            [1] = "containers_colored_0", [2] = "containers_colored_1", [3] = "containers_colored_2", [4] = "containers_colored_3",
            [5] = "containers_colored_4", [6] = "containers_colored_5", [7] = "containers_colored_6", [8] = "containers_colored_7"
        }
    },
    ["pink_crate"] = {
        kitType = "Carpentry",
        recipeName = "Pink Crate",
        sprites = {
            [1] = "containers_colored_8", [2] = "containers_colored_9", [3] = "containers_colored_10", [4] = "containers_colored_11",
            [5] = "containers_colored_12", [6] = "containers_colored_13", [7] = "containers_colored_14", [8] = "containers_colored_15"
        }
    },
    ["purple_crate"] = {
        kitType = "Carpentry",
        recipeName = "Purple Crate",
        sprites = {
            [1] = "containers_colored_16", [2] = "containers_colored_17", [3] = "containers_colored_18", [4] = "containers_colored_19",
            [5] = "containers_colored_20", [6] = "containers_colored_21", [7] = "containers_colored_22", [8] = "containers_colored_23"
        }
    },
    ["blue_crate"] = {
        kitType = "Carpentry",
        recipeName = "Blue Crate",
        sprites = {
            [1] = "containers_colored_24", [2] = "containers_colored_25", [3] = "containers_colored_26", [4] = "containers_colored_27",
            [5] = "containers_colored_28", [6] = "containers_colored_29", [7] = "containers_colored_30", [8] = "containers_colored_31"
        }
    },
    ["light_blue_crate"] = {
        kitType = "Carpentry",
        recipeName = "Light Blue Crate",
        sprites = {
            [1] = "containers_colored_32", [2] = "containers_colored_33", [3] = "containers_colored_34", [4] = "containers_colored_35",
            [5] = "containers_colored_36", [6] = "containers_colored_37", [7] = "containers_colored_38", [8] = "containers_colored_39"
        }
    },
    ["turquoise_crate"] = {
        kitType = "Carpentry",
        recipeName = "Turquoise Crate",
        sprites = {
            [1] = "containers_colored_40", [2] = "containers_colored_41", [3] = "containers_colored_42", [4] = "containers_colored_43",
            [5] = "containers_colored_44", [6] = "containers_colored_45", [7] = "containers_colored_46", [8] = "containers_colored_47"
        }
    },
    ["cyan_crate"] = {
        kitType = "Carpentry",
        recipeName = "Cyan Crate",
        sprites = {
            [1] = "containers_colored_48", [2] = "containers_colored_49", [3] = "containers_colored_50", [4] = "containers_colored_51",
            [5] = "containers_colored_52", [6] = "containers_colored_53", [7] = "containers_colored_54", [8] = "containers_colored_55"
        }
    },
    ["green_crate"] = {
        kitType = "Carpentry",
        recipeName = "Green Crate",
        sprites = {
            [1] = "containers_colored_56", [2] = "containers_colored_57", [3] = "containers_colored_58", [4] = "containers_colored_59",
            [5] = "containers_colored_60", [6] = "containers_colored_61", [7] = "containers_colored_62", [8] = "containers_colored_63"
        }
    },
    ["military_crate"] = {
        kitType = "Metalworking",
        recipeName = "Military Crate",
        sprites = {
            [1] = "containers_military_0", [2] = "containers_military_1", [3] = "containers_military_2", [4] = "containers_military_3",
            [5] = "containers_military_4", [6] = "containers_military_5", [7] = "containers_military_6", [8] = "containers_military_7"
        }
    },
    ["white_military_crate"] = {
        kitType = "Metalworking",
        recipeName = "White Military Crate",
        sprites = {
            [1] = "containers_military_8", [2] = "containers_military_9", [3] = "containers_military_10", [4] = "containers_military_11",
            [5] = "containers_military_12", [6] = "containers_military_13", [7] = "containers_military_14", [8] = "containers_military_15"
        }
    },
    ["grey_military_crate"] = {
        kitType = "Metalworking",
        recipeName = "Grey Military Crate",
        sprites = {
            [1] = "containers_military_16", [2] = "containers_military_17", [3] = "containers_military_18", [4] = "containers_military_19",
            [5] = "containers_military_20", [6] = "containers_military_21", [7] = "containers_military_22", [8] = "containers_military_23"
        }
    },
    ["black_military_crate"] = {
        kitType = "Metalworking",
        recipeName = "Black Military Crate",
        sprites = {
            [1] = "containers_military_24", [2] = "containers_military_25", [3] = "containers_military_26", [4] = "containers_military_27",
            [5] = "containers_military_28", [6] = "containers_military_29", [7] = "containers_military_30", [8] = "containers_military_31"
        }
    },
    ["brown_military_crate"] = {
        kitType = "Metalworking",
        recipeName = "Brown Military Crate",
        sprites = {
            [1] = "containers_military_32", [2] = "containers_military_33", [3] = "containers_military_34", [4] = "containers_military_35",
            [5] = "containers_military_36", [6] = "containers_military_37", [7] = "containers_military_38", [8] = "containers_military_39"
        }
    },
    ["light_brown_military_crate"] = {
        kitType = "Metalworking",
        recipeName = "Light Brown Military Crate",
        sprites = {
            [1] = "containers_military_40", [2] = "containers_military_41", [3] = "containers_military_42", [4] = "containers_military_43",
            [5] = "containers_military_44", [6] = "containers_military_45", [7] = "containers_military_46", [8] = "containers_military_47"
        }
    },
    ["blue_military_crate"] = {
        kitType = "Metalworking",
        recipeName = "Blue Military Crate",
        sprites = {
            [1] = "containers_military_48", [2] = "containers_military_49", [3] = "containers_military_50", [4] = "containers_military_51",
            [5] = "containers_military_52", [6] = "containers_military_53", [7] = "containers_military_54", [8] = "containers_military_55"
        }
    },
    ["light_blue_military_crate"] = {
        kitType = "Metalworking",
        recipeName = "Light Blue Military Crate",
        sprites = {
            [1] = "containers_military_56", [2] = "containers_military_57", [3] = "containers_military_58", [4] = "containers_military_59",
            [5] = "containers_military_60", [6] = "containers_military_61", [7] = "containers_military_62", [8] = "containers_military_63"
        }
    },
    ["turquoise_military_crate"] = {
        kitType = "Metalworking",
        recipeName = "Turquoise Military Crate",
        sprites = {
            [1] = "containers_military_64", [2] = "containers_military_65", [3] = "containers_military_66", [4] = "containers_military_67",
            [5] = "containers_military_68", [6] = "containers_military_69", [7] = "containers_military_70", [8] = "containers_military_71"
        }
    },
    ["cyan_military_crate"] = {
        kitType = "Metalworking",
        recipeName = "Cyan Military Crate",
        sprites = {
            [1] = "containers_military_72", [2] = "containers_military_73", [3] = "containers_military_74", [4] = "containers_military_75",
            [5] = "containers_military_76", [6] = "containers_military_77", [7] = "containers_military_78", [8] = "containers_military_79"
        }
    },
    ["purple_military_crate"] = {
        kitType = "Metalworking",
        recipeName = "Purple Military Crate",
        sprites = {
            [1] = "containers_military_80", [2] = "containers_military_81", [3] = "containers_military_82", [4] = "containers_military_83",
            [5] = "containers_military_84", [6] = "containers_military_85", [7] = "containers_military_86", [8] = "containers_military_87"
        }
    },
    ["pink_military_crate"] = {
        kitType = "Metalworking",
        recipeName = "Pink Military Crate",
        sprites = {
            [1] = "containers_military_88", [2] = "containers_military_89", [3] = "containers_military_90", [4] = "containers_military_91",
            [5] = "containers_military_92", [6] = "containers_military_93", [7] = "containers_military_94", [8] = "containers_military_95"
        }
    },
    ["green_military_crate"] = {
        kitType = "Metalworking",
        recipeName = "Green Military Crate",
        sprites = {
            [1] = "containers_military_96", [2] = "containers_military_97", [3] = "containers_military_98", [4] = "containers_military_99",
            [5] = "containers_military_100", [6] = "containers_military_101", [7] = "containers_military_102", [8] = "containers_military_103"
        }
    },
    ["yellow_military_crate"] = {
        kitType = "Metalworking",
        recipeName = "Yellow Military Crate",
        sprites = {
            [1] = "containers_military_104", [2] = "containers_military_105", [3] = "containers_military_106", [4] = "containers_military_107",
            [5] = "containers_military_108", [6] = "containers_military_109", [7] = "containers_military_110", [8] = "containers_military_111"
        }
    },
    ["orange_military_crate"] = {
        kitType = "Metalworking",
        recipeName = "Orange Military Crate",
        sprites = {
            [1] = "containers_military_112", [2] = "containers_military_113", [3] = "containers_military_114", [4] = "containers_military_115",
            [5] = "containers_military_116", [6] = "containers_military_117", [7] = "containers_military_118", [8] = "containers_military_119"
        }
    },
    ["red_military_crate"] = {
        kitType = "Metalworking",
        recipeName = "Red Military Crate",
        sprites = {
            [1] = "containers_military_120", [2] = "containers_military_121", [3] = "containers_military_122", [4] = "containers_military_123",
            [5] = "containers_military_124", [6] = "containers_military_125", [7] = "containers_military_126", [8] = "containers_military_127"
        }
    },
    ["half_crate"] = {
        kitType = "Carpentry",
        recipeName = "Half Crate",
        sprites = {
            [1] = "containers_02_0", [2] = "containers_02_1", [3] = "containers_02_2", [4] = "containers_02_3",
            [5] = "containers_02_4", [6] = "containers_02_5", [7] = "containers_02_6", [8] = "containers_02_7"
        }
    },
    ["white_half_crate"] = {
        kitType = "Carpentry",
        recipeName = "White Half Crate",
        sprites = {
            [1] = "containers_02_8", [2] = "containers_02_9", [3] = "containers_02_10", [4] = "containers_02_11",
            [5] = "containers_02_12", [6] = "containers_02_13", [7] = "containers_02_14", [8] = "containers_02_15"
        }
    },
    ["grey_half_crate"] = {
        kitType = "Carpentry",
        recipeName = "Grey Half Crate",
        sprites = {
            [1] = "containers_02_16", [2] = "containers_02_17", [3] = "containers_02_18", [4] = "containers_02_19",
            [5] = "containers_02_20", [6] = "containers_02_21", [7] = "containers_02_22", [8] = "containers_02_23"
        }
    },
    ["black_half_crate"] = {
        kitType = "Carpentry",
        recipeName = "Black Half Crate",
        sprites = {
            [1] = "containers_02_24", [2] = "containers_02_25", [3] = "containers_02_26", [4] = "containers_02_27",
            [5] = "containers_02_28", [6] = "containers_02_29", [7] = "containers_02_30", [8] = "containers_02_31"
        }
    },
    ["light_brown_half_crate"] = {
        kitType = "Carpentry",
        recipeName = "Light Brown Half Crate",
        sprites = {
            [1] = "containers_02_32", [2] = "containers_02_33", [3] = "containers_02_34", [4] = "containers_02_35",
            [5] = "containers_02_36", [6] = "containers_02_37", [7] = "containers_02_38", [8] = "containers_02_39"
        }
    },
    ["brown_half_crate"] = {
        kitType = "Carpentry",
        recipeName = "Brown Half Crate",
        sprites = {
            [1] = "containers_02_40", [2] = "containers_02_41", [3] = "containers_02_42", [4] = "containers_02_43",
            [5] = "containers_02_44", [6] = "containers_02_45", [7] = "containers_02_46", [8] = "containers_02_47"
        }
    },
    ["yellow_half_crate"] = {
        kitType = "Carpentry",
        recipeName = "Yellow Half Crate",
        sprites = {
            [1] = "containers_02_48", [2] = "containers_02_49", [3] = "containers_02_50", [4] = "containers_02_51",
            [5] = "containers_02_52", [6] = "containers_02_53", [7] = "containers_02_54", [8] = "containers_02_55"
        }
    },
    ["orange_half_crate"] = {
        kitType = "Carpentry",
        recipeName = "Orange Half Crate",
        sprites = {
            [1] = "containers_02_56", [2] = "containers_02_57", [3] = "containers_02_58", [4] = "containers_02_59",
            [5] = "containers_02_60", [6] = "containers_02_61", [7] = "containers_02_62", [8] = "containers_02_63"
        }
    },
    ["red_half_crate"] = {
        kitType = "Carpentry",
        recipeName = "Red Half Crate",
        sprites = {
            [1] = "containers_02_64", [2] = "containers_02_65", [3] = "containers_02_66", [4] = "containers_02_67",
            [5] = "containers_02_68", [6] = "containers_02_69", [7] = "containers_02_70", [8] = "containers_02_71"
        }
    },
    ["pink_half_crate"] = {
        kitType = "Carpentry",
        recipeName = "Pink Half Crate",
        sprites = {
            [1] = "containers_02_72", [2] = "containers_02_73", [3] = "containers_02_74", [4] = "containers_02_75",
            [5] = "containers_02_76", [6] = "containers_02_77", [7] = "containers_02_78", [8] = "containers_02_79"
        }
    },
    ["purple_half_crate"] = {
        kitType = "Carpentry",
        recipeName = "Purple Half Crate",
        sprites = {
            [1] = "containers_02_80", [2] = "containers_02_81", [3] = "containers_02_82", [4] = "containers_02_83",
            [5] = "containers_02_84", [6] = "containers_02_85", [7] = "containers_02_86", [8] = "containers_02_87"
        }
    },
    ["blue_half_crate"] = {
        kitType = "Carpentry",
        recipeName = "Blue Half Crate",
        sprites = {
            [1] = "containers_02_88", [2] = "containers_02_89", [3] = "containers_02_90", [4] = "containers_02_91",
            [5] = "containers_02_92", [6] = "containers_02_93", [7] = "containers_02_94", [8] = "containers_02_95"
        }
    },
    ["light_blue_half_crate"] = {
        kitType = "Carpentry",
        recipeName = "Light Blue Half Crate",
        sprites = {
            [1] = "containers_02_96", [2] = "containers_02_97", [3] = "containers_02_98", [4] = "containers_02_99",
            [5] = "containers_02_100", [6] = "containers_02_101", [7] = "containers_02_102", [8] = "containers_02_103"
        }
    },
    ["turquoise_half_crate"] = {
        kitType = "Carpentry",
        recipeName = "Turquoise Half Crate",
        sprites = {
            [1] = "containers_02_104", [2] = "containers_02_105", [3] = "containers_02_106", [4] = "containers_02_107",
            [5] = "containers_02_108", [6] = "containers_02_109", [7] = "containers_02_110", [8] = "containers_02_111"
        }
    },
    ["cyan_half_crate"] = {
        kitType = "Carpentry",
        recipeName = "Cyan Half Crate",
        sprites = {
            [1] = "containers_02_112", [2] = "containers_02_113", [3] = "containers_02_114", [4] = "containers_02_115",
            [5] = "containers_02_116", [6] = "containers_02_117", [7] = "containers_02_118", [8] = "containers_02_119"
        }
    },
    ["green_half_crate"] = {
        kitType = "Carpentry",
        recipeName = "Green Half Crate",
        sprites = {
            [1] = "containers_02_120", [2] = "containers_02_121", [3] = "containers_02_122", [4] = "containers_02_123",
            [5] = "containers_02_124", [6] = "containers_02_125", [7] = "containers_02_126", [8] = "containers_02_127"
        }
    },
}

local containerMapping = {}
for containerType, typeData in pairs(containerTypeDef) do
    for tier, spriteData in pairs(typeData.sprites) do
        if type(spriteData) == "table" then
            for _, spriteName in ipairs(spriteData) do
                containerMapping[spriteName] = {
                    tier = tier,
                    kitType = typeData.kitType,
                    group = containerType
                }
            end
        else
            containerMapping[spriteData] = {
                tier = tier,
                kitType = typeData.kitType,
                group = containerType
            }
        end
    end
end

local nativePaintableSpriteAliases = {
    crate = {
        "carpentry_01_16",
        "carpentry_01_17",
        "carpentry_01_18",
        "carpentry_01_19",
        "carpentry_01_20",
        "carpentry_01_21"
    },
    military_crate = {
        "location_military_generic_01_0",
        "location_military_generic_01_1",
        "location_military_generic_01_2",
        "location_military_generic_01_3",
        "location_military_generic_01_4",
        "location_military_generic_01_5",
        "location_military_generic_01_8",
        "location_military_generic_01_9",
        "location_military_generic_01_10",
        "location_military_generic_01_11",
        "location_military_generic_01_12",
        "location_military_generic_01_13"
    },
    half_crate = {
        "location_shop_greenes_01_35",
        "location_shop_greenes_01_36"
    }
}

for containerType, spriteNames in pairs(nativePaintableSpriteAliases) do
    local typeData = containerTypeDef[containerType]
    if typeData then
        for _, spriteName in ipairs(spriteNames) do
            containerMapping[spriteName] = {
                tier = 1,
                kitType = typeData.kitType,
                group = containerType
            }
        end
    end
end

local tierCapacities = {
    small = {
        [1] = 60, [2] = 125, [3] = 250, [4] = 375,
        [5] = 500, [6] = 1000, [7] = 2500, [8] = 5000
    },
    medium = {
        [1] = 75, [2] = 200, [3] = 375, [4] = 500,
        [5] = 750, [6] = 1500, [7] = 3750, [8] = 7500
    },
    large = {
        [1] = 100, [2] = 250, [3] = 500, [4] = 750,
        [5] = 1000, [6] = 2000, [7] = 5000, [8] = 10000
    }
}

local STORAGE_TIER_KEY = "CCStorageTier"
local STORAGE_CAPACITY_KEY = "CCStorageCapacity"

CCTieredStorage = CCTieredStorage or {}

local function getUpgradeKitItemName(kitType, tier)
    return "CC." .. kitType .. "UpgradeKit" .. tier
end

function CCTieredStorage.getUpgradeKitItemName(kitType, tier)
    if not kitType or not tier then
        return nil
    end

    return getUpgradeKitItemName(kitType, tier)
end

local function getMaxAllowedTier()
    if not SandboxVars
        or not SandboxVars.CustomizableRecipes
        or SandboxVars.CustomizableRecipes.CContainersEnabled ~= true then
        return 0
    end

    local selectedValue = SandboxVars
        and SandboxVars.CustomizableRecipes
        and SandboxVars.CustomizableRecipes.CContainers
        or 1

    return math.max(1, math.min(selectedValue, 8))
end

local function shouldRecoverInstalledKits()
    return SandboxVars
        and SandboxVars.CustomizableRecipes
        and SandboxVars.CustomizableRecipes.CContainersRecoverInstalledKits == true
end

local function shouldAllowTierSkipping()
    return SandboxVars
        and SandboxVars.CustomizableRecipes
        and SandboxVars.CustomizableRecipes.CContainersAllowTierSkipping == true
end

CCTieredStorage.recoverInstalledKitsEnabled = shouldRecoverInstalledKits
CCTieredStorage.allowTierSkipping = shouldAllowTierSkipping

local spriteDefs = {
    spriteNames = {
        -- appliances_cooking_01
        ["appliances_cooking_01_0"] = { kitType = "Electrical", sizeClass = "medium" },
        ["appliances_cooking_01_1"] = { kitType = "Electrical", sizeClass = "medium" },
        ["appliances_cooking_01_2"] = { kitType = "Electrical", sizeClass = "medium" },
        ["appliances_cooking_01_3"] = { kitType = "Electrical", sizeClass = "medium" },
        ["appliances_cooking_01_4"] = { kitType = "Electrical", sizeClass = "medium" },
        ["appliances_cooking_01_5"] = { kitType = "Electrical", sizeClass = "medium" },
        ["appliances_cooking_01_6"] = { kitType = "Electrical", sizeClass = "medium" },
        ["appliances_cooking_01_7"] = { kitType = "Electrical", sizeClass = "medium" },
        ["appliances_cooking_01_8"] = { kitType = "Electrical", sizeClass = "medium" },
        ["appliances_cooking_01_9"] = { kitType = "Electrical", sizeClass = "medium" },
        ["appliances_cooking_01_10"] = { kitType = "Electrical", sizeClass = "medium" },
        ["appliances_cooking_01_11"] = { kitType = "Electrical", sizeClass = "medium" },
        ["appliances_cooking_01_12"] = { kitType = "Electrical", sizeClass = "medium" },
        ["appliances_cooking_01_13"] = { kitType = "Electrical", sizeClass = "medium" },
        ["appliances_cooking_01_14"] = { kitType = "Electrical", sizeClass = "medium" },
        ["appliances_cooking_01_15"] = { kitType = "Electrical", sizeClass = "medium" },
        -- appliances_refrigeration_01
        ["appliances_refrigeration_01_0"] = { kitType = "Electrical", sizeClass = "large" },
        ["appliances_refrigeration_01_1"] = { kitType = "Electrical", sizeClass = "large" },
        ["appliances_refrigeration_01_2"] = { kitType = "Electrical", sizeClass = "large" },
        ["appliances_refrigeration_01_3"] = { kitType = "Electrical", sizeClass = "large" },
        ["appliances_refrigeration_01_4"] = { kitType = "Electrical", sizeClass = "large" },
        ["appliances_refrigeration_01_5"] = { kitType = "Electrical", sizeClass = "large" },
        ["appliances_refrigeration_01_6"] = { kitType = "Electrical", sizeClass = "large" },
        ["appliances_refrigeration_01_7"] = { kitType = "Electrical", sizeClass = "large" },
        ["appliances_refrigeration_01_8"] = { kitType = "Electrical", sizeClass = "large" },
        ["appliances_refrigeration_01_9"] = { kitType = "Electrical", sizeClass = "large" },
        ["appliances_refrigeration_01_10"] = { kitType = "Electrical", sizeClass = "large" },
        ["appliances_refrigeration_01_11"] = { kitType = "Electrical", sizeClass = "large" },
        ["appliances_refrigeration_01_12"] = { kitType = "Electrical", sizeClass = "large" },
        ["appliances_refrigeration_01_13"] = { kitType = "Electrical", sizeClass = "large" },
        ["appliances_refrigeration_01_14"] = { kitType = "Electrical", sizeClass = "large" },
        ["appliances_refrigeration_01_15"] = { kitType = "Electrical", sizeClass = "large" },
        ["appliances_refrigeration_01_16"] = { kitType = "Electrical", sizeClass = "large" },
        ["appliances_refrigeration_01_17"] = { kitType = "Electrical", sizeClass = "large" },
        ["appliances_refrigeration_01_18"] = { kitType = "Electrical", sizeClass = "large" },
        ["appliances_refrigeration_01_19"] = { kitType = "Electrical", sizeClass = "large" },
        ["appliances_refrigeration_01_20"] = { kitType = "Electrical", sizeClass = "large" },
        ["appliances_refrigeration_01_21"] = { kitType = "Electrical", sizeClass = "large" },
        ["appliances_refrigeration_01_22"] = { kitType = "Electrical", sizeClass = "large" },
        ["appliances_refrigeration_01_23"] = { kitType = "Electrical", sizeClass = "large" },
        ["appliances_refrigeration_01_24"] = { kitType = "Electrical", sizeClass = "small" },
        ["appliances_refrigeration_01_25"] = { kitType = "Electrical", sizeClass = "small" },
        ["appliances_refrigeration_01_26"] = { kitType = "Electrical", sizeClass = "small" },
        ["appliances_refrigeration_01_27"] = { kitType = "Electrical", sizeClass = "small" },
        ["appliances_refrigeration_01_28"] = { kitType = "Electrical", sizeClass = "large" },
        ["appliances_refrigeration_01_29"] = { kitType = "Electrical", sizeClass = "large" },
        ["appliances_refrigeration_01_30"] = { kitType = "Electrical", sizeClass = "large" },
        ["appliances_refrigeration_01_31"] = { kitType = "Electrical", sizeClass = "large" },
        ["appliances_refrigeration_01_32"] = { kitType = "Electrical", sizeClass = "large" },
        ["appliances_refrigeration_01_33"] = { kitType = "Electrical", sizeClass = "large" },
        ["appliances_refrigeration_01_34"] = { kitType = "Electrical", sizeClass = "large" },
        ["appliances_refrigeration_01_35"] = { kitType = "Electrical", sizeClass = "large" },
        ["appliances_refrigeration_01_36"] = { kitType = "Electrical", sizeClass = "large" },
        ["appliances_refrigeration_01_37"] = { kitType = "Electrical", sizeClass = "large" },
        ["appliances_refrigeration_01_38"] = { kitType = "Electrical", sizeClass = "large" },
        ["appliances_refrigeration_01_39"] = { kitType = "Electrical", sizeClass = "large" },
        ["appliances_refrigeration_01_40"] = { kitType = "Electrical", sizeClass = "large" },
        ["appliances_refrigeration_01_41"] = { kitType = "Electrical", sizeClass = "large" },
        ["appliances_refrigeration_01_42"] = { kitType = "Electrical", sizeClass = "large" },
        ["appliances_refrigeration_01_43"] = { kitType = "Electrical", sizeClass = "large" },
        ["appliances_refrigeration_01_44"] = { kitType = "Electrical", sizeClass = "large" },
        ["appliances_refrigeration_01_45"] = { kitType = "Electrical", sizeClass = "large" },
        ["appliances_refrigeration_01_46"] = { kitType = "Electrical", sizeClass = "large" },
        ["appliances_refrigeration_01_47"] = { kitType = "Electrical", sizeClass = "large" },
        -- carpentry_01
        ["carpentry_01_16"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["carpentry_01_17"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["carpentry_01_18"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["carpentry_01_19"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["carpentry_01_20"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["carpentry_01_21"] = { kitType = "Carpentry", sizeClass = "medium" },
        -- constructedobjects_01
        ["constructedobjects_01_44"] = { kitType = "Metalworking", sizeClass = "medium" },
        ["constructedobjects_01_45"] = { kitType = "Metalworking", sizeClass = "medium" },
        ["constructedobjects_01_46"] = { kitType = "Metalworking", sizeClass = "medium" },
        ["constructedobjects_01_47"] = { kitType = "Metalworking", sizeClass = "medium" },
        -- fixtures_counters_01
        ["fixtures_counters_01_0"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["fixtures_counters_01_1"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["fixtures_counters_01_2"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["fixtures_counters_01_3"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["fixtures_counters_01_4"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["fixtures_counters_01_5"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["fixtures_counters_01_6"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["fixtures_counters_01_7"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["fixtures_counters_01_8"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["fixtures_counters_01_9"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["fixtures_counters_01_10"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["fixtures_counters_01_11"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["fixtures_counters_01_12"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["fixtures_counters_01_13"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["fixtures_counters_01_14"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["fixtures_counters_01_15"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["fixtures_counters_01_26"] = { kitType = "Carpentry", sizeClass = "small" },
        ["fixtures_counters_01_27"] = { kitType = "Carpentry", sizeClass = "small" },
        ["fixtures_counters_01_32"] = { kitType = "Metalworking", sizeClass = "medium" },
        ["fixtures_counters_01_33"] = { kitType = "Metalworking", sizeClass = "medium" },
        ["fixtures_counters_01_34"] = { kitType = "Metalworking", sizeClass = "medium" },
        ["fixtures_counters_01_35"] = { kitType = "Metalworking", sizeClass = "medium" },
        ["fixtures_counters_01_36"] = { kitType = "Metalworking", sizeClass = "medium" },
        ["fixtures_counters_01_37"] = { kitType = "Metalworking", sizeClass = "medium" },
        ["fixtures_counters_01_38"] = { kitType = "Metalworking", sizeClass = "medium" },
        ["fixtures_counters_01_39"] = { kitType = "Metalworking", sizeClass = "medium" },
        ["fixtures_counters_01_40"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["fixtures_counters_01_41"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["fixtures_counters_01_42"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["fixtures_counters_01_43"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["fixtures_counters_01_44"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["fixtures_counters_01_45"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["fixtures_counters_01_46"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["fixtures_counters_01_47"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["fixtures_counters_01_48"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["fixtures_counters_01_49"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["fixtures_counters_01_50"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["fixtures_counters_01_51"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["fixtures_counters_01_52"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["fixtures_counters_01_53"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["fixtures_counters_01_54"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["fixtures_counters_01_55"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["fixtures_counters_01_56"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["fixtures_counters_01_57"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["fixtures_counters_01_58"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["fixtures_counters_01_59"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["fixtures_counters_01_60"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["fixtures_counters_01_61"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["fixtures_counters_01_62"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["fixtures_counters_01_63"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["fixtures_counters_01_64"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["fixtures_counters_01_65"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["fixtures_counters_01_66"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["fixtures_counters_01_67"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["fixtures_counters_01_68"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["fixtures_counters_01_69"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["fixtures_counters_01_70"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["fixtures_counters_01_71"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["fixtures_counters_01_72"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["fixtures_counters_01_73"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["fixtures_counters_01_74"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["fixtures_counters_01_75"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["fixtures_counters_01_76"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["fixtures_counters_01_77"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["fixtures_counters_01_78"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["fixtures_counters_01_79"] = { kitType = "Carpentry", sizeClass = "medium" },
        -- furniture_shelving_01
        ["furniture_shelving_01_0"] = { kitType = "Carpentry", sizeClass = "small" },
        ["furniture_shelving_01_1"] = { kitType = "Carpentry", sizeClass = "small" },
        ["furniture_shelving_01_2"] = { kitType = "Carpentry", sizeClass = "small" },
        ["furniture_shelving_01_3"] = { kitType = "Carpentry", sizeClass = "small" },
        ["furniture_shelving_01_4"] = { kitType = "Carpentry", sizeClass = "small" },
        ["furniture_shelving_01_8"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["furniture_shelving_01_9"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["furniture_shelving_01_10"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["furniture_shelving_01_16"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["furniture_shelving_01_17"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["furniture_shelving_01_18"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["furniture_shelving_01_19"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["furniture_shelving_01_20"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["furniture_shelving_01_21"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["furniture_shelving_01_22"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["furniture_shelving_01_23"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["furniture_shelving_01_24"] = { kitType = "Metalworking", sizeClass = "large" },
        ["furniture_shelving_01_25"] = { kitType = "Metalworking", sizeClass = "large" },
        ["furniture_shelving_01_26"] = { kitType = "Metalworking", sizeClass = "large" },
        ["furniture_shelving_01_27"] = { kitType = "Metalworking", sizeClass = "large" },
        ["furniture_shelving_01_28"] = { kitType = "Metalworking", sizeClass = "small" },
        ["furniture_shelving_01_29"] = { kitType = "Metalworking", sizeClass = "small" },
        ["furniture_shelving_01_30"] = { kitType = "Metalworking", sizeClass = "small" },
        ["furniture_shelving_01_31"] = { kitType = "Metalworking", sizeClass = "small" },
        ["furniture_shelving_01_32"] = { kitType = "Carpentry", sizeClass = "small" },
        ["furniture_shelving_01_33"] = { kitType = "Carpentry", sizeClass = "small" },
        ["furniture_shelving_01_34"] = { kitType = "Carpentry", sizeClass = "small" },
        ["furniture_shelving_01_35"] = { kitType = "Carpentry", sizeClass = "small" },
        ["furniture_shelving_01_36"] = { kitType = "Carpentry", sizeClass = "small" },
        ["furniture_shelving_01_37"] = { kitType = "Carpentry", sizeClass = "small" },
        ["furniture_shelving_01_40"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_shelving_01_41"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_shelving_01_42"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_shelving_01_43"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_shelving_01_44"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_shelving_01_45"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_shelving_01_46"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_shelving_01_47"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_shelving_01_48"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["furniture_shelving_01_49"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["furniture_shelving_01_50"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["furniture_shelving_01_51"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["furniture_shelving_01_52"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["furniture_shelving_01_53"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["furniture_shelving_01_54"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["furniture_shelving_01_55"] = { kitType = "Carpentry", sizeClass = "medium" },
        -- furniture_storage_01
        ["furniture_storage_01_0"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_storage_01_1"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_storage_01_2"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_storage_01_3"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_storage_01_4"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_storage_01_5"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_storage_01_6"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_storage_01_7"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_storage_01_8"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["furniture_storage_01_9"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["furniture_storage_01_10"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["furniture_storage_01_11"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["furniture_storage_01_12"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["furniture_storage_01_13"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["furniture_storage_01_14"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["furniture_storage_01_15"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["furniture_storage_01_16"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_storage_01_17"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_storage_01_18"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_storage_01_19"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_storage_01_20"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_storage_01_21"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_storage_01_22"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_storage_01_23"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_storage_01_24"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_storage_01_25"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_storage_01_26"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_storage_01_27"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_storage_01_28"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_storage_01_29"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_storage_01_30"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_storage_01_31"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_storage_01_32"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["furniture_storage_01_33"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["furniture_storage_01_34"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["furniture_storage_01_35"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["furniture_storage_01_36"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_storage_01_37"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_storage_01_38"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_storage_01_39"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_storage_01_40"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["furniture_storage_01_41"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["furniture_storage_01_42"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["furniture_storage_01_43"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["furniture_storage_01_44"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["furniture_storage_01_45"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["furniture_storage_01_46"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["furniture_storage_01_47"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["furniture_storage_01_48"] = { kitType = "Carpentry", sizeClass = "small" },
        ["furniture_storage_01_49"] = { kitType = "Carpentry", sizeClass = "small" },
        ["furniture_storage_01_50"] = { kitType = "Carpentry", sizeClass = "small" },
        ["furniture_storage_01_51"] = { kitType = "Carpentry", sizeClass = "small" },
        ["furniture_storage_01_52"] = { kitType = "Carpentry", sizeClass = "small" },
        ["furniture_storage_01_53"] = { kitType = "Carpentry", sizeClass = "small" },
        ["furniture_storage_01_54"] = { kitType = "Carpentry", sizeClass = "small" },
        ["furniture_storage_01_55"] = { kitType = "Carpentry", sizeClass = "small" },
        ["furniture_storage_01_56"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_storage_01_57"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_storage_01_58"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_storage_01_59"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_storage_01_60"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_storage_01_61"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_storage_01_62"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_storage_01_63"] = { kitType = "Carpentry", sizeClass = "large" },
        -- furniture_storage_02
        ["furniture_storage_02_0"] = { kitType = "Metalworking", sizeClass = "large" },
        ["furniture_storage_02_1"] = { kitType = "Metalworking", sizeClass = "large" },
        ["furniture_storage_02_2"] = { kitType = "Metalworking", sizeClass = "large" },
        ["furniture_storage_02_3"] = { kitType = "Metalworking", sizeClass = "large" },
        ["furniture_storage_02_4"] = { kitType = "Metalworking", sizeClass = "large" },
        ["furniture_storage_02_5"] = { kitType = "Metalworking", sizeClass = "large" },
        ["furniture_storage_02_6"] = { kitType = "Metalworking", sizeClass = "large" },
        ["furniture_storage_02_7"] = { kitType = "Metalworking", sizeClass = "large" },
        ["furniture_storage_02_8"] = { kitType = "Metalworking", sizeClass = "medium" },
        ["furniture_storage_02_9"] = { kitType = "Metalworking", sizeClass = "medium" },
        ["furniture_storage_02_10"] = { kitType = "Metalworking", sizeClass = "medium" },
        ["furniture_storage_02_11"] = { kitType = "Metalworking", sizeClass = "medium" },
        ["furniture_storage_02_12"] = { kitType = "Metalworking", sizeClass = "large" },
        ["furniture_storage_02_13"] = { kitType = "Metalworking", sizeClass = "large" },
        ["furniture_storage_02_14"] = { kitType = "Metalworking", sizeClass = "large" },
        ["furniture_storage_02_15"] = { kitType = "Metalworking", sizeClass = "large" },
        ["furniture_storage_02_16"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["furniture_storage_02_17"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["furniture_storage_02_18"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["furniture_storage_02_19"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["furniture_storage_02_20"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_storage_02_21"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_storage_02_22"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_storage_02_23"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_storage_02_24"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["furniture_storage_02_25"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["furniture_storage_02_26"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["furniture_storage_02_27"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["furniture_storage_02_28"] = { kitType = "Carpentry", sizeClass = "small" },
        ["furniture_storage_02_29"] = { kitType = "Carpentry", sizeClass = "small" },
        ["furniture_storage_02_30"] = { kitType = "Carpentry", sizeClass = "small" },
        ["furniture_storage_02_31"] = { kitType = "Carpentry", sizeClass = "small" },
        ["furniture_storage_02_32"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_storage_02_33"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_storage_02_34"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_storage_02_35"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_storage_02_36"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_storage_02_37"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_storage_02_38"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_storage_02_39"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_storage_02_40"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_storage_02_41"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_storage_02_42"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_storage_02_43"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_storage_02_44"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_storage_02_45"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_storage_02_46"] = { kitType = "Carpentry", sizeClass = "large" },
        ["furniture_storage_02_47"] = { kitType = "Carpentry", sizeClass = "large" },
        -- location_business_machinery_01
        ["location_business_machinery_01_32"] = { kitType = "Metalworking", sizeClass = "medium" },
        ["location_business_machinery_01_33"] = { kitType = "Metalworking", sizeClass = "medium" },
        ["location_business_machinery_01_34"] = { kitType = "Metalworking", sizeClass = "medium" },
        ["location_business_machinery_01_35"] = { kitType = "Metalworking", sizeClass = "medium" },
        -- location_business_office_generic_01
        ["location_business_office_generic_01_16"] = { kitType = "Metalworking", sizeClass = "small" },
        ["location_business_office_generic_01_17"] = { kitType = "Metalworking", sizeClass = "small" },
        ["location_business_office_generic_01_24"] = { kitType = "Metalworking", sizeClass = "small" },
        ["location_business_office_generic_01_25"] = { kitType = "Metalworking", sizeClass = "small" },
        ["location_business_office_generic_01_32"] = { kitType = "Metalworking", sizeClass = "small" },
        ["location_business_office_generic_01_33"] = { kitType = "Metalworking", sizeClass = "small" },
        ["location_business_office_generic_01_34"] = { kitType = "Metalworking", sizeClass = "small" },
        ["location_business_office_generic_01_35"] = { kitType = "Metalworking", sizeClass = "small" },
        -- location_military_generic_01
        ["location_military_generic_01_0"] = { kitType = "Metalworking", sizeClass = "medium" },
        ["location_military_generic_01_1"] = { kitType = "Metalworking", sizeClass = "medium" },
        ["location_military_generic_01_2"] = { kitType = "Metalworking", sizeClass = "medium" },
        ["location_military_generic_01_3"] = { kitType = "Metalworking", sizeClass = "medium" },
        ["location_military_generic_01_4"] = { kitType = "Metalworking", sizeClass = "medium" },
        ["location_military_generic_01_5"] = { kitType = "Metalworking", sizeClass = "medium" },
        ["location_military_generic_01_8"] = { kitType = "Metalworking", sizeClass = "medium" },
        ["location_military_generic_01_9"] = { kitType = "Metalworking", sizeClass = "medium" },
        ["location_military_generic_01_10"] = { kitType = "Metalworking", sizeClass = "medium" },
        ["location_military_generic_01_11"] = { kitType = "Metalworking", sizeClass = "medium" },
        ["location_military_generic_01_12"] = { kitType = "Metalworking", sizeClass = "medium" },
        ["location_military_generic_01_13"] = { kitType = "Metalworking", sizeClass = "medium" },
        ["location_military_generic_01_22"] = { kitType = "Metalworking", sizeClass = "large" },
        ["location_military_generic_01_23"] = { kitType = "Metalworking", sizeClass = "large" },
        ["location_military_generic_01_30"] = { kitType = "Metalworking", sizeClass = "large" },
        ["location_military_generic_01_31"] = { kitType = "Metalworking", sizeClass = "large" },
        -- location_shop_accessories_01
        ["location_shop_accessories_01_16"] = { kitType = "Electrical", sizeClass = "large" },
        ["location_shop_accessories_01_17"] = { kitType = "Electrical", sizeClass = "large" },
        ["location_shop_accessories_01_18"] = { kitType = "Electrical", sizeClass = "large" },
        ["location_shop_accessories_01_19"] = { kitType = "Electrical", sizeClass = "large" },
        ["location_shop_accessories_01_28"] = { kitType = "Electrical", sizeClass = "large" },
        ["location_shop_accessories_01_29"] = { kitType = "Electrical", sizeClass = "large" },
        ["location_shop_accessories_01_30"] = { kitType = "Electrical", sizeClass = "large" },
        ["location_shop_accessories_01_31"] = { kitType = "Electrical", sizeClass = "large" },
        -- location_shop_greenes_01
        ["location_shop_greenes_01_35"] = { kitType = "Carpentry", sizeClass = "small" },
        ["location_shop_greenes_01_36"] = { kitType = "Carpentry", sizeClass = "small" },
        -- location_trailer_02
        ["location_trailer_02_10"] = { kitType = "Electrical", sizeClass = "small" },
        ["location_trailer_02_11"] = { kitType = "Electrical", sizeClass = "small" },
        ["location_trailer_02_16"] = { kitType = "Electrical", sizeClass = "small" },
        ["location_trailer_02_17"] = { kitType = "Electrical", sizeClass = "small" },
        ["location_trailer_02_18"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["location_trailer_02_19"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["location_trailer_02_20"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["location_trailer_02_21"] = { kitType = "Carpentry", sizeClass = "medium" },
        ["location_trailer_02_22"] = { kitType = "Carpentry", sizeClass = "small" },
        ["location_trailer_02_23"] = { kitType = "Carpentry", sizeClass = "small" },
        -- trashcontainers_01
        ["trashcontainers_01_0"] = { kitType = "Metalworking", sizeClass = "small" },
        ["trashcontainers_01_1"] = { kitType = "Metalworking", sizeClass = "small" },
        ["trashcontainers_01_2"] = { kitType = "Metalworking", sizeClass = "small" },
        ["trashcontainers_01_3"] = { kitType = "Metalworking", sizeClass = "small" },
        ["trashcontainers_01_8"] = { kitType = "Metalworking", sizeClass = "large" },
        ["trashcontainers_01_9"] = { kitType = "Metalworking", sizeClass = "large" },
        ["trashcontainers_01_10"] = { kitType = "Metalworking", sizeClass = "large" },
        ["trashcontainers_01_11"] = { kitType = "Metalworking", sizeClass = "large" },
        ["trashcontainers_01_12"] = { kitType = "Metalworking", sizeClass = "large" },
        ["trashcontainers_01_13"] = { kitType = "Metalworking", sizeClass = "large" },
        ["trashcontainers_01_14"] = { kitType = "Metalworking", sizeClass = "large" },
        ["trashcontainers_01_15"] = { kitType = "Metalworking", sizeClass = "large" },
        ["trashcontainers_01_16"] = { kitType = "Metalworking", sizeClass = "small" },
        ["trashcontainers_01_17"] = { kitType = "Metalworking", sizeClass = "small" },
        ["trashcontainers_01_18"] = { kitType = "Metalworking", sizeClass = "small" },
        ["trashcontainers_01_19"] = { kitType = "Metalworking", sizeClass = "small" },
        ["trashcontainers_01_20"] = { kitType = "Metalworking", sizeClass = "small" },
        ["trashcontainers_01_24"] = { kitType = "Metalworking", sizeClass = "small" },
        ["trashcontainers_01_25"] = { kitType = "Metalworking", sizeClass = "small" },
        ["trashcontainers_01_26"] = { kitType = "Metalworking", sizeClass = "small" },
        ["trashcontainers_01_27"] = { kitType = "Metalworking", sizeClass = "small" }
    }
}

local function syncWorldObjectContainer(worldObject)
    if not isServer() or not worldObject then
        return
    end

    worldObject:sendObjectChange(IsoObjectChange.CONTAINERS)
end

local function refreshWorldObjectAfterCapacityChange(worldObject)
    local square = worldObject and worldObject:getSquare()
    if square then
        square:RecalcProperties()
        square:RecalcAllWithNeighbours(true)
    end

    if worldObject then
        worldObject:transmitUpdatedSprite()
    end
end

CCTieredStorage.refreshWorldObjectAfterCapacityChange = refreshWorldObjectAfterCapacityChange

local function getWorldObjectByPosition(x, y, z, index)
    local square = getCell() and getCell():getGridSquare(x, y, z)
    if not square then
        return
    end

    local objects = square:getObjects()
    if not objects or index < 0 or index >= objects:size() then
        return
    end

    return objects:get(index)
end

local function getWorldObjectContainers(worldObject)
    local containers = {}
    if not worldObject then
        return containers
    end

    local containerCount = worldObject:getContainerCount()
    if containerCount and containerCount > 0 then
        for i = 0, containerCount - 1 do
            local container = worldObject:getContainerByIndex(i)
            if container then
                table.insert(containers, container)
            end
        end
    end

    if #containers == 0 then
        local container = worldObject:getContainer()
        if container then
            table.insert(containers, container)
        end
    end

    return containers
end

local function getWorldObjectSpriteName(worldObject)
    if not worldObject then
        return
    end

    local sprite = worldObject:getSprite()
    if not sprite then
        return
    end

    return sprite:getName()
end

local function getSpriteDefByName(spriteName)
    if not spriteName then
        return
    end

    return spriteDefs.spriteNames[spriteName]
end

local function getSpriteContainerCapacity(spriteName)
    local sprite = spriteName and getSprite(spriteName)
    local props = sprite and sprite:getProperties()
    if not props or not props:has("ContainerCapacity") then
        return
    end

    local capacity = tonumber(props:get("ContainerCapacity"))
    if capacity and capacity > 0 then
        return math.floor(capacity)
    end

end

local function getSpriteDef(worldObject)
    if not worldObject then
        return
    end

    local containers = getWorldObjectContainers(worldObject)
    if #containers == 0 then
        return
    end

    return getSpriteDefByName(getWorldObjectSpriteName(worldObject))
end

local function getBaseCapacity(worldObject)
    if not worldObject then
        return
    end

    local baseCapacity = getSpriteContainerCapacity(getWorldObjectSpriteName(worldObject))
    if baseCapacity then
        return baseCapacity
    end

    local containers = getWorldObjectContainers(worldObject)
    return containers[1] and tonumber(containers[1]:getCapacity())
end

function CCTieredStorage.canUpgradeWorldObject(worldObject)
    return getSpriteDef(worldObject) ~= nil
end

function CCTieredStorage.getStorageKitType(worldObject)
    local spriteDef = getSpriteDef(worldObject)
    if not spriteDef or not spriteDef.kitType then
        error("Missing kitType for sprite: " .. tostring(getWorldObjectSpriteName(worldObject)))
    end

    return spriteDef.kitType
end

local function getDefinedSizeClass(worldObject)
    local spriteDef = getSpriteDef(worldObject)
    return spriteDef.sizeClass
end

function CCTieredStorage.getStorageSizeClass(worldObject)
    if SandboxVars
        and SandboxVars.CustomizableRecipes
        and SandboxVars.CustomizableRecipes.CContainersEnabled == true
        and SandboxVars.CustomizableRecipes.CContainersDisableSizeClasses == true then
        return "large"
    end

    return getDefinedSizeClass(worldObject)
end

local function getTargetCapacity(worldObject, targetTier)
    if not worldObject or not targetTier then
        return nil, nil, nil
    end

    local sizeClass = CCTieredStorage.getStorageSizeClass(worldObject)
    local tierCapacity = tierCapacities[sizeClass][targetTier]
    if not tierCapacity then
        return nil, sizeClass, nil
    end

    local baseCapacity = getBaseCapacity(worldObject)
    if baseCapacity then
        return math.max(tierCapacity, baseCapacity), sizeClass, baseCapacity
    end

    return tierCapacity, sizeClass, nil
end

function CCTieredStorage.getMoveableItemStorageCapacity(item)
    if not item or not instanceof(item, "Moveable") then
        return
    end

    local itemData = item:getModData()
    local capacity = itemData and itemData[STORAGE_CAPACITY_KEY]
    if not capacity and itemData and type(itemData.modData) == "table" then
        capacity = itemData.modData[STORAGE_CAPACITY_KEY]
    end

    capacity = tonumber(capacity)
    if capacity and capacity > 0 then
        return math.floor(capacity)
    end

    return getSpriteContainerCapacity(item:getWorldSprite())
end

function CCTieredStorage.getMoveableItemStorageTier(item)
    if not item or not instanceof(item, "Moveable") then
        return
    end

    local itemData = item:getModData()
    local tier = itemData and itemData[STORAGE_TIER_KEY]
    if not tier and itemData and type(itemData.modData) == "table" then
        tier = itemData.modData[STORAGE_TIER_KEY]
    end

    tier = tonumber(tier)
    if tier and tier >= 1 then
        return math.floor(tier)
    end

end

local function getBaseMoveableName(name)
    if type(name) ~= "string" then
        return name
    end

    return name:gsub("%s%-%sTier%s%d+$", "")
end

local function applyMoveableTierDisplayName(item, tier, playerObj)
    if not item or not tier or type(item.setName) ~= "function" then
        return
    end

    local currentName = item:getName(playerObj)
    local baseName = getBaseMoveableName(currentName)
    if not baseName or baseName == "" then
        return
    end

    item:setName(baseName .. " - Tier " .. tostring(tier))
end

function CCTieredStorage.copyStorageDataToMoveableItem(item, worldObject)
    if not item or not worldObject then
        return false
    end

    local objectData = worldObject:getModData()
    local itemData = item:getModData()
    local changed = false

    local tier = objectData and tonumber(objectData[STORAGE_TIER_KEY])
    if not tier or tier < 1 then
        return changed
    end

    tier = math.floor(tier)
    itemData[STORAGE_TIER_KEY] = tier
    changed = true

    local capacity = objectData[STORAGE_CAPACITY_KEY]
    if capacity ~= nil then
        itemData[STORAGE_CAPACITY_KEY] = capacity
        changed = true
    end

    applyMoveableTierDisplayName(item, tier)

    return changed
end

function CCTieredStorage.getMoveableTierDisplayName(item, playerObj)
    if not item then
        return
    end

    local name = item:getName(playerObj)
    local baseName = getBaseMoveableName(name)
    local tier = CCTieredStorage.getMoveableItemStorageTier(item)
    if not tier then
        return name
    end

    if string.find(name, "%s%-%sTier%s%d+$") then
        return name
    end

    return (baseName or name) .. " - Tier " .. tostring(tier)
end

function CCTieredStorage.applyCapacityToWorldObject(worldObject, targetTier, targetCapacity, shouldSync)
    if not worldObject then
        return false
    end

    local isStoredApply = not targetTier
    if isStoredApply then
        local modData = worldObject:getModData()
        targetTier = modData and tonumber(modData[STORAGE_TIER_KEY]) or nil
    end

    if not targetTier then
        return false
    end

    if not isStoredApply and targetTier > getMaxAllowedTier() then
        return false
    end

    if not CCTieredStorage.canUpgradeWorldObject(worldObject) then
        return false
    end

    local containers = getWorldObjectContainers(worldObject)
    if #containers == 0 then
        return false
    end

    targetCapacity = getTargetCapacity(worldObject, targetTier)
    if not targetCapacity then
        return false
    end

    local changed = false
    for _, container in ipairs(containers) do
        if container:getCapacity() ~= targetCapacity then
            container:setCapacity(targetCapacity)
            changed = true
        end

        container:setDrawDirty(true)
    end

    local modData = worldObject:getModData()
    modData[STORAGE_TIER_KEY] = targetTier
    modData[STORAGE_CAPACITY_KEY] = targetCapacity

    if isServer() or not isClient() then
        worldObject:transmitModData()
    end

    if changed and shouldSync ~= false then
        syncWorldObjectContainer(worldObject)
    end

    return true
end

function CCTieredStorage.requestServerCapacityApply(playerObj, worldObject, targetTier, targetCapacity, kitItemName)
    if not isClient() or not playerObj or not worldObject or not targetTier or not targetCapacity then
        return false
    end

    local square = worldObject:getSquare()
    local objectIndex = worldObject:getObjectIndex()
    if not square or objectIndex < 0 then
        return false
    end

    sendClientCommand(playerObj, "CCTieredStorage", "ApplyCapacity", {
        x = square:getX(),
        y = square:getY(),
        z = square:getZ(),
        index = objectIndex,
        targetTier = targetTier,
        targetCapacity = targetCapacity,
        kitItemName = kitItemName
    })

    return true
end

local function getCurrentTier(worldObject)
    local modData = worldObject and worldObject:getModData()
    if modData and modData[STORAGE_TIER_KEY] ~= nil then
        local tier = tonumber(modData[STORAGE_TIER_KEY])
        if tier and tier >= 1 then
            return math.floor(tier)
        end
    end

    local containerInfo = containerMapping[getWorldObjectSpriteName(worldObject)]
    if containerInfo and containerInfo.tier then
        return math.floor(containerInfo.tier)
    end

    return 0
end

function CCTieredStorage.getWorldObjectStorageTier(worldObject)
    return getCurrentTier(worldObject)
end

function CCTieredStorage.returnUpgradeKit(playerObj, kitType, tier)
    if not playerObj or not kitType or not tier or tier < 1 then
        return false
    end

    local inventory = playerObj:getInventory()
    if not inventory then
        return false
    end

    local item = inventory:AddItem(getUpgradeKitItemName(kitType, tier))
    if not item then
        return false
    end

    if isServer() then
        sendAddItemToContainer(inventory, item)
    end

    return true
end

local function applyCapacityToLoadedSquares()
    local cell = getCell()
    if not cell then
        return
    end

    local visitedSquares = {}
    local players

    if isServer() then
        players = getOnlinePlayers()
    else
        local playerObj = getPlayer()
        if playerObj then
            players = { playerObj }
        end
    end

    if not players then
        return
    end

    local playerCount = isServer() and players:size() or #players
    for playerIndex = 1, playerCount do
        local playerObj = isServer() and players:get(playerIndex - 1) or players[playerIndex]
        if playerObj then
            local chunkMap = cell:getChunkMap(playerObj:getPlayerNum())
            if chunkMap and not chunkMap.ignore then
                for z = -32, 31 do
                    for y = chunkMap:getWorldYMinTiles(), chunkMap:getWorldYMaxTiles() do
                        for x = chunkMap:getWorldXMinTiles(), chunkMap:getWorldXMaxTiles() do
                            local square = cell:getGridSquare(x, y, z)
                            if square and not visitedSquares[square] then
                                visitedSquares[square] = true
                                local objects = square:getObjects()
                                if objects then
                                    for i = 0, objects:size() - 1 do
                                        local worldObject = objects:get(i)
                                        CCTieredStorage.applyCapacityToWorldObject(worldObject)
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end
end

if isServer() then
    local function isPlayerCloseEnough(player, worldObject)
        local square = worldObject and worldObject:getSquare()
        if not player or not square then
            return false
        end

        return math.abs(player:getX() - square:getX()) <= 2
            and math.abs(player:getY() - square:getY()) <= 2
            and math.abs(player:getZ() - square:getZ()) <= 1
    end

    local function consumeUpgradeKit(player, expectedKitItemName, requestedKitItemName)
        if not player or not expectedKitItemName then
            return false
        end

        if requestedKitItemName and requestedKitItemName ~= expectedKitItemName then
            return false
        end

        local inv = player:getInventory()
        if not inv then
            return false
        end

        local upgradeKit = inv:getFirstTypeRecurse(expectedKitItemName)
        if not upgradeKit then
            return false
        end

        local kitContainer = upgradeKit:getContainer()
        if not kitContainer then
            return false
        end

        kitContainer:Remove(upgradeKit)
        sendRemoveItemFromContainer(kitContainer, upgradeKit)
        kitContainer:setDrawDirty(true)

        return true
    end

    local function canServerApplyUpgrade(player, worldObject, args)
        local targetTier = tonumber(args.targetTier)
        local targetCapacity = tonumber(args.targetCapacity)
        if not targetTier or not targetCapacity then
            return false
        end

        local expectedCapacity = getTargetCapacity(worldObject, targetTier)
        if targetTier > getMaxAllowedTier() or targetCapacity ~= expectedCapacity then
            return false
        end

        if not isPlayerCloseEnough(player, worldObject) or not CCTieredStorage.canUpgradeWorldObject(worldObject) then
            return false
        end

        local currentTier = getCurrentTier(worldObject)
        if targetTier <= currentTier then
            return false
        end

        if not shouldAllowTierSkipping() and targetTier ~= currentTier + 1 then
            return false
        end

        local containers = getWorldObjectContainers(worldObject)
        local currentCapacity = containers[1] and tonumber(containers[1]:getCapacity()) or 0
        if targetCapacity <= currentCapacity then
            return false
        end

        local kitType = CCTieredStorage.getStorageKitType(worldObject)
        local expectedKitItemName = getUpgradeKitItemName(kitType, targetTier)
        if not consumeUpgradeKit(player, expectedKitItemName, args.kitItemName) then
            return false
        end

        if shouldRecoverInstalledKits() and currentTier >= 1 then
            CCTieredStorage.returnUpgradeKit(player, kitType, currentTier)
        end

        return targetTier, targetCapacity
    end

    Events.OnClientCommand.Add(function(module, command, player, args)
        if module ~= "CCTieredStorage" or not args then
            return
        end

        local worldObject = getWorldObjectByPosition(args.x, args.y, args.z, args.index)
        if not worldObject then
            return
        end

        if command == "ApplyCapacity" then
            local targetTier, targetCapacity = canServerApplyUpgrade(player, worldObject, args)
            if targetTier and targetCapacity then
                CCTieredStorage.applyCapacityToWorldObject(worldObject, targetTier, targetCapacity, true)
                refreshWorldObjectAfterCapacityChange(worldObject)
            end
        end
    end)
end

local paintToColorMapping = {
    ["PaintRed"] = "red",
    ["PaintBlue"] = "blue", 
    ["PaintGreen"] = "green",
    ["PaintYellow"] = "yellow",
    ["PaintOrange"] = "orange",
    ["PaintPink"] = "pink",
    ["PaintPurple"] = "purple",
    ["PaintCyan"] = "cyan",
    ["PaintTurquoise"] = "turquoise",
    ["PaintLightBlue"] = "light_blue",
    ["PaintLightBrown"] = "light_brown",
    ["PaintBrown"] = "brown",
    ["PaintBlack"] = "black",
    ["PaintWhite"] = "white",
    ["PaintGrey"] = "grey"
}

local baseToPaintableMapping = {
    ["crate"] = {
        "red_crate", "blue_crate", "green_crate", "yellow_crate", "orange_crate", 
        "pink_crate", "purple_crate", "cyan_crate", "turquoise_crate", "light_blue_crate",
        "light_brown_crate", "brown_crate", "black_crate", "white_crate", "grey_crate"
    },
    ["half_crate"] = {
        "red_half_crate", "blue_half_crate", "green_half_crate", "yellow_half_crate", "orange_half_crate",
        "pink_half_crate", "purple_half_crate", "cyan_half_crate", "turquoise_half_crate", "light_blue_half_crate",
        "light_brown_half_crate", "brown_half_crate", "black_half_crate", "white_half_crate", "grey_half_crate"
    },
    ["military_crate"] = {
        "red_military_crate", "blue_military_crate", "green_military_crate", "yellow_military_crate", "orange_military_crate",
        "pink_military_crate", "purple_military_crate", "cyan_military_crate", "turquoise_military_crate", "light_blue_military_crate",
        "light_brown_military_crate", "brown_military_crate", "black_military_crate", "white_military_crate", "grey_military_crate"
    }
}

local paintableSizeClasses = {
    crate = "medium",
    half_crate = "small",
    military_crate = "medium"
}

local function registerPaintableGroup(containerType, sizeClass)
    local typeData = containerTypeDef[containerType]
    if not typeData or not typeData.sprites then
        return
    end

    local function registerSprite(spriteName)
        if not spriteName then
            return
        end

        spriteDefs.spriteNames[spriteName] = {
            kitType = typeData.kitType,
            sizeClass = sizeClass
        }
    end

    for _, spriteData in pairs(typeData.sprites) do
        if type(spriteData) == "table" then
            for _, spriteName in ipairs(spriteData) do
                registerSprite(spriteName)
            end
        else
            registerSprite(spriteData)
        end
    end
end

for baseContainerType, paintedGroups in pairs(baseToPaintableMapping) do
    local sizeClass = paintableSizeClasses[baseContainerType]
    if sizeClass then
        registerPaintableGroup(baseContainerType, sizeClass)
        for _, paintedContainerType in ipairs(paintedGroups) do
            registerPaintableGroup(paintedContainerType, sizeClass)
        end
    end
end

local function findMenuOptionByName(menu, optionName)
    if not menu or not menu.options then
        return nil
    end

    for _, option in ipairs(menu.options) do
        if option.name == optionName then
            return option
        end
    end
end

local function addUpgradeContextOptions(player, context, playerObj, worldObject, maxAllowedTier, containerOptionsMenu)
    if not CCTieredStorage.canUpgradeWorldObject(worldObject) then
        return false
    end

    local containers = getWorldObjectContainers(worldObject)
    local currentCapacity = containers[1] and tonumber(containers[1]:getCapacity()) or 0
    local currentTier = getCurrentTier(worldObject)
    local kitType = CCTieredStorage.getStorageKitType(worldObject)
    local allowTierSkipping = shouldAllowTierSkipping()
    local upgradeLabel = getText("IGUI_CC_Upgrade")
    local parentMenu = containerOptionsMenu
    local upgradeOption = findMenuOptionByName(parentMenu, upgradeLabel)
    local subMenu
    local hasOptions = false

    local function getOrCreateUpgradeMenu()
        if upgradeOption and subMenu then
            return upgradeOption, subMenu
        end

        local firstOption = parentMenu.options and parentMenu.options[1] and parentMenu.options[1].name or nil

        if firstOption then
            upgradeOption = parentMenu:insertOptionBefore(firstOption, upgradeLabel, playerObj, nil)
        else
            upgradeOption = parentMenu:addOption(upgradeLabel, playerObj, nil)
        end

        subMenu = ISContextMenu:getNew(parentMenu)
        parentMenu:addSubMenu(upgradeOption, subMenu)
        return upgradeOption, subMenu
    end

    for targetTier = 1, maxAllowedTier do
        local targetCapacity = getTargetCapacity(worldObject, targetTier)
        local kitItemName = getUpgradeKitItemName(kitType, targetTier)
        local hasKit = playerObj:getInventory():getFirstTypeRecurse(kitItemName) ~= nil

        if targetCapacity
            and targetCapacity > currentCapacity
            and (allowTierSkipping or targetTier == currentTier + 1) then
            if not hasOptions then
                getOrCreateUpgradeMenu()
                hasOptions = true
            end

            if hasKit then
                local optionText = "Tier " .. targetTier

                subMenu:addOption(optionText, playerObj, function()
                    if luautils.walkAdj(playerObj, worldObject:getSquare()) then
                        ISTimedActionQueue.add(
                            ISUpgradeContainer:new(
                                playerObj,
                                worldObject,
                                kitItemName,
                                targetTier,
                                targetCapacity
                            )
                        )
                    end
                end)
            else
                local optionText = "Tier " .. targetTier .. " (Locked)"
                local option = subMenu:addOption(optionText, playerObj, function() end)
                option.notAvailable = true

                local tooltip = ISInventoryPaneContextMenu.addToolTip()
                option.toolTip = tooltip

                if not hasKit then
                    tooltip.description = "Requires: " .. kitType .. " Upgrade Kit Tier " .. targetTier
                end
            end
        end
    end

    return hasOptions
end

function CCTieredStorage.addUpgradeOptionsToContainerMenu(player, context, playerObj, worldObject, containerOptionsMenu)
    if not SandboxVars
        or not SandboxVars.CustomizableRecipes
        or SandboxVars.CustomizableRecipes.CContainersEnabled ~= true
        or not containerOptionsMenu then
        return false
    end

    return addUpgradeContextOptions(player, context, playerObj, worldObject, getMaxAllowedTier(), containerOptionsMenu)
end

local AVAILABLE_PAINT_COLORS = {
    {name = "Red", paintType = "PaintRed"},
    {name = "Blue", paintType = "PaintBlue"},
    {name = "Green", paintType = "PaintGreen"},
    {name = "Yellow", paintType = "PaintYellow"},
    {name = "Orange", paintType = "PaintOrange"},
    {name = "Pink", paintType = "PaintPink"},
    {name = "Purple", paintType = "PaintPurple"},
    {name = "Cyan", paintType = "PaintCyan"},
    {name = "Turquoise", paintType = "PaintTurquoise"},
    {name = "Light Blue", paintType = "PaintLightBlue"},
    {name = "Light Brown", paintType = "PaintLightBrown"},
    {name = "Brown", paintType = "PaintBrown"},
    {name = "Black", paintType = "PaintBlack"},
    {name = "White", paintType = "PaintWhite"},
    {name = "Grey", paintType = "PaintGrey"}
}

local function getBaseTypeFromContainer(containerType)
    if containerType == "crate" then
        return "crate"
    elseif containerType:find("_crate$") and not containerType:find("half") and not containerType:find("military") then
        return "crate"
    elseif containerType:find("half_crate$") then
        return "half_crate" 
    elseif containerType:find("military_crate$") then
        return "military_crate"
    end
end

local function isPaintable(containerType)
    local baseType = getBaseTypeFromContainer(containerType)
    return baseType ~= nil and baseToPaintableMapping[baseType] ~= nil
end

local function getPaintedSprite(currentSpriteName, paintType)
    local currentInfo = containerMapping[currentSpriteName]
    if not currentInfo then return end
    
    local baseType = getBaseTypeFromContainer(currentInfo.group)
    if not baseType then return end
    
    local colorName = paintToColorMapping[paintType]
    if not colorName then return end
    
    local targetContainerType = colorName .. "_" .. baseType
    
    if containerTypeDef[targetContainerType] then
        local currentGroup = containerTypeDef[currentInfo.group]
        local targetGroup = containerTypeDef[targetContainerType]
        local currentTier = currentInfo.tier
        local currentSpriteData = currentGroup.sprites[currentTier]
        local targetSpriteData = targetGroup.sprites[currentTier]
        
        if type(currentSpriteData) == "table" and type(targetSpriteData) == "table" then
            for i, spriteName in ipairs(currentSpriteData) do
                if spriteName == currentSpriteName then
                    return targetSpriteData[i]
                end
            end
            return targetSpriteData[1]
        elseif type(targetSpriteData) == "table" then
            return targetSpriteData[1]
        else
            return targetSpriteData
        end
    end
    
end

if isServer() then
    local function isPlayerCloseEnoughToPaint(player, worldObject)
        local square = worldObject and worldObject:getSquare()
        if not player or not square then
            return false
        end

        return math.abs(player:getX() - square:getX()) <= 2
            and math.abs(player:getY() - square:getY()) <= 2
            and math.abs(player:getZ() - square:getZ()) <= 1
    end

    Events.OnClientCommand.Add(function(module, command, player, args)
        if module ~= "CCTieredStorage"
            or command ~= "PaintContainer"
            or not player
            or type(args) ~= "table"
            or type(args.x) ~= "number"
            or type(args.y) ~= "number"
            or type(args.z) ~= "number"
            or type(args.index) ~= "number"
            or type(args.paintType) ~= "string" then
            return
        end

        if not SandboxVars
            or not SandboxVars.CustomizableRecipes
            or SandboxVars.CustomizableRecipes.CContainersEnabled ~= true
            or not paintToColorMapping[args.paintType] then
            return
        end

        local worldObject = getWorldObjectByPosition(args.x, args.y, args.z, args.index)
        if not worldObject or not isPlayerCloseEnoughToPaint(player, worldObject) then
            return
        end

        local currentSprite = worldObject:getSprite()
        local currentSpriteName = currentSprite and currentSprite:getName()
        local currentInfo = currentSpriteName and containerMapping[currentSpriteName]
        if not currentInfo or not isPaintable(currentInfo.group) then
            return
        end

        local targetSpriteName = getPaintedSprite(currentSpriteName, args.paintType)
        if not targetSpriteName
            or not containerMapping[targetSpriteName]
            or targetSpriteName == currentSpriteName then
            return
        end

        local inventory = player:getInventory()
        if not inventory or not inventory:getFirstTagRecurse(ItemTag.PAINTBRUSH) then
            return
        end

        local paintCan = inventory:getFirstTypeRecurse(args.paintType)
        if not paintCan or paintCan:getCurrentUses() <= 0 then
            return
        end

        local paintContainer = paintCan:getContainer()
        if not paintContainer then
            return
        end

        paintCan:UseAndSync()
        paintContainer:setDrawDirty(true)
        CCApplyPaintedContainerSprite(worldObject, targetSpriteName)
    end)
end

local function checkPaintRequirements(player, paintType)
    local playerObj = getSpecificPlayer(player)
    local inv = playerObj:getInventory()
    
    local hasPaintbrush = inv:getFirstTagRecurse(ItemTag.PAINTBRUSH) ~= nil
    local paintCan = inv:getFirstTypeRecurse(paintType)
    local hasPaint = paintCan ~= nil and paintCan:getCurrentUses() > 0
    
    return hasPaintbrush, hasPaint
end

local function addPaintContextOptions(player, context, playerObj, worldObject, containerOptionsMenu)
    local sprite = worldObject and worldObject:getSprite()
    local spriteName = sprite and sprite:getName()
    local containerInfo = spriteName and containerMapping[spriteName]
    if not containerInfo or not isPaintable(containerInfo.group) then
        return false
    end

    local parentMenu = containerOptionsMenu
    local paintOption = findMenuOptionByName(parentMenu, "Paint")
    local subMenu
    local hasOptions = false

    local function getOrCreatePaintMenu()
        if paintOption and subMenu then
            return paintOption, subMenu
        end

        local firstOption = parentMenu.options and parentMenu.options[1] and parentMenu.options[1].name or nil

        if firstOption then
            paintOption = parentMenu:insertOptionBefore(firstOption, "Paint", playerObj, nil)
        else
            paintOption = parentMenu:addOption("Paint", playerObj, nil)
        end

        subMenu = ISContextMenu:getNew(parentMenu)
        parentMenu:addSubMenu(paintOption, subMenu)
        return paintOption, subMenu
    end

    for _, color in ipairs(AVAILABLE_PAINT_COLORS) do
        local targetSprite = getPaintedSprite(spriteName, color.paintType)

        if targetSprite and containerMapping[targetSprite] and targetSprite ~= spriteName then
            if not hasOptions then
                getOrCreatePaintMenu()
                hasOptions = true
            end

            local hasPaintbrush, hasPaint = checkPaintRequirements(player, color.paintType)

            if hasPaintbrush and hasPaint then
                subMenu:addOption(color.name, playerObj, function()
                    if luautils.walkAdj(playerObj, worldObject:getSquare()) then
                        ISTimedActionQueue.add(
                            ISPaintContainer:new(
                                playerObj,
                                worldObject,
                                color.paintType,
                                targetSprite
                            )
                        )
                    end
                end)
            else
                local optionText = color.name .. " (Locked)"
                local option = subMenu:addOption(optionText, playerObj, function() end)
                option.notAvailable = true

                local tooltip = ISInventoryPaneContextMenu.addToolTip()
                option.toolTip = tooltip

                local missingRequirements = {}
                if not hasPaintbrush then
                    table.insert(missingRequirements, "Paintbrush")
                end
                if not hasPaint then
                    table.insert(missingRequirements, color.name .. " Paint")
                end

                tooltip.description = "Requires: " .. table.concat(missingRequirements, ", ")
            end
        end
    end

    return hasOptions
end

function CCTieredStorage.addPaintOptionsToContainerMenu(player, context, playerObj, worldObject, containerOptionsMenu)
    if not SandboxVars
        or not SandboxVars.CustomizableRecipes
        or SandboxVars.CustomizableRecipes.CContainersEnabled ~= true
        or not containerOptionsMenu then
        return false
    end

    return addPaintContextOptions(player, context, playerObj, worldObject, containerOptionsMenu)
end

function RecipeDetectionCContainer()
    if isServer() then
        return
    end

    if not daneLibrary or not daneLibrary.Recipes then
        return
    end

    local upgradeKitTypes = { "Carpentry", "Metalworking", "Electrical" }
    local upgradeKitTiers = { 1, 2, 3, 4, 5, 6, 7, 8 }

    local allRecipeNames = {}
    local oldContainerRecipeNames = {}
    
    for containerType, typeData in pairs(containerTypeDef) do
        for tier = 1, 8 do
            table.insert(oldContainerRecipeNames, "Craft " .. typeData.recipeName .. " Tier " .. tier)
        end
    end
    
    for _, kitType in ipairs(upgradeKitTypes) do
        for _, tier in ipairs(upgradeKitTiers) do
            local recipeName = "Craft " .. kitType .. " Upgrade Kit Tier " .. tier
            table.insert(allRecipeNames, recipeName)
        end
    end

    for _, recipeName in ipairs(oldContainerRecipeNames) do
        daneLibrary.Recipes.hide(recipeName)
    end

    local allowedRecipeNames = {}
    if SandboxVars
        and SandboxVars.CustomizableRecipes
        and SandboxVars.CustomizableRecipes.CContainersEnabled == true then
        local maxAllowedTier = getMaxAllowedTier()

        for _, kitType in ipairs(upgradeKitTypes) do
            for _, tier in ipairs(upgradeKitTiers) do
                if tier <= maxAllowedTier then
                    local recipeName = "Craft " .. kitType .. " Upgrade Kit Tier " .. tier
                    allowedRecipeNames[recipeName] = true
                end
            end
        end
    end

    local recipesToRemove = {}
    for _, recipeName in ipairs(allRecipeNames) do
        if not allowedRecipeNames[recipeName] then
            table.insert(recipesToRemove, recipeName)
        end
    end

    for _, recipeName in ipairs(recipesToRemove) do
        daneLibrary.Recipes.hide(recipeName)
    end
end

Events.OnGameStart.Add(applyCapacityToLoadedSquares)
Events.OnObjectAdded.Add(CCTieredStorage.applyCapacityToWorldObject)
Events.OnLoad.Add(applyCapacityToLoadedSquares)

ISMoveableSpriteProps.CCOriginalPickUpMoveableInternal = ISMoveableSpriteProps.pickUpMoveableInternal

function ISMoveableSpriteProps:pickUpMoveableInternal(character, square, worldObject, sprInstance, spriteName, createItem, rotating)
    local originalInstanceItem = self.instanceItem
    self.instanceItem = function(moveableProps, instanceSpriteName)
        local item = originalInstanceItem(moveableProps, instanceSpriteName)
        CCTieredStorage.copyStorageDataToMoveableItem(item, worldObject)
        return item
    end

    local item = self:CCOriginalPickUpMoveableInternal(character, square, worldObject, sprInstance, spriteName, createItem, rotating)
    self.instanceItem = originalInstanceItem
    CCTieredStorage.copyStorageDataToMoveableItem(item, worldObject)
    return item
end

if not isServer() then
    require "ISUI/ISInventoryPane"

    local function escapePattern(text)
        return (text:gsub("([^%w])", "%%%1"))
    end

    local function replaceNameText(text, baseName, displayName)
        if not baseName or not displayName or baseName == displayName then
            return text
        end

        if text == baseName then
            return displayName
        end

        local countSuffix = text:match("^" .. escapePattern(baseName) .. "( %(%d+%))$")
        if countSuffix then
            return displayName .. countSuffix
        end

        return text
    end

    local function getInventoryRowEntry(pane, y)
        if not pane.items or not pane.itemHgt or pane.itemHgt <= 0 then
            return
        end

        local textDY = ((pane.itemHgt or 0) - (pane.fontHgt or 0)) / 2
        local row = math.floor((y - (pane.headerHgt or 0) - textDY) / pane.itemHgt) + 1
        if row < 1 then
            return
        end

        return pane.items[row]
    end

    local function getRowItem(entry)
        if type(entry) == "table" and entry.items then
            return entry.items[1]
        end

        return entry
    end

    if ISInventoryPane and not ISInventoryPane.CCOriginalDrawText then
        ISInventoryPane.CCOriginalDrawText = ISInventoryPane.drawText or ISUIElement.drawText

        function ISInventoryPane:drawText(text, x, y, r, g, b, a, font)
            local output = text

            if type(text) == "string" and x and y and self.column2 and self.column3 then
                local inNameColumn = x >= self.column2 and x < self.column3
                if inNameColumn then
                    local item = getRowItem(getInventoryRowEntry(self, y))
                    if item and instanceof(item, "Moveable") then
                        local playerObj = getSpecificPlayer(self.player)
                        local baseName = item:getName(playerObj)
                        local displayName = CCTieredStorage.getMoveableTierDisplayName(item, playerObj)
                        output = replaceNameText(text, baseName, displayName)
                    end
                end
            end

            return ISInventoryPane.CCOriginalDrawText(self, output, x, y, r, g, b, a, font)
        end
    end

    Events.OnGameStart.Add(RecipeDetectionCContainer)
    Events.OnLoad.Add(RecipeDetectionCContainer)
    Events.OnCreatePlayer.Add(RecipeDetectionCContainer)
end
