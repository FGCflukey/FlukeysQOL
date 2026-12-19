-- Helper function to set any paramater to a specific value
require "Entity/TimedActions/ISHandcraftAction"

local floor = math.floor

function CCMain(item, paramater, value)
    local item = ScriptManager.instance:getItem(item)
    if item then
        item:DoParam(paramater.." = "..value)
    end
end

CCItemWeights = CCItemWeights or {}
CCItemMaxItemSizes = CCItemMaxItemSizes or {}
CCRandomizedContainerConfigs = CCRandomizedContainerConfigs or {}
CCVehicleStorageCapacities = CCVehicleStorageCapacities or {}
CCContainerDefinitions = CCContainerDefinitions or {}

local CCBlacklistCache = { raw = nil, values = {} }

local CCContainerValueOverrideCache = {
    Capacity = { raw = nil, values = {} },
    WeightReduction = { raw = nil, values = {} },
    Weight = { raw = nil, values = {} },
}

local function CCRegisterTypeKey(registry, itemName, value)
    if type(itemName) ~= "string" then
        return
    end

    registry[itemName] = value

    local shortName = itemName:match("%.(.+)$")
    if shortName then
        registry[shortName] = value
    else
        registry["Base." .. itemName] = value
    end
end

local function CCGetTypeRegistryValue(registry, itemOrType)
    if type(itemOrType) == "string" then
        return registry[itemOrType] or registry[itemOrType:match("%.(.+)$")]
    end

    if not itemOrType then
        return nil
    end

    local fullType = itemOrType:getFullType()
    local shortType = itemOrType:getType()

    return registry[fullType] or registry[shortType]
end

local function CCCanonicalContainerType(itemOrType)
    if type(itemOrType) ~= "string" then
        return itemOrType and itemOrType:getFullType() or nil
    end

    if itemOrType:find("%.") then
        return itemOrType
    end

    local scriptItem = ScriptManager.instance:getItem(itemOrType)
    return scriptItem and scriptItem:getFullName() or ("Base." .. itemOrType)
end

local function CCGetBlacklistString()
    local vars = SandboxVars and SandboxVars.CustomizableContainers or nil
    if not vars then
        return ""
    end

    return vars.ContainerOverrides or ""
end

local function CCGetBlacklistValues()
    local cache = CCBlacklistCache
    local raw = CCGetBlacklistString()
    if cache.raw == raw then
        return cache.values
    end

    local values = {}
    for fullType in raw:gmatch("[^;]+") do
        fullType = fullType:match("^%s*(.-)%s*$")
        if fullType ~= "" then
            values[CCCanonicalContainerType(fullType)] = true
        end
    end

    cache.raw = raw
    cache.values = values
    return values
end

local function CCGetContainerValueOverrideString(propertyName)
    local vars = SandboxVars and SandboxVars.CustomizableContainers or nil
    if not vars then
        return ""
    end

    if propertyName == "Capacity" then
        return vars.CapacityOverrides or ""
    elseif propertyName == "WeightReduction" then
        return vars.WeightReductionOverrides or ""
    elseif propertyName == "Weight" then
        return vars.WeightOverrides or ""
    end

    return ""
end

local function CCGetContainerValueOverrideValues(propertyName)
    local cache = CCContainerValueOverrideCache[propertyName]
    if not cache then
        return nil
    end

    local raw = CCGetContainerValueOverrideString(propertyName)
    if cache.raw == raw then
        return cache.values
    end

    local values = {}
    for entry in raw:gmatch("[^;]+") do
        local itemName, rawValue = entry:match("^%s*([^=]+)%s*=%s*(.-)%s*$")
        local fullType = itemName and CCCanonicalContainerType(itemName:match("^%s*(.-)%s*$")) or nil
        local value = rawValue and tonumber(rawValue) or nil
        if fullType and value ~= nil then
            if propertyName == "Capacity" or propertyName == "WeightReduction" then
                value = math.floor(value + 0.5)
            end
            values[fullType] = value
        end
    end

    cache.raw = raw
    cache.values = values
    return values
end

function CCShouldUseVanillaContainerStat(itemOrType, propertyName)
    local fullType = CCCanonicalContainerType(itemOrType)
    if not fullType then
        return false
    end

    local blacklistValues = CCGetBlacklistValues()
    if blacklistValues and blacklistValues[fullType] == true then
        return true
    end

    return false
end

function CCGetContainerStatOverride(itemOrType, propertyName)
    local fullType = CCCanonicalContainerType(itemOrType)
    local values = CCGetContainerValueOverrideValues(propertyName)
    if not fullType or not values then
        return nil
    end

    return values[fullType]
end

function CCRegisterContainerDefinition(container)
    if not container or not container.ItemName then
        return nil
    end

    local existing = CCGetTypeRegistryValue(CCContainerDefinitions, container.ItemName)
    if existing then
        return existing
    end

    local scriptItem = ScriptManager.instance:getItem(container.ItemName)
    local definition = {
        Capacity = scriptItem and tonumber(scriptItem.capacity) or container.Capacity,
        WeightReduction = scriptItem and tonumber(scriptItem.weightReduction) or container.WeightReduction,
        Weight = scriptItem and tonumber(scriptItem.actualWeight) or container.Weight,
    }
    CCRegisterTypeKey(CCContainerDefinitions, container.ItemName, definition)
    return definition
end

function CCGetContainerDefinition(itemOrType)
    return CCGetTypeRegistryValue(CCContainerDefinitions, itemOrType)
end

function CCRegisterItemWeight(itemName, weight)
    if type(itemName) ~= "string" or type(weight) ~= "number" then
        return
    end

    local normalizedWeight = tonumber(string.format("%.3f", weight))
    CCRegisterTypeKey(CCItemWeights, itemName, normalizedWeight)
end

function CCGetRegisteredItemWeight(itemOrType)
    return CCGetTypeRegistryValue(CCItemWeights, itemOrType)
end

function CCRegisterItemMaxItemSize(itemName, maxItemSize)
    if type(itemName) ~= "string" or type(maxItemSize) ~= "number" then
        return
    end

    local normalizedMaxItemSize = tonumber(string.format("%.3f", maxItemSize))
    CCRegisterTypeKey(CCItemMaxItemSizes, itemName, normalizedMaxItemSize)
end

function CCGetRegisteredMaxItemSize(itemOrType)
    return CCGetTypeRegistryValue(CCItemMaxItemSizes, itemOrType)
end

for _, entry in ipairs(CContainers.MaxItemSizes) do
    CCRegisterItemMaxItemSize(entry.ItemName, entry.MaxItemSize)
end

function CCRegisterRandomizedContainerValue(container, propertyName, valueFunction, craftedValueFunction)
    if not container
        or not container.ItemName
        or type(valueFunction) ~= "function"
        or type(craftedValueFunction) ~= "function" then
        return
    end

    local config = CCGetTypeRegistryValue(CCRandomizedContainerConfigs, container.ItemName) or { container = container }
    config.container = container

    if propertyName == "Capacity" then
        config.capacityFunction = valueFunction
        config.craftedCapacityFunction = craftedValueFunction
    elseif propertyName == "WeightReduction" then
        config.weightReductionFunction = valueFunction
        config.craftedWeightReductionFunction = craftedValueFunction
    else
        return
    end

    CCRegisterTypeKey(CCRandomizedContainerConfigs, container.ItemName, config)
end

function CCUnregisterRandomizedContainerValue(container, propertyName)
    if not container or not container.ItemName then
        return
    end

    local config = CCGetTypeRegistryValue(CCRandomizedContainerConfigs, container.ItemName)
    if not config then
        return
    end

    if propertyName == "Capacity" then
        config.capacityFunction = nil
        config.craftedCapacityFunction = nil
    elseif propertyName == "WeightReduction" then
        config.weightReductionFunction = nil
        config.craftedWeightReductionFunction = nil
    end

    if config.capacityFunction or config.weightReductionFunction then
        return
    end

    CCRegisterTypeKey(CCRandomizedContainerConfigs, container.ItemName, nil)
end

function CCGetRandomizedContainerConfig(itemOrType)
    return CCGetTypeRegistryValue(CCRandomizedContainerConfigs, itemOrType)
end

function CCIsStatRollingEnabled()
    return SandboxVars
        and SandboxVars.CustomizableRandomizer
        and SandboxVars.CustomizableRandomizer.RequireStatRoll == true
end

local function CCRoundNumber(value)
    return floor(value + 0.5)
end

local function CCGetContainerStatValue(valueFunction, container, minimumValue, maximumValue)
    local value = tonumber(valueFunction(container))
    if not value then
        return nil
    end

    value = CCRoundNumber(value)
    if minimumValue and value < minimumValue then
        value = minimumValue
    end
    if maximumValue and value > maximumValue then
        value = maximumValue
    end

    return value
end

local function CCSetItemInstanceCapacity(item, capacity)
    if not capacity then
        return false
    end

    local changed = false

    if item:getCapacity() ~= capacity then
        item:setCapacity(capacity)
        changed = true
    end

    local innerContainer = item:getItemContainer()
    if innerContainer then
        if innerContainer:getCapacity() ~= capacity then
            innerContainer:setCapacity(capacity)
            changed = true
        end
    end

    return changed
end

local function CCSetItemInstanceWeightReduction(item, weightReduction)
    if not weightReduction or not item then
        return false
    end

    if item:getWeightReduction() == weightReduction then
        return false
    end

    item:setWeightReduction(weightReduction)
    return true
end

local function CCHasRolledRandomizedContainerStats(item, config)
    if not item or not config then
        return false
    end

    local modData = item:getModData()
    if not modData then
        return false
    end

    if config.capacityFunction
        and CCGetContainerStatOverride(item, "Capacity") == nil
        and not CCShouldUseVanillaContainerStat(item, "Capacity")
        and not modData.CC_RandomizedCapacity then
        return false
    end

    if config.weightReductionFunction
        and CCGetContainerStatOverride(item, "WeightReduction") == nil
        and not CCShouldUseVanillaContainerStat(item, "WeightReduction")
        and not modData.CC_RandomizedWeightReduction then
        return false
    end

    return true
end

local function CCEnsureRandomizedContainerID(item)
    local modData = item and item:getModData() or nil
    if not modData then
        return nil
    end

    if not modData.CC_RandomizedContainerID then
        modData.CC_RandomizedContainerID = tostring(ZombRand(1000000000)) .. tostring(ZombRand(1000000000))
    end

    return modData
end

function CCIsRandomizedContainerWaitingForRoll(item)
    if not item
        or not item:IsInventoryContainer() then
        return false
    end

    local config = CCGetRandomizedContainerConfig(item)
    return config ~= nil and not CCHasRolledRandomizedContainerStats(item, config)
end

function CCRollRandomizedContainerStatsForItem(item)
    if not item or not item:IsInventoryContainer() then
        return false
    end

    local config = CCGetRandomizedContainerConfig(item)
    if not config then
        return false
    end

    local modData = CCEnsureRandomizedContainerID(item)
    if not modData then
        return false
    end

    local rolled = false

    local capacityOverride = CCGetContainerStatOverride(item, "Capacity")
    local weightReductionOverride = CCGetContainerStatOverride(item, "WeightReduction")

    if capacityOverride ~= nil or CCShouldUseVanillaContainerStat(item, "Capacity") then
        modData.CC_RandomizedCapacity = nil
    elseif not CCShouldUseVanillaContainerStat(item, "Capacity")
        and config.capacityFunction
        and not modData.CC_RandomizedCapacity then
        modData.CC_RandomizedCapacity = CCGetContainerStatValue(config.capacityFunction, config.container, 1)
        rolled = true
    end

    if weightReductionOverride ~= nil or CCShouldUseVanillaContainerStat(item, "WeightReduction") then
        modData.CC_RandomizedWeightReduction = nil
    elseif not CCShouldUseVanillaContainerStat(item, "WeightReduction")
        and config.weightReductionFunction
        and not modData.CC_RandomizedWeightReduction then
        modData.CC_RandomizedWeightReduction = CCGetContainerStatValue(config.weightReductionFunction, config.container, 0, 100)
        rolled = true
    end

    local changed = false
    if capacityOverride ~= nil then
        changed = CCSetItemInstanceCapacity(item, capacityOverride) or changed
    elseif modData.CC_RandomizedCapacity then
        changed = CCSetItemInstanceCapacity(item, modData.CC_RandomizedCapacity) or changed
    end
    if weightReductionOverride ~= nil then
        changed = CCSetItemInstanceWeightReduction(item, weightReductionOverride) or changed
    elseif modData.CC_RandomizedWeightReduction then
        changed = CCSetItemInstanceWeightReduction(item, modData.CC_RandomizedWeightReduction) or changed
    end

    return rolled or changed
end

function CCApplyCraftedContainerStatsToItem(item)
    if not item or not item:IsInventoryContainer() then
        return false
    end

    local config = CCGetRandomizedContainerConfig(item)
    local capacityOverride = CCGetContainerStatOverride(item, "Capacity")
    local weightReductionOverride = CCGetContainerStatOverride(item, "WeightReduction")
    if not config and capacityOverride == nil and weightReductionOverride == nil then
        return false
    end

    local modData = CCEnsureRandomizedContainerID(item)
    if not modData then
        return false
    end

    local applied = false
    local assigned = false

    if capacityOverride ~= nil or CCShouldUseVanillaContainerStat(item, "Capacity") then
        modData.CC_RandomizedCapacity = nil
    end
    if weightReductionOverride ~= nil or CCShouldUseVanillaContainerStat(item, "WeightReduction") then
        modData.CC_RandomizedWeightReduction = nil
    end

    if config
        and capacityOverride == nil
        and not CCShouldUseVanillaContainerStat(item, "Capacity")
        and config.craftedCapacityFunction then
        local capacity = CCGetContainerStatValue(config.craftedCapacityFunction, config.container, 1)
        if capacity then
            modData.CC_RandomizedCapacity = capacity
            assigned = true
            applied = CCSetItemInstanceCapacity(item, capacity) or applied
        end
    end

    if config
        and weightReductionOverride == nil
        and not CCShouldUseVanillaContainerStat(item, "WeightReduction")
        and config.craftedWeightReductionFunction then
        local weightReduction = CCGetContainerStatValue(config.craftedWeightReductionFunction, config.container, 0, 100)
        if weightReduction then
            modData.CC_RandomizedWeightReduction = weightReduction
            assigned = true
            applied = CCSetItemInstanceWeightReduction(item, weightReduction) or applied
        end
    end

    if capacityOverride ~= nil then
        modData.CC_RandomizedCapacity = nil
        applied = CCSetItemInstanceCapacity(item, capacityOverride) or applied
    end

    if weightReductionOverride ~= nil then
        modData.CC_RandomizedWeightReduction = nil
        applied = CCSetItemInstanceWeightReduction(item, weightReductionOverride) or applied
    end

    modData.CC_CraftedContainer = true
    return assigned or applied
end

function CCApplyRandomizedContainerStatsToItem(item)
    if not item or not item:IsInventoryContainer() then
        return false
    end

    local config = CCGetRandomizedContainerConfig(item)
    if not config then
        return false
    end

    local modData = item:getModData()
    if not modData then
        return false
    end

    local capacityOverride = CCGetContainerStatOverride(item, "Capacity")
    local weightReductionOverride = CCGetContainerStatOverride(item, "WeightReduction")
    if capacityOverride ~= nil or CCShouldUseVanillaContainerStat(item, "Capacity") then
        modData.CC_RandomizedCapacity = nil
    end
    if weightReductionOverride ~= nil or CCShouldUseVanillaContainerStat(item, "WeightReduction") then
        modData.CC_RandomizedWeightReduction = nil
    end

    local statRollingEnabled = CCIsStatRollingEnabled()
    local rolled = false

    if not statRollingEnabled and not isClient() then
        if capacityOverride == nil
            and not CCShouldUseVanillaContainerStat(item, "Capacity")
            and config.capacityFunction
            and not modData.CC_RandomizedCapacity then
            modData.CC_RandomizedCapacity = CCGetContainerStatValue(config.capacityFunction, config.container, 1)
            rolled = true
        end

        if weightReductionOverride == nil
            and not CCShouldUseVanillaContainerStat(item, "WeightReduction")
            and config.weightReductionFunction
            and not modData.CC_RandomizedWeightReduction then
            modData.CC_RandomizedWeightReduction = CCGetContainerStatValue(config.weightReductionFunction, config.container, 0, 100)
            rolled = true
        end

        if not rolled then
            local unchanged = false

            if capacityOverride ~= nil then
                unchanged = CCSetItemInstanceCapacity(item, capacityOverride) or unchanged
            elseif modData.CC_RandomizedCapacity then
                unchanged = CCSetItemInstanceCapacity(item, modData.CC_RandomizedCapacity) or unchanged
            end

            if weightReductionOverride ~= nil then
                unchanged = CCSetItemInstanceWeightReduction(item, weightReductionOverride) or unchanged
            elseif modData.CC_RandomizedWeightReduction then
                unchanged = CCSetItemInstanceWeightReduction(item, modData.CC_RandomizedWeightReduction) or unchanged
            end

            return unchanged
        end
    end

    if rolled and isServer() then
        item:syncItemFields()
    end

    local changed = false

    if capacityOverride ~= nil then
        changed = CCSetItemInstanceCapacity(item, capacityOverride) or changed
    elseif modData.CC_RandomizedCapacity then
        changed = CCSetItemInstanceCapacity(item, modData.CC_RandomizedCapacity) or changed
    elseif (statRollingEnabled or isClient())
        and not CCShouldUseVanillaContainerStat(item, "Capacity")
        and config.capacityFunction then
        changed = CCSetItemInstanceCapacity(item, 0) or changed
    end

    if weightReductionOverride ~= nil then
        changed = CCSetItemInstanceWeightReduction(item, weightReductionOverride) or changed
    elseif modData.CC_RandomizedWeightReduction then
        changed = CCSetItemInstanceWeightReduction(item, modData.CC_RandomizedWeightReduction) or changed
    elseif (statRollingEnabled or isClient())
        and not CCShouldUseVanillaContainerStat(item, "WeightReduction")
        and config.weightReductionFunction then
        changed = CCSetItemInstanceWeightReduction(item, 0) or changed
    end

    return changed
end

function CCIsSupportedWeightContainer(item)
    if not item or not item:IsInventoryContainer() then
        return false
    end

    return CCGetContainerStatOverride(item, "Weight") ~= nil
        or CCGetRegisteredItemWeight(item) ~= nil
end

function CCApplyWeightToItemInstance(item)
    local weight = CCGetContainerStatOverride(item, "Weight") or CCGetRegisteredItemWeight(item)
    if not weight or not item then
        return false
    end

    local changed = false

    if CCGetContainerStatOverride(item, "Weight") == nil
        and CCShouldUseVanillaContainerStat(item, "Weight") then
        if item:isCustomWeight() then
            item:setCustomWeight(false)
            changed = true
        end

        if item:getWeight() ~= weight then
            item:setWeight(weight)
            changed = true
        end

        if item:getActualWeight() ~= weight then
            item:setActualWeight(weight)
            changed = true
        end

        return changed
    end

    if not item:isCustomWeight() then
        item:setCustomWeight(true)
        changed = true
    end

    if item:getWeight() ~= weight then
        item:setWeight(weight)
        changed = true
    end

    if item:getActualWeight() ~= weight then
        item:setActualWeight(weight)
        changed = true
    end

    return changed
end

local function CCApplyConfiguredContainerStats(item)
    local container = CCGetContainerDefinition(item)
    if not container then
        return false
    end

    local changed = false
    local modData = item:getModData()

    local capacityOverride = CCGetContainerStatOverride(item, "Capacity")
    local weightReductionOverride = CCGetContainerStatOverride(item, "WeightReduction")

    if capacityOverride ~= nil then
        if modData then
            modData.CC_RandomizedCapacity = nil
        end
        changed = CCSetItemInstanceCapacity(item, capacityOverride) or changed
    elseif CCShouldUseVanillaContainerStat(item, "Capacity") then
        if modData then
            modData.CC_RandomizedCapacity = nil
        end
        changed = CCSetItemInstanceCapacity(item, container.Capacity) or changed
    end

    if weightReductionOverride ~= nil then
        if modData then
            modData.CC_RandomizedWeightReduction = nil
        end
        changed = CCSetItemInstanceWeightReduction(item, weightReductionOverride) or changed
    elseif CCShouldUseVanillaContainerStat(item, "WeightReduction") then
        if modData then
            modData.CC_RandomizedWeightReduction = nil
        end
        changed = CCSetItemInstanceWeightReduction(item, container.WeightReduction) or changed
    end

    return changed
end

function CCApplyContainerItemInstanceStats(item)
    if not item or not item.IsInventoryContainer or not item:IsInventoryContainer() then
        return false
    end

    local randomizedConfig = CCGetRandomizedContainerConfig(item)
    local registeredWeight = CCGetRegisteredItemWeight(item)
    local containerDefinition = CCGetContainerDefinition(item)
    local capacityOverride = CCGetContainerStatOverride(item, "Capacity")
    local weightReductionOverride = CCGetContainerStatOverride(item, "WeightReduction")
    local weightOverride = CCGetContainerStatOverride(item, "Weight")

    if not randomizedConfig
        and not registeredWeight
        and not containerDefinition
        and capacityOverride == nil
        and weightReductionOverride == nil
        and weightOverride == nil then
        return false
    end

    local applied = CCApplyConfiguredContainerStats(item)

    local template = nil
    if instanceItem then
        template = instanceItem(item:getFullType())
    end

    if template and template.IsInventoryContainer and template:IsInventoryContainer() then
        if capacityOverride == nil
            and not CCShouldUseVanillaContainerStat(item, "Capacity")
            and (not randomizedConfig or not randomizedConfig.capacityFunction) then
            if CCSetItemInstanceCapacity(item, template:getCapacity()) then
                applied = true
            end
        end

        if weightReductionOverride == nil
            and not CCShouldUseVanillaContainerStat(item, "WeightReduction")
            and (not randomizedConfig or not randomizedConfig.weightReductionFunction) then
            if CCSetItemInstanceWeightReduction(item, template:getWeightReduction()) then
                applied = true
            end
        end
    end

    if CCApplyRandomizedContainerStatsToItem(item) then
        applied = true
    end

    if CCApplyWeightToItemInstance(item) then
        applied = true
    end

    return applied
end

function CCApplyContainerItemStatsToContainer(container)
    if not container or not instanceof or not instanceof(container, "ItemContainer") then
        return 0
    end

    local items = container:getItems()
    if not items then
        return 0
    end

    local applied = 0
    local itemCount = items:size()

    for i = 0, itemCount - 1 do
        local item = items:get(i)
        if item and item:IsInventoryContainer() then
            if CCApplyContainerItemInstanceStats(item) then
                applied = applied + 1
            end

            local innerContainer = item:getItemContainer()
            if innerContainer then
                applied = applied + CCApplyContainerItemStatsToContainer(innerContainer)
            end
        end
    end

    return applied
end

function CCApplyContainerItemStatsToPlayerInventory(playerObj)
    if not playerObj then
        return 0
    end

    return CCApplyContainerItemStatsToContainer(playerObj:getInventory())
end

function CCApplyContainerItemStatsToWorldObject(worldObject)
    if not worldObject then
        return 0
    end

    local applied = 0

    if instanceof and instanceof(worldObject, "IsoWorldInventoryObject") then
        local item = worldObject:getItem()
        if item and item:IsInventoryContainer() then
            if CCApplyContainerItemInstanceStats(item) then
                applied = applied + 1
            end

            local innerContainer = item:getItemContainer()
            if innerContainer then
                applied = applied + CCApplyContainerItemStatsToContainer(innerContainer)
            end
        end
    end

    local containerCount = worldObject:getContainerCount()
    if containerCount and containerCount > 0 then
        for i = 0, containerCount - 1 do
            local container = worldObject:getContainerByIndex(i)
            if container then
                applied = applied + CCApplyContainerItemStatsToContainer(container)
            end
        end
        return applied
    end

    local container = worldObject:getContainer()
    if container then
        applied = applied + CCApplyContainerItemStatsToContainer(container)
    end

    return applied
end

function CCApplyContainerItemStatsToSquare(square)
    if not square then
        return 0
    end

    local objects = square:getObjects()
    if not objects then
        return 0
    end

    local applied = 0
    for i = 0, objects:size() - 1 do
        applied = applied + CCApplyContainerItemStatsToWorldObject(objects:get(i))
    end

    return applied
end

function CCApplyContainerItemStatsToTarget(target)
    if not target then
        return 0
    end

    if instanceof and instanceof(target, "InventoryItem") and target:IsInventoryContainer() then
        local applied = 0
        if CCApplyContainerItemInstanceStats(target) then
            applied = applied + 1
        end

        local innerContainer = target:getItemContainer()
        if innerContainer then
            applied = applied + CCApplyContainerItemStatsToContainer(innerContainer)
        end

        return applied
    end

    if instanceof and instanceof(target, "ItemContainer") then
        return CCApplyContainerItemStatsToContainer(target)
    end

    if instanceof and instanceof(target, "IsoGridSquare") then
        return CCApplyContainerItemStatsToSquare(target)
    end

    if instanceof and instanceof(target, "IsoObject") then
        return CCApplyContainerItemStatsToWorldObject(target)
    end

    return 0
end

function CCApplyLoadedPlayerContainerItemStats()
    if isServer() then
        local onlinePlayers = getOnlinePlayers and getOnlinePlayers() or nil
        if not onlinePlayers then
            return
        end

        for i = 0, onlinePlayers:size() - 1 do
            CCApplyContainerItemStatsToPlayerInventory(onlinePlayers:get(i))
        end
        return
    end

    for playerIndex = 0, 3 do
        local playerObj = getSpecificPlayer(playerIndex)
        if playerObj then
            CCApplyContainerItemStatsToPlayerInventory(playerObj)
        end
    end
end

function CCApplyCreatedPlayerContainerItemStats(playerIndex, playerObj)
    CCApplyContainerItemStatsToPlayerInventory(playerObj or getSpecificPlayer(playerIndex))
end

local CCGetInventoryContextItem

function CCApplyInventoryWindowContainerStats(character, context, items)
    CCApplyLoadedPlayerContainerItemStats()

    if not items then
        return
    end

    for _, entry in pairs(items) do
        local item = CCGetInventoryContextItem(entry)
        if item and item:IsInventoryContainer() then
            CCApplyContainerItemStatsToTarget(item)
        end
    end
end

function CCApplyUpdatedContainerItemStats(target)
    if target then
        CCApplyContainerItemStatsToTarget(target)
        return
    end

    CCApplyLoadedPlayerContainerItemStats()
end

function CCApplyFilledContainerItemStats(roomName, containerType, container)
    return CCApplyContainerItemStatsToContainer(container)
end

local CC_ROLL_STATS_CMD = "RollStats"
local CC_APPLY_ROLLED_STATS_CMD = "ApplyRolledStats"

CCGetInventoryContextItem = function(entry)
    if not entry then
        return nil
    end

    if instanceof and instanceof(entry, "InventoryItem") then
        return entry
    end

    return entry.items and entry.items[1] or nil
end

local function CCMarkRolledItemDirty(item)
    if not item then
        return
    end

    local container = item:getContainer()
    if container then
        container:setDrawDirty(true)
    end

    container = item:getItemContainer()
    if container then
        container:setDrawDirty(true)
    end
end

function CCRefreshContainerItemStats(item)
    if not item or not item:IsInventoryContainer() or not instanceItem then
        return false
    end

    local template = instanceItem(item:getFullType())
    if not template or not template:IsInventoryContainer() then
        return false
    end

    local changed = false
    local randomizedConfig = CCGetRandomizedContainerConfig(item)
    local capacityOverride = CCGetContainerStatOverride(item, "Capacity")
    local weightReductionOverride = CCGetContainerStatOverride(item, "WeightReduction")
    local modData = item:getModData()

    changed = CCApplyConfiguredContainerStats(item) or changed

    if capacityOverride ~= nil then
        if modData then
            modData.CC_RandomizedCapacity = nil
        end
        changed = CCSetItemInstanceCapacity(item, capacityOverride) or changed
    elseif not randomizedConfig or not randomizedConfig.capacityFunction then
        changed = CCSetItemInstanceCapacity(item, template:getCapacity()) or changed
    end

    if weightReductionOverride ~= nil then
        if modData then
            modData.CC_RandomizedWeightReduction = nil
        end
        changed = CCSetItemInstanceWeightReduction(item, weightReductionOverride) or changed
    elseif not randomizedConfig or not randomizedConfig.weightReductionFunction then
        changed = CCSetItemInstanceWeightReduction(item, template:getWeightReduction()) or changed
    end

    changed = CCApplyRandomizedContainerStatsToItem(item) or changed
    CCApplyWeightToItemInstance(template)

    if item:isCustomWeight() ~= template:isCustomWeight() then
        item:setCustomWeight(template:isCustomWeight())
        changed = true
    end

    if item:getWeight() ~= template:getWeight() then
        item:setWeight(template:getWeight())
        changed = true
    end

    if item:getActualWeight() ~= template:getActualWeight() then
        item:setActualWeight(template:getActualWeight())
        changed = true
    end

    CCMarkRolledItemDirty(item)
    return changed
end

function CCCanRerollContainerStats(item)
    if not item or not item:IsInventoryContainer() then
        return false
    end

    local config = CCGetRandomizedContainerConfig(item)
    local modData = item:getModData()

    return config ~= nil
        and modData ~= nil
        and modData.CC_CraftedContainer ~= true
        and CCHasRolledRandomizedContainerStats(item, config)
end

function CCRerollContainerStats(item)
    if not CCCanRerollContainerStats(item) then
        return false
    end

    local config = CCGetRandomizedContainerConfig(item)
    local modData = item:getModData()

    if config.capacityFunction then
        modData.CC_RandomizedCapacity = nil
    end

    if config.weightReductionFunction then
        modData.CC_RandomizedWeightReduction = nil
    end

    local changed = CCRollRandomizedContainerStatsForItem(item)
    changed = CCRefreshContainerItemStats(item) or changed
    return changed
end

local function CCPrepareCraftedContainer(item)
    return CCApplyCraftedContainerStatsToItem(item)
end

local function CCFinishCraftedContainer(item, prepared)
    if not prepared then
        return
    end

    CCMarkRolledItemDirty(item)
    if isServer() then
        item:syncItemFields()
    end
end

if ISHandcraftAction and not ISHandcraftAction.CCCraftedContainerStatsHooked then
    ISHandcraftAction.CCCraftedContainerStatsHooked = true

    function ISHandcraftAction:performRecipe()
        if not self.logic or not self.logic:performCurrentRecipe() then
            return
        end

        local outputs = ArrayList.new()
        self.logic:getCreatedOutputItems(outputs)
        local preparedOutputs = {}

        for i = 0, outputs:size() - 1 do
            local item = outputs:get(i)
            preparedOutputs[i] = CCPrepareCraftedContainer(item)
            Actions.addOrDropItem(self.character, item)
        end

        self.logic:getRecipeData():luaCallOnCreate(self.character)
        self.logic:getRecipeData():processDestroyAndUsedItems(self.character)

        if outputs:size() == 1 then
            local resultItem = outputs:get(0)
            local modData = resultItem:getModData()
            local usedItems = self.logic:getRecipeData():getAllConsumedItems()
            for i = 0, usedItems:size() - 1 do
                local item = usedItems:get(i)
                if modData[item:getFullType()] == nil then
                    modData[item:getFullType()] = 0
                end
                modData[item:getFullType()] = modData[item:getFullType()] + 1
            end
        end

        for i = 0, outputs:size() - 1 do
            local item = outputs:get(i)
            if preparedOutputs[i] then
                CCApplyCraftedContainerStatsToItem(item)
            end
            CCFinishCraftedContainer(item, preparedOutputs[i])
        end
    end
end

function CCRollContainerStats(item)
    if not item or not CCIsRandomizedContainerWaitingForRoll(item) then
        return false
    end

    local rolled = CCRollRandomizedContainerStatsForItem(item)
    CCMarkRolledItemDirty(item)
    if rolled then
        item:syncItemFields()
    end
    if rolled and sendItemStats then
        sendItemStats(item)
    end

    return rolled
end

local function CCFindPlayerInventoryItemById(itemId)
    if not itemId then
        return nil
    end

    for playerIndex = 0, 3 do
        local playerObj = getSpecificPlayer(playerIndex)
        local inventory = playerObj and playerObj:getInventory() or nil
        local item = inventory and inventory:getItemById(itemId) or nil
        if item then
            return item
        end
    end

    return nil
end

local function CCGetRolledStatsArgs(item)
    local modData = item and item:getModData() or nil
    if not item or not modData then
        return nil
    end

    return {
        itemId = item:getID(),
        capacity = modData.CC_RandomizedCapacity,
        weightReduction = modData.CC_RandomizedWeightReduction,
        instanceID = modData.CC_RandomizedContainerID,
    }
end

local function CCApplyRolledStatsFromArgs(args)
    if not args or not args.itemId then
        return false
    end

    local item = CCFindPlayerInventoryItemById(args.itemId)
    if not item then
        return false
    end

    local modData = item:getModData()
    if not modData then
        return false
    end

    modData.CC_RandomizedContainerID = args.instanceID or modData.CC_RandomizedContainerID
    modData.CC_RandomizedCapacity = args.capacity or modData.CC_RandomizedCapacity
    modData.CC_RandomizedWeightReduction = args.weightReduction or modData.CC_RandomizedWeightReduction

    local applied = CCApplyContainerItemInstanceStats(item)
    CCMarkRolledItemDirty(item)
    return applied
end

function CCAddRollStatsContextOption(character, context, items)
    if not context or not items then
        return
    end

    local player = getSpecificPlayer(character)
    if not player then
        return
    end

    local rollableItems = {}

    for _, entry in pairs(items) do
        local item = CCGetInventoryContextItem(entry)
        if item
            and item:IsInventoryContainer()
            and item:isInPlayerInventory()
            and CCIsRandomizedContainerWaitingForRoll(item) then
            table.insert(rollableItems, item)
        end
    end

    if #rollableItems == 0 then
        return
    end

    local optionText = #rollableItems == 1 and "Reveal Stats" or ("Reveal Stats (" .. tostring(#rollableItems) .. ")")
    local rollAction = function()
        for _, item in ipairs(rollableItems) do
            if isClient() then
                sendClientCommand(player, "CustomizableContainers", CC_ROLL_STATS_CMD, { itemId = item:getID() })
            else
                CCRollContainerStats(item)
            end
        end
    end

    local firstOption = context.options and context.options[1] and context.options[1].name or nil
    if firstOption then
        context:insertOptionBefore(firstOption, optionText, player, rollAction)
    else
        context:addOption(optionText, player, rollAction)
    end
end

if isServer() then
    Events.OnClientCommand.Add(function(module, command, player, args)
        if module ~= "CustomizableContainers" or not player then
            return
        end

        if command ~= CC_ROLL_STATS_CMD or not args or not args.itemId then
            return
        end

        local inventory = player:getInventory()
        local item = inventory and inventory:getItemById(args.itemId) or nil
        if not item or not item:isInPlayerInventory() then
            return
        end

        CCRollContainerStats(item)
        local rolledStatsArgs = CCGetRolledStatsArgs(item)
        if rolledStatsArgs and sendServerCommand then
            sendServerCommand(player, "CustomizableContainers", CC_APPLY_ROLLED_STATS_CMD, rolledStatsArgs)
        end
    end)
end

if not isServer() then
    Events.OnServerCommand.Add(function(module, command, args)
        if module ~= "CustomizableContainers" or command ~= CC_APPLY_ROLLED_STATS_CMD then
            return
        end

        CCApplyRolledStatsFromArgs(args)
    end)
end

Events.OnGameStart.Add(CCApplyLoadedPlayerContainerItemStats)
Events.OnLoad.Add(CCApplyLoadedPlayerContainerItemStats)
Events.OnCreatePlayer.Add(CCApplyCreatedPlayerContainerItemStats)
Events.OnFillContainer.Add(CCApplyFilledContainerItemStats)
Events.OnContainerUpdate.Add(CCApplyUpdatedContainerItemStats)

Events.OnFillInventoryObjectContextMenu.Add(CCApplyInventoryWindowContainerStats)
Events.OnFillInventoryObjectContextMenu.Add(CCAddRollStatsContextOption)

function CCRegisterVehicleStorageCapacity(itemName, capacity)
    if type(itemName) ~= "string" or type(capacity) ~= "number" or capacity <= 0 then
        return
    end

    local normalizedCapacity = tonumber(string.format("%.0f", capacity))
    CCVehicleStorageCapacities[itemName] = normalizedCapacity
    CCVehicleStorageCapacities["Base." .. itemName] = normalizedCapacity

    local shortName = itemName:match("%.(.+)$")
    if shortName then
        CCVehicleStorageCapacities[shortName] = normalizedCapacity
        CCVehicleStorageCapacities["Base." .. shortName] = normalizedCapacity
    end
end

function CCGetRegisteredVehicleStorageCapacity(itemOrType)
    if type(itemOrType) == "string" then
        return CCVehicleStorageCapacities[itemOrType] or CCVehicleStorageCapacities[itemOrType:match("%.(.+)$")]
    end

    if not itemOrType then
        return nil
    end

    local fullType = itemOrType:getFullType()
    local shortType = itemOrType:getType()

    return CCVehicleStorageCapacities[fullType] or CCVehicleStorageCapacities[shortType]
end

local function CCGetListSize(list)
    if not list then
        return nil
    end

    if type(list) == "table" then
        if list[0] then
            local count = 0
            while list[count] do
                count = count + 1
            end
            return count
        end

        return #list
    end

    return list:size()
end

local function CCGetListItem(list, index)
    if not list then
        return nil
    end

    local item = list[index + 1] or list[index]
    if item then
        return item
    end

    return list:get(index)
end

local function CCGetVehiclePartRegisteredCapacity(part)
    local inventoryItem = part:getInventoryItem()

    local capacity = CCGetRegisteredVehicleStorageCapacity(inventoryItem)
    if capacity then
        return capacity
    end

    local itemTypes = part:getItemType()
    if not itemTypes then
        return nil
    end

    local itemTypeCount = CCGetListSize(itemTypes)
    if not itemTypeCount then
        return nil
    end

    for i = 0, itemTypeCount - 1 do
        capacity = CCGetRegisteredVehicleStorageCapacity(CCGetListItem(itemTypes, i))
        if capacity then
            return capacity
        end
    end

    return nil
end

local function CCGetConditionScaledVehicleCapacity(capacity, condition)
    condition = condition + 20 * (100 - condition) / 100
    capacity = capacity * (condition / 100)
    capacity = capacity > 5 and capacity or 5
    return capacity - capacity % 1
end

function CCApplyVehicleStorageCapacityToPart(part, shouldSync)
    local vehicleCapacitySetting = SandboxVars.CustomizableVehicles.Capacity
    local customCapacityEnabled = SandboxVars.CustomizableVehicles.CapacityCustomValueEnabled == true
    local percentageCapacityEnabled = SandboxVars.CustomizableVehicles.CapacityPercentageEnabled == true
    local increasedCapacityEnabled = SandboxVars.CustomizableVehicles.CapacityStaticIncreaseEnabled == true

    if vehicleCapacitySetting == 1 and not customCapacityEnabled and not percentageCapacityEnabled and not increasedCapacityEnabled then
        return false
    end

    if not part then
        return false
    end

    if not part:isContainer() then
        return false
    end

    local capacity = CCGetVehiclePartRegisteredCapacity(part)
    if not capacity then
        return false
    end

    local inventoryItem = part:getInventoryItem()

    local effectiveCapacity = capacity
    local conditionAffectsCapacity = false
    if inventoryItem then
        conditionAffectsCapacity = inventoryItem:isConditionAffectsCapacity()
    end

    if conditionAffectsCapacity then
        local condition = part:getCondition()
        if not condition and inventoryItem then
            condition = inventoryItem:getCondition()
        end
        effectiveCapacity = CCGetConditionScaledVehicleCapacity(capacity, condition or 100)
    end

    local changedItem = false
    if inventoryItem then
        if inventoryItem:getMaxCapacity() ~= capacity then
            inventoryItem:setMaxCapacity(capacity)
            changedItem = true
        end
    end

    local oldCapacity = part:getContainerCapacity()

    local changedCapacity = false
    if oldCapacity ~= effectiveCapacity then
        part:setContainerCapacity(effectiveCapacity)
        changedCapacity = part:getContainerCapacity() == effectiveCapacity
    end

    local changedContent = false
    local contentAmount = part:getContainerContentAmount()
    if contentAmount and contentAmount > effectiveCapacity then
        part:setContainerContentAmount(effectiveCapacity)
        changedContent = true
    end

    local changed = changedItem or changedCapacity or changedContent
    if changed and shouldSync ~= false and isServer() then
        local vehicle = part:getVehicle()
        if vehicle then
            if changedItem then
                vehicle:transmitPartItem(part)
            end
            if changedCapacity or changedContent then
                vehicle:transmitPartModData(part)
            end
        end
    end

    return changed
end

-- Checks if a specific mod is enabled
function CCisModActive(ModID)
    local activeMods = {}

    local mods = getActivatedMods()
    for i = 0, mods:size() - 1 do
        local activeModID = mods:get(i)
        if activeModID then
            activeMods[activeModID] = true
        end
    end

    return activeMods
end

-- applies clothing parameters
local function applyClothingConfig(itemList, configTable)
    if not itemList or not configTable then return end
    
    for _, itemName in ipairs(itemList) do
        for property, value in pairs(configTable) do
            CCMain(itemName, property, value)
        end
    end
end

-- Increments the tier number for Tiered Storage
function CCincreaseTier(itemNames)
    local digitPattern = "[1-7]$"

    for i, itemName in ipairs(itemNames) do
        local newName = itemName:gsub(digitPattern, function(matchedDigit)
            local digit = tonumber(matchedDigit)
            if digit then
                return tostring(digit + 1)
            else
                return matchedDigit
            end
        end)
        itemNames[i] = newName
    end
end

-- Alters the weight reduction property of containers
function CCalterWeightReduction(modName, backpackTable, bagTable, chestRigTable, fannyPackTable, satchelTable, miscTable)
    local backpackVar = SandboxVars.CustomizableBackpacks.WeightReduction
    local bagVar = SandboxVars.CustomizableBags.WeightReduction
    local chestRigVar = SandboxVars.CustomizableChestRigs.WeightReduction
    local fannyPackVar = SandboxVars.CustomizableFannyPacks.WeightReduction
    local satchelVar = SandboxVars.CustomizableSatchels.WeightReduction
    local miscVar = SandboxVars.CustomizableContainers.WeightReduction
    local function shouldUseRandomizedWeightReduction(vars)
        return vars
            and (vars.WeightReductionRandomizedEnabled == true
            or vars.WeightReductionRandomIncreaseEnabled == true)
    end

    local function applytoTable(containerTable, var, weightReductionFunction, vars)
        if var and containerTable then
            local useRandomized = shouldUseRandomizedWeightReduction(vars)

            if useRandomized then
                for _, container in ipairs(containerTable) do
                    local definition = CCRegisterContainerDefinition(container)
                    local override = CCGetContainerStatOverride(container.ItemName, "WeightReduction")
                    if override ~= nil then
                        CCUnregisterRandomizedContainerValue(container, "WeightReduction")
                        CCMain(container.ItemName, "WeightReduction", override)
                    elseif CCShouldUseVanillaContainerStat(container.ItemName, "WeightReduction") then
                        CCUnregisterRandomizedContainerValue(container, "WeightReduction")
                        CCMain(container.ItemName, "WeightReduction", definition.WeightReduction)
                    else
                        CCRegisterRandomizedContainerValue(container, "WeightReduction", weightReductionFunction, function(value)
                            return value.WeightReduction
                        end)
                        CCMain(container.ItemName, "WeightReduction", 0)
                    end
                end
            else
                for _, container in ipairs(containerTable) do
                    local definition = CCRegisterContainerDefinition(container)
                    CCUnregisterRandomizedContainerValue(container, "WeightReduction")
                    local override = CCGetContainerStatOverride(container.ItemName, "WeightReduction")
                    local value = override ~= nil
                        and override
                        or (CCShouldUseVanillaContainerStat(container.ItemName, "WeightReduction")
                            and definition.WeightReduction
                            or CCRoundNumber(weightReductionFunction(container)))
                    CCMain(container.ItemName, "WeightReduction", value)
                end
            end
        end
    end

    if not modName then
        applytoTable(backpackTable, backpackVar, CCWeightReduction[backpackVar] or CCWeightReduction[2], SandboxVars.CustomizableBackpacks)
        applytoTable(bagTable, bagVar, CCBagsWeightReduction[bagVar] or CCBagsWeightReduction[2], SandboxVars.CustomizableBags)
        applytoTable(chestRigTable, chestRigVar, CCChestRigsWeightReduction[chestRigVar] or CCChestRigsWeightReduction[2], SandboxVars.CustomizableChestRigs)
        applytoTable(fannyPackTable, fannyPackVar, CCFannyPacksWeightReduction[fannyPackVar] or CCFannyPacksWeightReduction[2], SandboxVars.CustomizableFannyPacks)
        applytoTable(satchelTable, satchelVar, CCSatchelsWeightReduction[satchelVar] or CCSatchelsWeightReduction[2], SandboxVars.CustomizableSatchels)
        applytoTable(miscTable, miscVar, CContainersWeightReduction[miscVar] or CContainersWeightReduction[2], SandboxVars.CustomizableContainers)
    else
        if not CCisModActive()[modName] then
            return
        end
        applytoTable(backpackTable, backpackVar, CCWeightReduction[backpackVar] or CCWeightReduction[2], SandboxVars.CustomizableBackpacks)
        applytoTable(bagTable, bagVar, CCBagsWeightReduction[bagVar] or CCBagsWeightReduction[2], SandboxVars.CustomizableBags)
        applytoTable(chestRigTable, chestRigVar, CCChestRigsWeightReduction[chestRigVar] or CCChestRigsWeightReduction[2], SandboxVars.CustomizableChestRigs)
        applytoTable(fannyPackTable, fannyPackVar, CCFannyPacksWeightReduction[fannyPackVar] or CCFannyPacksWeightReduction[2], SandboxVars.CustomizableFannyPacks)
        applytoTable(satchelTable, satchelVar, CCSatchelsWeightReduction[satchelVar] or CCSatchelsWeightReduction[2], SandboxVars.CustomizableSatchels)
        applytoTable(miscTable, miscVar, CContainersWeightReduction[miscVar] or CContainersWeightReduction[2], SandboxVars.CustomizableContainers)
    end
end

-- Alters the capacity property of containers
function CCalterCapacity(modName, backpackTable, bagTable, chestRigTable, fannyPackTable, satchelTable, miscTable)
    local backpackVar = SandboxVars.CustomizableBackpacks.Capacity
    local bagVar = SandboxVars.CustomizableBags.Capacity
    local chestRigVar = SandboxVars.CustomizableChestRigs.Capacity
    local fannyPackVar = SandboxVars.CustomizableFannyPacks.Capacity
    local satchelVar = SandboxVars.CustomizableSatchels.Capacity
    local miscVar = SandboxVars.CustomizableContainers.Capacity
    local function shouldUseRandomizedCapacity(vars)
        return vars
            and (vars.CapacityRandomizedEnabled == true
            or vars.CapacityRandomIncreaseEnabled == true)
    end

    local function applytoTable(containerTable, var, capacityFunction, vars)
        if var and containerTable then
            local useRandomized = shouldUseRandomizedCapacity(vars)

            if useRandomized then
                for _, container in ipairs(containerTable) do
                    local definition = CCRegisterContainerDefinition(container)
                    local override = CCGetContainerStatOverride(container.ItemName, "Capacity")
                    if override ~= nil then
                        CCUnregisterRandomizedContainerValue(container, "Capacity")
                        CCMain(container.ItemName, "Capacity", override)
                    elseif CCShouldUseVanillaContainerStat(container.ItemName, "Capacity") then
                        CCUnregisterRandomizedContainerValue(container, "Capacity")
                        CCMain(container.ItemName, "Capacity", definition.Capacity)
                    else
                        CCRegisterRandomizedContainerValue(container, "Capacity", capacityFunction, function(value)
                            return value.Capacity
                        end)
                        CCMain(container.ItemName, "Capacity", 0)
                    end
                end
            else
                for _, container in ipairs(containerTable) do
                    local definition = CCRegisterContainerDefinition(container)
                    CCUnregisterRandomizedContainerValue(container, "Capacity")
                    local override = CCGetContainerStatOverride(container.ItemName, "Capacity")
                    local value = override ~= nil
                        and override
                        or (CCShouldUseVanillaContainerStat(container.ItemName, "Capacity")
                            and definition.Capacity
                            or CCRoundNumber(capacityFunction(container)))
                    CCMain(container.ItemName, "Capacity", value)
                end
            end
        end
    end

    if not modName then
        applytoTable(backpackTable, backpackVar, CCCapacities[backpackVar] or CCCapacities[2], SandboxVars.CustomizableBackpacks)
        applytoTable(bagTable, bagVar, CCBagsCapacities[bagVar] or CCBagsCapacities[2], SandboxVars.CustomizableBags)
        applytoTable(chestRigTable, chestRigVar, CCChestRigsCapacities[chestRigVar] or CCChestRigsCapacities[2], SandboxVars.CustomizableChestRigs)
        applytoTable(fannyPackTable, fannyPackVar, CCFannyPacksCapacities[fannyPackVar] or CCFannyPacksCapacities[2], SandboxVars.CustomizableFannyPacks)
        applytoTable(satchelTable, satchelVar, CCSatchelsCapacities[satchelVar] or CCSatchelsCapacities[2], SandboxVars.CustomizableSatchels)
        applytoTable(miscTable, miscVar, CContainersCapacities[miscVar] or CContainersCapacities[2], SandboxVars.CustomizableContainers)
    else
        if not CCisModActive()[modName] then
            return
        end
        applytoTable(backpackTable, backpackVar, CCCapacities[backpackVar] or CCCapacities[2], SandboxVars.CustomizableBackpacks)
        applytoTable(bagTable, bagVar, CCBagsCapacities[bagVar] or CCBagsCapacities[2], SandboxVars.CustomizableBags)
        applytoTable(chestRigTable, chestRigVar, CCChestRigsCapacities[chestRigVar] or CCChestRigsCapacities[2], SandboxVars.CustomizableChestRigs)
        applytoTable(fannyPackTable, fannyPackVar, CCFannyPacksCapacities[fannyPackVar] or CCFannyPacksCapacities[2], SandboxVars.CustomizableFannyPacks)
        applytoTable(satchelTable, satchelVar, CCSatchelsCapacities[satchelVar] or CCSatchelsCapacities[2], SandboxVars.CustomizableSatchels)
        applytoTable(miscTable, miscVar, CContainersCapacities[miscVar] or CContainersCapacities[2], SandboxVars.CustomizableContainers)
    end
end

function CCalterMaxItemSize()
    local maxItemSizeMode = SandboxVars.CustomizableContainers.MaxItemSize
    local maxItemSizeFunction = CCMaxItemSize[maxItemSizeMode]

    if not maxItemSizeFunction then
        return
    end

    for _, container in ipairs(CContainers.MaxItemSizes) do
        local maxItemSize = maxItemSizeFunction(container)

        if maxItemSize ~= nil then
            CCMain(container.ItemName, "MaxItemSize", tonumber(string.format("%.3f", maxItemSize)))
        end
    end
end

-- Alters the weight property of containers
function CCalterWeight(modName, backpackTable, bagTable, chestRigTable, fannyPackTable, satchelTable, miscTable)
    local weightVars = {
        backpack = SandboxVars.CustomizableBackpacks.Weight,
        bag = SandboxVars.CustomizableBags.Weight,
        chestRig = SandboxVars.CustomizableChestRigs.Weight,
        fannyPack = SandboxVars.CustomizableFannyPacks.Weight,
        satchel = SandboxVars.CustomizableSatchels.Weight,
        misc = SandboxVars.CustomizableContainers.Weight
    }

    local function alterWeight(containerTable, weightFunction)
        if containerTable then
            for _, v in ipairs(containerTable) do
                local definition = CCRegisterContainerDefinition(v)
                local override = CCGetContainerStatOverride(v.ItemName, "Weight")
                local weight = override ~= nil
                    and override
                    or (CCShouldUseVanillaContainerStat(v.ItemName, "Weight") and definition.Weight or weightFunction(v))
                CCRegisterItemWeight(v.ItemName, weight)
                CCMain(v.ItemName, "Weight", weight)
            end
        end
    end

    local function applyWeight(modName, containerTable, weightVar, weightFunctionTable)
        if not modName or CCisModActive()[modName] then
            alterWeight(containerTable, weightFunctionTable[weightVar] or weightFunctionTable[1])
        end
    end

    applyWeight(modName, backpackTable, weightVars.backpack, CCWeight)
    applyWeight(modName, bagTable, weightVars.bag, CCBagsWeight)
    applyWeight(modName, chestRigTable, weightVars.chestRig, CCChestRigsWeight)
    applyWeight(modName, fannyPackTable, weightVars.fannyPack, CCFannyPacksWeight)
    applyWeight(modName, satchelTable, weightVars.satchel, CCSatchelsWeight)
    applyWeight(modName, miscTable, weightVars.misc, CContainersWeight)
end

-- Alters the run speed modifier for various container types
function CCalterRunSpeedModifier(modName, backpackTable, bagTable, chestRigTable, fannyPackTable, satchelTable, miscTable)
    if modName and not CCisModActive()[modName] then
        return
    end

    local function applySpeedModifier(containerTable, vars)
        if not containerTable or not vars then
            return
        end

        local preset = vars.RunSpeedModifier or 1
        for _, container in ipairs(containerTable) do
            local value = CCApplyRunSpeedModifierTuning(container, vars, preset)
            CCMain(container.ItemName, "RunSpeedModifier", tonumber(string.format("%.3f", value)))
        end
    end

    applySpeedModifier(backpackTable, SandboxVars.CustomizableBackpacks)
    applySpeedModifier(bagTable, SandboxVars.CustomizableBags)
    applySpeedModifier(chestRigTable, SandboxVars.CustomizableChestRigs)
    applySpeedModifier(fannyPackTable, SandboxVars.CustomizableFannyPacks)
    applySpeedModifier(satchelTable, SandboxVars.CustomizableSatchels)
    applySpeedModifier(miscTable, SandboxVars.CustomizableContainers)
end

function getChestRigVars()
    local isWearable = SandboxVars.CustomizableClothing.ChestRigWearable
    local config = CCChestRigWearable[isWearable]
    
    if config then
        applyClothingConfig(CCchestRigItems, config)
    end
end

function getShoulderVars()
    local isWearable = SandboxVars.CustomizableClothing.ShoulderWearable
    
    -- Apply left shoulder
    local leftConfig = CCShoulderLWearable[isWearable]
    if leftConfig then
        applyClothingConfig(CCshoulderLeftItems, leftConfig)
    end
    
    -- Apply right shoulder
    local rightConfig = CCShoulderRWearable[isWearable]
    if rightConfig then
        applyClothingConfig(CCshoulderRightItems, rightConfig)
    end
    
    -- Apply on-top shoulder
    local onTopConfig = CCShoulderOnTopWearable[isWearable]
    if onTopConfig then
        applyClothingConfig(CCshoulderOnTopItems, onTopConfig)
    end
end

-- Allows the satchel to be used with fanny packs and a backpack
function CCalterSatchelPositioning(modName, satchelTable)
    local isWearable = SandboxVars.CustomizableClothing.SatchelWearable

    local function getSatchelConfig(modName, isWearable)
        -- Handles mod specific satchels
        if modName == "TheyKnew" or modName == "ReModVaccinDrReapersMP" then
            return CCSatchelWearableTheyKnew[isWearable]
        elseif modName == "STFR" then
            return CCSatchelWearableSTR[isWearable]
        else
            return CCSatchelWearable[isWearable]
        end
    end

    local function applySatchelPositioning(containerTable)
        if not containerTable then return end

        local config = getSatchelConfig(modName, isWearable)
        if not config then return end

        for _, container in ipairs(containerTable) do
            for property, value in pairs(config) do
                CCMain(container.ItemName, property, value)
            end
        end
    end

    if not modName or CCisModActive()[modName] then
        applySatchelPositioning(satchelTable)
    end
end
    
-- Alters the capacity of vehicle storage parts
function alterVehicleCapacity(modID, storage)
    local vars = SandboxVars.CustomizableVehicles
    local useCustomCapacity = vars.CapacityCustomValueEnabled == true
    local customCapacity = useCustomCapacity and tonumber(vars.CapacityCustomValue) or nil
    local usePercentageCapacity = not useCustomCapacity and vars.CapacityPercentageEnabled == true
    local percentageCapacity = usePercentageCapacity and tonumber(vars.CapacityPercentage) or nil
    local useCapacityIncrease = not useCustomCapacity and not usePercentageCapacity and vars.CapacityStaticIncreaseEnabled == true
    local capacityIncrease = useCapacityIncrease and tonumber(vars.CapacityStaticIncrease) or nil
    local Capacities = {
        [2] = "MaxCapacity",
        [3] = "MaxCapacityB", 
        [4] = "MaxCapacityBoost",
    }
    local CapacityBaselines = {
        [1] = "MaxCapacity",
        [2] = "MaxCapacity",
        [3] = "MaxCapacityB",
        [4] = "MaxCapacityBoost",
    }

    local capacityType
    if customCapacity then
        capacityType = customCapacity
    elseif percentageCapacity then
        capacityType = CapacityBaselines[vars.CapacityPercentageBaseline] or "MaxCapacity"
    elseif capacityIncrease then
        capacityType = CapacityBaselines[vars.CapacityStaticIncreaseBaseline] or "MaxCapacity"
    elseif vars.Capacity == 1 then
        return
    else
        capacityType = Capacities[vars.Capacity]
    end

    if capacityType and storage then
        for _, v in ipairs(storage) do
            local capacity
            if type(capacityType) == "number" then
                capacity = capacityType
            else
                capacity = v[capacityType]
            end

            if capacity and percentageCapacity then
                capacity = capacity * percentageCapacity
            elseif capacity and capacityIncrease then
                capacity = capacity + capacityIncrease
            end

            if capacity and capacity > 0 then
                capacity = tonumber(string.format("%.0f", capacity))
                CCRegisterVehicleStorageCapacity(v.ItemName, capacity)
                CCMain(v.ItemName, "MaxCapacity", capacity)
            end
        end
    end
end

-- Alters the weight of vehicle parts
function alterVehiclePartWeights(modID, parts)
    local Weights = {
        [2] = 0.75,
        [3] = 0.5,
        [4] = 0.25,
        [5] = 0
    }

    if SandboxVars.CustomizableVehicles.Weight == 1 then
        return
    end

    local weightMultiplier = Weights[SandboxVars.CustomizableVehicles.Weight]

    if weightMultiplier then
        for _, v in pairs(parts) do
            CCMain(v.ItemName, "Weight", v.Weight * weightMultiplier)
        end
    end
end
