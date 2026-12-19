local CCRandomInstance = newrandom()

local function CCGetBaseWeightReduction(container, basePreset)
    if basePreset == 1 then
        return container.WeightReduction
    elseif basePreset == 3 then
        return container.WeightReductionB
    end

    return container.WeightReductionWB
end

local function CCGetBaseCapacity(container, basePreset)
    if basePreset == 1 then
        return container.Capacity
    elseif basePreset == 3 then
        return container.CapacityB
    end

    return container.CapacityWB
end

local function CCGetRandomRange(minimum, maximum)
    local minValue = tonumber(minimum) or 0
    local maxValue = tonumber(maximum) or minValue

    if maxValue <= minValue then
        return minValue
    end

    return CCRandomInstance:random(minValue, maxValue)
end

local function CCIsEnabled(value)
    return value == true
end

local function CCNormalizeBasePreset(value, fallback)
    local preset = tonumber(value) or fallback or 1
    preset = preset - preset % 1
    if preset < 1 or preset > 3 then
        return fallback or 1
    end

    return preset
end

local function CCGetTunedCapacityBase(container, vars, basePreset)
    local value = CCGetBaseCapacity(container, basePreset)

    if CCIsEnabled(vars.CapacityPercentageEnabled) then
        value = value * vars.CapacityPercentage
    end

    return value
end

local function CCGetTunedWeightReductionBase(container, vars, basePreset)
    local value = CCGetBaseWeightReduction(container, basePreset)

    if CCIsEnabled(vars.WeightReductionPercentageEnabled) then
        value = value * vars.WeightReductionPercentage
    end

    return value
end

local function CCApplyWeightReductionTuning(container, vars, basePreset)
    local value = CCGetTunedWeightReductionBase(container, vars, basePreset)

    if CCIsEnabled(vars.WeightReductionStaticEnabled) then
        return vars.WeightReductionStatic
    end

    if CCIsEnabled(vars.WeightReductionRandomizedEnabled) then
        return CCGetRandomRange(vars.WeightReductionRandomizedMin, vars.WeightReductionRandomizedMax)
    end

    if CCIsEnabled(vars.WeightReductionRandomIncreaseEnabled) then
        local increasePreset = CCNormalizeBasePreset(vars.WeightReductionRandomIncreaseBaseline, basePreset)
        value = value + (CCGetTunedWeightReductionBase(container, vars, increasePreset) - CCGetTunedWeightReductionBase(container, vars, basePreset))
        value = value + CCGetRandomRange(vars.WeightReductionRandomIncreaseMin, vars.WeightReductionRandomIncreaseMax)
    end

    return value
end

local function CCApplyCapacityTuning(container, vars, basePreset)
    local value = CCGetTunedCapacityBase(container, vars, basePreset)

    if CCIsEnabled(vars.CapacityStaticSetEnabled) then
        return vars.CapacityStaticSet
    end

    if CCIsEnabled(vars.CapacityRandomizedEnabled) then
        return CCGetRandomRange(vars.CapacityRandomizedMin, vars.CapacityRandomizedMax)
    end

    if CCIsEnabled(vars.CapacityStaticIncreaseEnabled) then
        local increasePreset = CCNormalizeBasePreset(vars.CapacityStaticIncreaseBaseline, basePreset)
        value = value + (CCGetTunedCapacityBase(container, vars, increasePreset) - CCGetTunedCapacityBase(container, vars, basePreset))
        value = value + vars.CapacityStaticIncrease
    end

    if CCIsEnabled(vars.CapacityRandomIncreaseEnabled) then
        local increasePreset = CCNormalizeBasePreset(vars.CapacityRandomIncreaseBaseline, basePreset)
        value = value + (CCGetTunedCapacityBase(container, vars, increasePreset) - CCGetTunedCapacityBase(container, vars, basePreset))
        value = value + CCGetRandomRange(vars.CapacityRandomIncreaseMin, vars.CapacityRandomIncreaseMax)
    end

    return value
end

local function CCGetBaseMaxItemSize(container)
    return CCGetRegisteredMaxItemSize(container.ItemName)
end

local function CCApplyMaxItemSizeTuning(container, mode)
    local vars = SandboxVars.CustomizableContainers

    if CCIsEnabled(vars.MaxItemSizeStaticSetEnabled) then
        return vars.MaxItemSizeStaticSet
    end

    local value = CCGetBaseMaxItemSize(container)

    if value == nil then
        return nil
    end

    local hasCustomModifier = false

    if CCIsEnabled(vars.MaxItemSizePercentageEnabled) then
        value = value * vars.MaxItemSizePercentage
        hasCustomModifier = true
    end

    if CCIsEnabled(vars.MaxItemSizeStaticIncreaseEnabled) then
        value = value + vars.MaxItemSizeStaticIncrease
        hasCustomModifier = true
    end

    if hasCustomModifier then
        return value > 0 and value or 0
    end

    if mode == 2 then
        return 0
    end

    return value
end

local CCRunSpeedModifierBases = {}

local function CCGetBaseRunSpeedModifier(container)
    local itemName = container.ItemName
    local cachedValue = CCRunSpeedModifierBases[itemName]

    if cachedValue ~= nil then
        return cachedValue
    end

    local scriptItem = ScriptManager.instance:getItem(itemName)
    local value = scriptItem and tonumber(scriptItem.runSpeedModifier) or 1
    CCRunSpeedModifierBases[itemName] = value
    return value
end

function CCApplyRunSpeedModifierTuning(container, vars, preset)
    local value = CCGetBaseRunSpeedModifier(container)
    local penaltyMultiplier = ({ 1, 0.75, 0.5, 0.25, 0 })[preset] or 1
    value = 1 - ((1 - value) * penaltyMultiplier)

    if CCIsEnabled(vars.RunSpeedModifierStaticSetEnabled) then
        return vars.RunSpeedModifierStaticSet
    end

    if CCIsEnabled(vars.RunSpeedModifierPercentageEnabled) then
        value = 1 - ((1 - value) * vars.RunSpeedModifierPercentage)
    end

    if CCIsEnabled(vars.RunSpeedModifierStaticIncreaseEnabled) then
        value = value + vars.RunSpeedModifierStaticIncrease
    end

    if value < 0 then
        return 0
    elseif value > 1 then
        return 1
    end

    return value
end

CCWeightReduction = {
        [1] = function(v) return CCApplyWeightReductionTuning(v, SandboxVars.CustomizableBackpacks, 1) end,
        [2] = function(v) return CCApplyWeightReductionTuning(v, SandboxVars.CustomizableBackpacks, 2) end,
        [3] = function(v) return CCApplyWeightReductionTuning(v, SandboxVars.CustomizableBackpacks, 3) end,
}

CCBagsWeightReduction = {
        [1] = function(v) return CCApplyWeightReductionTuning(v, SandboxVars.CustomizableBags, 1) end,
        [2] = function(v) return CCApplyWeightReductionTuning(v, SandboxVars.CustomizableBags, 2) end,
        [3] = function(v) return CCApplyWeightReductionTuning(v, SandboxVars.CustomizableBags, 3) end,
}

CCChestRigsWeightReduction = {
        [1] = function(v) return CCApplyWeightReductionTuning(v, SandboxVars.CustomizableChestRigs, 1) end,
        [2] = function(v) return CCApplyWeightReductionTuning(v, SandboxVars.CustomizableChestRigs, 2) end,
        [3] = function(v) return CCApplyWeightReductionTuning(v, SandboxVars.CustomizableChestRigs, 3) end,
}

CCFannyPacksWeightReduction = {
        [1] = function(v) return CCApplyWeightReductionTuning(v, SandboxVars.CustomizableFannyPacks, 1) end,
        [2] = function(v) return CCApplyWeightReductionTuning(v, SandboxVars.CustomizableFannyPacks, 2) end,
        [3] = function(v) return CCApplyWeightReductionTuning(v, SandboxVars.CustomizableFannyPacks, 3) end,
}

CCSatchelsWeightReduction = {
        [1] = function(v) return CCApplyWeightReductionTuning(v, SandboxVars.CustomizableSatchels, 1) end,
        [2] = function(v) return CCApplyWeightReductionTuning(v, SandboxVars.CustomizableSatchels, 2) end,
        [3] = function(v) return CCApplyWeightReductionTuning(v, SandboxVars.CustomizableSatchels, 3) end,
}

CContainersWeightReduction = {
        [1] = function(v) return CCApplyWeightReductionTuning(v, SandboxVars.CustomizableContainers, 1) end,
        [2] = function(v) return CCApplyWeightReductionTuning(v, SandboxVars.CustomizableContainers, 2) end,
        [3] = function(v) return CCApplyWeightReductionTuning(v, SandboxVars.CustomizableContainers, 3) end,
}

CCCapacities = {
        [1] = function(v) return CCApplyCapacityTuning(v, SandboxVars.CustomizableBackpacks, 1) end,
        [2] = function(v) return CCApplyCapacityTuning(v, SandboxVars.CustomizableBackpacks, 2) end,
        [3] = function(v) return CCApplyCapacityTuning(v, SandboxVars.CustomizableBackpacks, 3) end,
}

CCBagsCapacities = {
        [1] = function(v) return CCApplyCapacityTuning(v, SandboxVars.CustomizableBags, 1) end,
        [2] = function(v) return CCApplyCapacityTuning(v, SandboxVars.CustomizableBags, 2) end,
        [3] = function(v) return CCApplyCapacityTuning(v, SandboxVars.CustomizableBags, 3) end,
}

CCChestRigsCapacities = {
        [1] = function(v) return CCApplyCapacityTuning(v, SandboxVars.CustomizableChestRigs, 1) end,
        [2] = function(v) return CCApplyCapacityTuning(v, SandboxVars.CustomizableChestRigs, 2) end,
        [3] = function(v) return CCApplyCapacityTuning(v, SandboxVars.CustomizableChestRigs, 3) end,
}

CCFannyPacksCapacities = {
        [1] = function(v) return CCApplyCapacityTuning(v, SandboxVars.CustomizableFannyPacks, 1) end,
        [2] = function(v) return CCApplyCapacityTuning(v, SandboxVars.CustomizableFannyPacks, 2) end,
        [3] = function(v) return CCApplyCapacityTuning(v, SandboxVars.CustomizableFannyPacks, 3) end,
}

CCSatchelsCapacities = {
        [1] = function(v) return CCApplyCapacityTuning(v, SandboxVars.CustomizableSatchels, 1) end,
        [2] = function(v) return CCApplyCapacityTuning(v, SandboxVars.CustomizableSatchels, 2) end,
        [3] = function(v) return CCApplyCapacityTuning(v, SandboxVars.CustomizableSatchels, 3) end,
}

CContainersCapacities = {
        [1] = function(v) return CCApplyCapacityTuning(v, SandboxVars.CustomizableContainers, 1) end,
        [2] = function(v) return CCApplyCapacityTuning(v, SandboxVars.CustomizableContainers, 2) end,
        [3] = function(v) return CCApplyCapacityTuning(v, SandboxVars.CustomizableContainers, 3) end,
}

local function CCApplyWeightTuning(baseWeight, vars)
    if vars and vars.WeightPercentageEnabled == true then
        return baseWeight * vars.WeightPercentage
    end

    return baseWeight
end

CCWeight = {
        [1] = function(v) return CCApplyWeightTuning(v.Weight, SandboxVars.CustomizableBackpacks) end,
        [2] = function(v) return CCApplyWeightTuning(v.Weight * 0.75, SandboxVars.CustomizableBackpacks) end,
        [3] = function(v) return CCApplyWeightTuning(v.Weight * 0.50, SandboxVars.CustomizableBackpacks) end,
        [4] = function(v) return CCApplyWeightTuning(v.Weight * 0.25, SandboxVars.CustomizableBackpacks) end,
        [5] = function(v) return CCApplyWeightTuning(0, SandboxVars.CustomizableBackpacks) end,
        [6] = function(v) return v.Weight * SandboxVars.CustomizableBackpacks.WeightPercentage end,
}

CCBagsWeight = {
        [1] = function(v) return CCApplyWeightTuning(v.Weight, SandboxVars.CustomizableBags) end,
        [2] = function(v) return CCApplyWeightTuning(v.Weight * 0.75, SandboxVars.CustomizableBags) end,
        [3] = function(v) return CCApplyWeightTuning(v.Weight * 0.50, SandboxVars.CustomizableBags) end,
        [4] = function(v) return CCApplyWeightTuning(v.Weight * 0.25, SandboxVars.CustomizableBags) end,
        [5] = function(v) return CCApplyWeightTuning(0, SandboxVars.CustomizableBags) end,
        [6] = function(v) return v.Weight * SandboxVars.CustomizableBags.WeightPercentage end,
}

CCChestRigsWeight = {
        [1] = function(v) return CCApplyWeightTuning(v.Weight, SandboxVars.CustomizableChestRigs) end,
        [2] = function(v) return CCApplyWeightTuning(v.Weight * 0.75, SandboxVars.CustomizableChestRigs) end,
        [3] = function(v) return CCApplyWeightTuning(v.Weight * 0.50, SandboxVars.CustomizableChestRigs) end,
        [4] = function(v) return CCApplyWeightTuning(v.Weight * 0.25, SandboxVars.CustomizableChestRigs) end,
        [5] = function(v) return CCApplyWeightTuning(0, SandboxVars.CustomizableChestRigs) end,
        [6] = function(v) return v.Weight * SandboxVars.CustomizableChestRigs.WeightPercentage end,
}

CCFannyPacksWeight = {
        [1] = function(v) return CCApplyWeightTuning(v.Weight, SandboxVars.CustomizableFannyPacks) end,
        [2] = function(v) return CCApplyWeightTuning(v.Weight * 0.75, SandboxVars.CustomizableFannyPacks) end,
        [3] = function(v) return CCApplyWeightTuning(v.Weight * 0.50, SandboxVars.CustomizableFannyPacks) end,
        [4] = function(v) return CCApplyWeightTuning(v.Weight * 0.25, SandboxVars.CustomizableFannyPacks) end,
        [5] = function(v) return CCApplyWeightTuning(0, SandboxVars.CustomizableFannyPacks) end,
        [6] = function(v) return v.Weight * SandboxVars.CustomizableFannyPacks.WeightPercentage end,
}

CCSatchelsWeight = {
        [1] = function(v) return CCApplyWeightTuning(v.Weight, SandboxVars.CustomizableSatchels) end,
        [2] = function(v) return CCApplyWeightTuning(v.Weight * 0.75, SandboxVars.CustomizableSatchels) end,
        [3] = function(v) return CCApplyWeightTuning(v.Weight * 0.50, SandboxVars.CustomizableSatchels) end,
        [4] = function(v) return CCApplyWeightTuning(v.Weight * 0.25, SandboxVars.CustomizableSatchels) end,
        [5] = function(v) return CCApplyWeightTuning(0, SandboxVars.CustomizableSatchels) end,
        [6] = function(v) return v.Weight * SandboxVars.CustomizableSatchels.WeightPercentage end,
}

CContainersWeight = {
        [1] = function(v) return CCApplyWeightTuning(v.Weight, SandboxVars.CustomizableContainers) end,
        [2] = function(v) return CCApplyWeightTuning(v.Weight * 0.75, SandboxVars.CustomizableContainers) end,
        [3] = function(v) return CCApplyWeightTuning(v.Weight * 0.50, SandboxVars.CustomizableContainers) end,
        [4] = function(v) return CCApplyWeightTuning(v.Weight * 0.25, SandboxVars.CustomizableContainers) end,
        [5] = function(v) return CCApplyWeightTuning(0, SandboxVars.CustomizableContainers) end,
        [6] = function(v) return v.Weight * SandboxVars.CustomizableContainers.WeightPercentage end,
}

CCMaxItemSize = {
        [1] = function(v) return CCApplyMaxItemSizeTuning(v, 1) end,
        [2] = function(v) return CCApplyMaxItemSizeTuning(v, 2) end,
}

CCSatchelWearable = {
    [1] = { CanBeEquipped = "base:back" },  -- Off
    [2] = { CanBeEquipped = "base:fannypackback", BodyLocation = "ccbodylocation:CCsatchel" },  -- Fanny Pack Slot
    [3] = { CanBeEquipped = "ccbodylocation:CCsatchel", BodyLocation = "ccbodylocation:CCsatchel" } -- Satchel Slot
}

CCSatchelWearableTheyKnew = {
    [1] = { CanBeEquipped = "base:back" },  -- Off
    [2] = { CanBeEquipped = "base:fannypackback", BodyLocation = "base:back" },  -- Fanny Pack Slot
    [3] = { CanBeEquipped = "ccbodylocation:CCSatchel", BodyLocation = "ccbodylocation:CCsatchel" } -- Satchel Slot
}

CCSatchelWearableSTR = {
    [1] = { CanBeEquipped = "base:back" },  -- Off
    [2] = { CanBeEquipped = "base:fannypackback", BodyLocation = "ccbodylocation:CCsatchel" },  -- Fanny Pack Slot
    [3] = { CanBeEquipped = "ccbodylocation:CCSatchel", BodyLocation = "ccbodylocation:CCsatchel" } -- Satchel Slot
}

CCChestRigWearable = {
    [false] = { CanBeEquipped = "base:webbing", BodyLocation = "base:Webbing" },  -- Off
    [true] = { CanBeEquipped = "ccbodylocation:CCWebbing", BodyLocation = "ccbodylocation:CCwebbing" } -- Wearable with Satchel and Fannypack
}

CCShoulderLWearable = {
    [false] = { BodyLocation = "base:shoulderpadleft" },  -- Off
    [true] = { BodyLocation = "ccbodylocation:CCShoulderL" } -- Wearable with a Backpack
}

CCShoulderRWearable = {
    [false] = { BodyLocation = "base:shoulderpadright" },  -- Off
    [true] = { BodyLocation = "ccbodylocation:CCShoulderR" } -- Wearable with a Backpack
}

CCShoulderOnTopWearable = {
    [false] = { BodyLocation = "base:sportshoulderpadontop" },  -- Off
    [true] = { BodyLocation = "ccbodylocation:CCSportShoulderpadOnTop" } -- Wearable with a Backpack
}

local group = BodyLocations.getGroup("Human")
local ccbodylocation = CCBodyLocation.ItemBodyLocation

group:getOrCreateLocation(ccbodylocation.CCsatchel)
group:getOrCreateLocation(ccbodylocation.CCwebbing)
group:getOrCreateLocation(ccbodylocation.CCShoulderL)
group:getOrCreateLocation(ccbodylocation.CCShoulderR)
group:getOrCreateLocation(ccbodylocation.CCSportShoulderpadOnTop)

group:setExclusive(ccbodylocation.CCShoulderL, ccbodylocation.CCSportShoulderpadOnTop)
group:setExclusive(ccbodylocation.CCShoulderR, ccbodylocation.CCSportShoulderpadOnTop)

CCchestRigItems = {
    "Base.Bag_ChestRig",
    "Base.Bag_ALICE_BeltSus_Green", 
    "Base.Bag_ALICE_BeltSus_Camo",
    "Base.Bag_ALICE_BeltSus"
}

CCshoulderLeftItems = {
    "Base.Shoulderpad_Wood_L",
    "Base.Shoulderpad_Football_L",
    "Base.Shoulderpad_Bone_L",
    "Base.Shoulderpad_Tire_L",
    "Base.Shoulderpad_Articulated_L_Metal",
    "Base.Shoulderpad_ArticulatedSpike_L",
    "Base.Shoulderpad_Metal_L",
    "Base.Shoulderpad_MetalSpike_L",
    "Base.Shoulderpad_MetalScrap_L",
    "Base.Shoulderpad_MetalSpikeScrap_L"
}

CCshoulderRightItems = {
    "Base.Shoulderpad_Wood_R",
    "Base.Shoulderpad_Football_R",
    "Base.Shoulderpad_Bone_R",
    "Base.Shoulderpad_Tire_R",
    "Base.Shoulderpad_Articulated_R_Metal",
    "Base.Shoulderpad_ArticulatedSpike_R",
    "Base.Shoulderpad_Metal_R",
    "Base.Shoulderpad_MetalSpike_R",
    "Base.Shoulderpad_MetalScrap_R",
    "Base.Shoulderpad_MetalSpikeScrap_R"
}

CCshoulderOnTopItems = {
    "Base.Shoulderpads_Football",
    "Base.Shoulderpads_FootballOnTop",
    "Base.Shoulderpads_IceHockey",
    "Base.Shoulderpads_IceHockeyOnTop"
}
