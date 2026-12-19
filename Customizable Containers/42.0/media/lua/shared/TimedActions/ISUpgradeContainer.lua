require "TimedActions/ISBaseTimedAction"

ISUpgradeContainer = ISBaseTimedAction:derive("ISUpgradeContainer")

function ISUpgradeContainer:isValid()
    if not self.container or self.container:getObjectIndex() == -1 then
        return false
    end
    return true
end

function ISUpgradeContainer:waitToStart()
    self.character:faceThisObject(self.container)
    return self.character:shouldBeTurning()
end

function ISUpgradeContainer:update()
    self.character:faceThisObject(self.container)
    self.character:setMetabolicTarget(Metabolics.LightWork)
end

function ISUpgradeContainer:start()
    self:setActionAnim("Loot")
    self.character:SetVariable("LootPosition", "Mid")
    self:setOverrideHandModels(nil, nil)
    self.character:reportEvent("EventLootItem")
end

function ISUpgradeContainer:stop()
    ISBaseTimedAction.stop(self)
end

function ISUpgradeContainer:perform()
    ISBaseTimedAction.perform(self)
end

function ISUpgradeContainer:complete()
    local inv = self.character:getInventory()

    if isClient() then
        if CCTieredStorage then
            CCTieredStorage.requestServerCapacityApply(
                self.character,
                self.container,
                self.targetTier,
                self.targetCapacity,
                self.kitItemName
            )
            CCTieredStorage.applyCapacityToWorldObject(self.container, self.targetTier, self.targetCapacity, false)
        end

        return true
    end

    local previousTier = CCTieredStorage and CCTieredStorage.getWorldObjectStorageTier(self.container) or 0
    local kitType = CCTieredStorage and CCTieredStorage.getStorageKitType(self.container) or nil

    -- Find and remove the upgrade kit
    local upgradeKit = inv:getFirstTypeRecurse(self.kitItemName)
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

    if CCTieredStorage
        and CCTieredStorage.recoverInstalledKitsEnabled()
        and previousTier >= 1 then
        CCTieredStorage.returnUpgradeKit(self.character, kitType, previousTier)
    end

    if CCTieredStorage then
        CCTieredStorage.applyCapacityToWorldObject(self.container, self.targetTier, self.targetCapacity, true)
        CCTieredStorage.refreshWorldObjectAfterCapacityChange(self.container)
    end

    return true
end

function ISUpgradeContainer:getDuration()
    if self.character:isTimedActionInstant() then
        return 1
    end
    return 100
end

function ISUpgradeContainer:new(character, container, kitItemName, targetTier, targetCapacity)
    local o = ISBaseTimedAction.new(self, character)
    o.container = container
    o.kitItemName = kitItemName
    o.targetTier = targetTier
    o.targetCapacity = targetCapacity
    o.maxTime = o:getDuration()
    return o
end
