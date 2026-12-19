require "daneLibrary_SandboxHeaders"
require "daneLibrary_SandboxInlineToggles"
require "daneLibrary_SandboxConditions"

local SandboxHeaders = daneLibrary.SandboxHeaders
local SandboxInlineToggles = daneLibrary.SandboxInlineToggles
local SandboxConditions = daneLibrary.SandboxConditions

local containerTypes = {
    "CustomizableBackpacks",
    "CustomizableBags",
    "CustomizableChestRigs",
    "CustomizableFannyPacks",
    "CustomizableSatchels",
    "CustomizableContainers",
}

local containerDisplayNameKeys = {
    CustomizableBackpacks = "Sandbox_CustomizableBackpacks_ConditionDisplayName",
    CustomizableBags = "Sandbox_CustomizableBags_ConditionDisplayName",
    CustomizableChestRigs = "Sandbox_CustomizableChestRigs_ConditionDisplayName",
    CustomizableFannyPacks = "Sandbox_CustomizableFannyPacks_ConditionDisplayName",
    CustomizableSatchels = "Sandbox_CustomizableSatchels_ConditionDisplayName",
    CustomizableContainers = "Sandbox_CustomizableContainers_ConditionDisplayName",
}

local exclusiveToggleSuffixes = {
    "WeightReductionStaticEnabled",
    "WeightReductionRandomizedEnabled",
    "WeightReductionPercentageEnabled",
    "WeightReductionRandomIncreaseEnabled",
    "CapacityStaticSetEnabled",
    "CapacityRandomizedEnabled",
    "CapacityPercentageEnabled",
    "CapacityStaticIncreaseEnabled",
    "CapacityRandomIncreaseEnabled",
    "RunSpeedModifierStaticSetEnabled",
    "RunSpeedModifierPercentageEnabled",
    "RunSpeedModifierStaticIncreaseEnabled",
}

SandboxHeaders.add("CustomizableRecipes.CContainers", "CustomizableCrafting")
SandboxHeaders.add("CustomizableContainers.ContainerOverrides", "CustomizableContainerOverrides")
SandboxHeaders.add("CustomizableBackpacks.WeightReduction", "CustomizableWeightReduction")
SandboxHeaders.add("CustomizableBackpacks.Capacity", "CustomizableCapacity")
SandboxHeaders.add("CustomizableBackpacks.Weight", "CustomizableWeight")
SandboxHeaders.add("CustomizableVehicles.Capacity", "CustomizableVehicles")
SandboxHeaders.add("CustomizableBackpacks.RunSpeedModifier", "CustomizableRunSpeedModifier")
SandboxHeaders.add("CustomizableContainers.MaxItemSize", "CustomizableMaxItemSize")
SandboxHeaders.add("CustomizablePickUp.Limit", "CustomizableClothing")
SandboxHeaders.add("CustomizableRandomizer.RequireStatRoll", "CustomizableRandomizer")
SandboxHeaders.add("CustomizableRespawn.Respawnable", "CustomizableOther")

SandboxHeaders.add("CustomizableBackpacks.WeightReductionStatic", "CustomizableWeightReductionSet")
SandboxHeaders.add("CustomizableBackpacks.CapacityStaticSet", "CustomizableCapacitySet")
SandboxHeaders.add("CustomizableBackpacks.CapacityStaticIncreaseBaseline", "CustomizableCapacityIncreaseVanilla")
SandboxHeaders.add("CustomizableBackpacks.WeightReductionPercentage", "CustomizableWeightReductionPercentage")
SandboxHeaders.add("CustomizableBackpacks.CapacityPercentage", "CustomizableCapacityPercentage")
SandboxHeaders.add("CustomizableBackpacks.WeightPercentage", "CustomizableWeightPercentage")
SandboxHeaders.add("CustomizableBackpacks.RunSpeedModifierStaticSet", "CustomizableRunSpeedModifierSet")
SandboxHeaders.add("CustomizableBackpacks.RunSpeedModifierPercentage", "CustomizableRunSpeedModifierPercentage")
SandboxHeaders.add("CustomizableBackpacks.RunSpeedModifierStaticIncrease", "CustomizableRunSpeedModifierIncrease")
SandboxHeaders.add("CustomizableBackpacks.WeightReductionRandomizedMin", "CustomizableWeightReductionRandomRange")
SandboxHeaders.add("CustomizableBackpacks.CapacityRandomizedMin", "CustomizableCapacityRandomRange")
SandboxHeaders.add("CustomizableBackpacks.WeightReductionRandomIncreaseBaseline", "CustomizableWeightReductionRandomIncrease")
SandboxHeaders.add("CustomizableBackpacks.CapacityRandomIncreaseBaseline", "CustomizableCapacityRandomIncrease")
SandboxHeaders.add("CustomizableContainers.MaxItemSizeStaticSet", "CustomizableMaxItemSizeValues")
SandboxHeaders.add("CustomizableVehicles.CapacityCustomValue", "CustomizableVehicleCapacitySet")
SandboxHeaders.add("CustomizableVehicles.CapacityStaticIncreaseBaseline", "CustomizableVehicleCapacityIncrease")
SandboxHeaders.add("CustomizableVehicles.CapacityPercentageBaseline", "CustomizableVehicleCapacityPercentage")

SandboxInlineToggles.add("CustomizableRecipes.CContainersEnabled", "CustomizableRecipes.CContainers")

for _, group in ipairs(containerTypes) do
    SandboxInlineToggles.add(group .. ".WeightReductionStaticEnabled", group .. ".WeightReductionStatic")
    SandboxInlineToggles.add(group .. ".WeightReductionRandomizedEnabled", group .. ".WeightReductionRandomizedMin")
    SandboxInlineToggles.add(group .. ".WeightReductionPercentageEnabled", group .. ".WeightReductionPercentage")
    SandboxInlineToggles.add(group .. ".WeightReductionRandomIncreaseEnabled", group .. ".WeightReductionRandomIncreaseBaseline")

    SandboxInlineToggles.add(group .. ".CapacityStaticSetEnabled", group .. ".CapacityStaticSet")
    SandboxInlineToggles.add(group .. ".CapacityRandomizedEnabled", group .. ".CapacityRandomizedMin")
    SandboxInlineToggles.add(group .. ".CapacityPercentageEnabled", group .. ".CapacityPercentage")
    SandboxInlineToggles.add(group .. ".CapacityStaticIncreaseEnabled", group .. ".CapacityStaticIncreaseBaseline")
    SandboxInlineToggles.add(group .. ".CapacityRandomIncreaseEnabled", group .. ".CapacityRandomIncreaseBaseline")

    SandboxInlineToggles.add(group .. ".WeightPercentageEnabled", group .. ".WeightPercentage")

    SandboxInlineToggles.add(group .. ".RunSpeedModifierStaticSetEnabled", group .. ".RunSpeedModifierStaticSet")
    SandboxInlineToggles.add(group .. ".RunSpeedModifierPercentageEnabled", group .. ".RunSpeedModifierPercentage")
    SandboxInlineToggles.add(group .. ".RunSpeedModifierStaticIncreaseEnabled", group .. ".RunSpeedModifierStaticIncrease")

    for _, suffix in ipairs(exclusiveToggleSuffixes) do
        SandboxConditions.setDisplayName(group .. "." .. suffix, containerDisplayNameKeys[group])
    end
end
SandboxInlineToggles.add("CustomizableContainers.MaxItemSizeStaticSetEnabled", "CustomizableContainers.MaxItemSizeStaticSet")
SandboxInlineToggles.add("CustomizableContainers.MaxItemSizePercentageEnabled", "CustomizableContainers.MaxItemSizePercentage")
SandboxInlineToggles.add("CustomizableContainers.MaxItemSizeStaticIncreaseEnabled", "CustomizableContainers.MaxItemSizeStaticIncrease")
SandboxInlineToggles.add("CustomizableVehicles.CapacityCustomValueEnabled", "CustomizableVehicles.CapacityCustomValue")
SandboxInlineToggles.add("CustomizableVehicles.CapacityPercentageEnabled", "CustomizableVehicles.CapacityPercentageBaseline")
SandboxInlineToggles.add("CustomizableVehicles.CapacityStaticIncreaseEnabled", "CustomizableVehicles.CapacityStaticIncreaseBaseline")
SandboxConditions.add("CustomizableRecipes.CContainersEnabled", {
    "CustomizableRecipes.CContainers",
    "CustomizableRecipes.CContainersDisableSizeClasses",
    "CustomizableRecipes.CContainersRecoverInstalledKits",
    "CustomizableRecipes.CContainersAllowTierSkipping",
}, true)

for _, group in ipairs(containerTypes) do
    SandboxConditions.add(group .. ".WeightReductionStaticEnabled", group .. ".WeightReductionStatic", true)
    SandboxConditions.add(group .. ".WeightReductionRandomizedEnabled", {
        group .. ".WeightReductionRandomizedMin",
        group .. ".WeightReductionRandomizedMax",
    }, true)
    SandboxConditions.add(group .. ".WeightReductionPercentageEnabled", group .. ".WeightReductionPercentage", true)
    SandboxConditions.add(group .. ".WeightReductionRandomIncreaseEnabled", {
        group .. ".WeightReductionRandomIncreaseBaseline",
        group .. ".WeightReductionRandomIncreaseMin",
        group .. ".WeightReductionRandomIncreaseMax",
    }, true)
    SandboxConditions.addGroup({
        group .. ".WeightReductionStaticEnabled",
        group .. ".WeightReductionRandomizedEnabled",
        group .. ".WeightReductionPercentageEnabled",
        group .. ".WeightReductionRandomIncreaseEnabled",
    })

    SandboxConditions.add(group .. ".CapacityStaticSetEnabled", group .. ".CapacityStaticSet", true)
    SandboxConditions.add(group .. ".CapacityRandomizedEnabled", {
        group .. ".CapacityRandomizedMin",
        group .. ".CapacityRandomizedMax",
    }, true)
    SandboxConditions.add(group .. ".CapacityPercentageEnabled", group .. ".CapacityPercentage", true)
    SandboxConditions.add(group .. ".CapacityStaticIncreaseEnabled", {
        group .. ".CapacityStaticIncreaseBaseline",
        group .. ".CapacityStaticIncrease",
    }, true)
    SandboxConditions.add(group .. ".CapacityRandomIncreaseEnabled", {
        group .. ".CapacityRandomIncreaseBaseline",
        group .. ".CapacityRandomIncreaseMin",
        group .. ".CapacityRandomIncreaseMax",
    }, true)
    SandboxConditions.addGroup({
        group .. ".CapacityStaticSetEnabled",
        group .. ".CapacityRandomizedEnabled",
        group .. ".CapacityPercentageEnabled",
        group .. ".CapacityStaticIncreaseEnabled",
        group .. ".CapacityRandomIncreaseEnabled",
    })

    SandboxConditions.add(group .. ".WeightPercentageEnabled", group .. ".WeightPercentage", true)

    SandboxConditions.add(group .. ".RunSpeedModifierStaticSetEnabled", group .. ".RunSpeedModifierStaticSet", true)
    SandboxConditions.add(group .. ".RunSpeedModifierPercentageEnabled", group .. ".RunSpeedModifierPercentage", true)
    SandboxConditions.add(group .. ".RunSpeedModifierStaticIncreaseEnabled", group .. ".RunSpeedModifierStaticIncrease", true)
    SandboxConditions.addGroup({
        group .. ".RunSpeedModifierStaticSetEnabled",
        group .. ".RunSpeedModifierPercentageEnabled",
        group .. ".RunSpeedModifierStaticIncreaseEnabled",
    })
end

SandboxConditions.add("CustomizableContainers.MaxItemSizeStaticSetEnabled", "CustomizableContainers.MaxItemSizeStaticSet", true)
SandboxConditions.add("CustomizableContainers.MaxItemSizePercentageEnabled", "CustomizableContainers.MaxItemSizePercentage", true)
SandboxConditions.add("CustomizableContainers.MaxItemSizeStaticIncreaseEnabled", "CustomizableContainers.MaxItemSizeStaticIncrease", true)
SandboxConditions.addGroup({
    "CustomizableContainers.MaxItemSizeStaticSetEnabled",
    "CustomizableContainers.MaxItemSizePercentageEnabled",
    "CustomizableContainers.MaxItemSizeStaticIncreaseEnabled",
})

SandboxConditions.add("CustomizableVehicles.CapacityCustomValueEnabled", "CustomizableVehicles.CapacityCustomValue", true)
SandboxConditions.add("CustomizableVehicles.CapacityPercentageEnabled", {
    "CustomizableVehicles.CapacityPercentageBaseline",
    "CustomizableVehicles.CapacityPercentage",
}, true)
SandboxConditions.add("CustomizableVehicles.CapacityStaticIncreaseEnabled", {
    "CustomizableVehicles.CapacityStaticIncreaseBaseline",
    "CustomizableVehicles.CapacityStaticIncrease",
}, true)
SandboxConditions.addGroup({
    "CustomizableVehicles.CapacityCustomValueEnabled",
    "CustomizableVehicles.CapacityPercentageEnabled",
    "CustomizableVehicles.CapacityStaticIncreaseEnabled",
})
