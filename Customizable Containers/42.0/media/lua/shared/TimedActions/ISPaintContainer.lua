require "TimedActions/ISBaseTimedAction"

ISPaintContainer = ISBaseTimedAction:derive("ISPaintContainer")

function ISPaintContainer:isValid()
    if not self.container or self.container:getObjectIndex() == -1 then
        return false
    end

    local inv = self.character and self.character:getInventory()
    if not inv then
        return false
    end

    -- Require paintbrush + paint can with uses
    if not inv:getFirstTagRecurse(ItemTag.PAINTBRUSH) then
        return false
    end

    local paintCan = inv:getFirstTypeRecurse(self.paintType)
    if not paintCan or paintCan:getCurrentUses() <= 0 then
        return false
    end

    -- Optional: avoid painting to the same sprite
    local spr = self.container:getSprite()
    if spr and spr:getName() == self.targetSpriteName then
        return false
    end

    return true
end

function ISPaintContainer:waitToStart()
    self.character:faceThisObject(self.container)
    return self.character:shouldBeTurning()
end

function ISPaintContainer:update()
    self.character:faceThisObject(self.container)
    self.character:setMetabolicTarget(Metabolics.LightWork)
end

function ISPaintContainer:start()
    self:setActionAnim("Loot")
    self.character:SetVariable("LootPosition", "Mid")
    self:setOverrideHandModels(nil, nil)
    self.character:reportEvent("EventLootItem")
end

function ISPaintContainer:stop()
    ISBaseTimedAction.stop(self)
end

function ISPaintContainer:perform()
    ISBaseTimedAction.perform(self)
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

local function captureStorageState(worldObject)
    if not worldObject then
        return nil
    end

    local modData = worldObject:getModData()
    local tier = modData and tonumber(modData["CCStorageTier"]) or nil
    local capacity = modData and tonumber(modData["CCStorageCapacity"]) or nil

    if not capacity then
        local containers = getWorldObjectContainers(worldObject)
        capacity = containers[1] and tonumber(containers[1]:getCapacity()) or nil
    end

    if not tier and not capacity then
        return nil
    end

    return {
        tier = tier and math.floor(tier) or nil,
        capacity = capacity and math.floor(capacity) or nil
    }
end

local function restoreStorageState(worldObject, storageState)
    if not worldObject or not storageState then
        return
    end

    local modData = worldObject:getModData()
    if storageState.tier then
        modData["CCStorageTier"] = storageState.tier
    end
    if storageState.capacity then
        modData["CCStorageCapacity"] = storageState.capacity
    end

    if storageState.capacity then
        for _, container in ipairs(getWorldObjectContainers(worldObject)) do
            if container:getCapacity() ~= storageState.capacity then
                container:setCapacity(storageState.capacity)
            end
            container:setDrawDirty(true)
        end
    end

    worldObject:transmitModData()
end

function CCApplyPaintedContainerSprite(worldObject, targetSpriteName)
    if not worldObject or not targetSpriteName or worldObject:getObjectIndex() == -1 then
        return false
    end

    local currentSprite = worldObject:getSprite()
    if currentSprite and currentSprite:getName() == targetSpriteName then
        return false
    end

    local storageState = captureStorageState(worldObject)
    worldObject:setSpriteFromName(targetSpriteName)

    local sq = worldObject:getSquare()
    if sq then
        sq:RecalcProperties()
        sq:RecalcAllWithNeighbours(true)
    end

    restoreStorageState(worldObject, storageState)
    worldObject:transmitUpdatedSprite()

    return true
end

function ISPaintContainer:complete()
    local inv = self.character and self.character:getInventory()
    if not inv then
        return false
    end

    if not inv:getFirstTagRecurse(ItemTag.PAINTBRUSH) then
        return false
    end

    -- Find the paint can again at completion time.
    local paintCan = inv:getFirstTypeRecurse(self.paintType)
    if not paintCan or paintCan:getCurrentUses() <= 0 then
        return false
    end

    if isClient() then
        local square = self.container and self.container:getSquare()
        local objectIndex = self.container and self.container:getObjectIndex() or -1
        if not square or objectIndex < 0 then
            return false
        end

        sendClientCommand(self.character, "CCTieredStorage", "PaintContainer", {
            x = square:getX(),
            y = square:getY(),
            z = square:getZ(),
            index = objectIndex,
            paintType = self.paintType
        })
        return true
    end

    local paintContainer = paintCan:getContainer()
    paintCan:UseAndSync()
    if paintContainer then
        paintContainer:setDrawDirty(true)
    end

    return CCApplyPaintedContainerSprite(self.container, self.targetSpriteName)
end

function ISPaintContainer:getDuration()
    if self.character:isTimedActionInstant() then
        return 1
    end
    return self.maxTime or 80
end

function ISPaintContainer:new(character, container, paintType, targetSpriteName, time)
    local o = ISBaseTimedAction.new(self, character)
    o.container = container
    o.paintType = paintType              -- e.g. "PaintRed"
    o.targetSpriteName = targetSpriteName -- sprite to swap to
    o.maxTime = time or 80

    o.stopOnWalk = true
    o.stopOnRun = true

    return o
end
