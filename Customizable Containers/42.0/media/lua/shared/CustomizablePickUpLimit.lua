require "TimedActions/ISBaseTimedAction"
require "TimedActions/ISClothingExtraAction"
require "TimedActions/ISTransferAction"

ISCCPickupHeavyContainer = ISBaseTimedAction:derive("ISCCPickupHeavyContainer")

local function isEnabled()
    return SandboxVars.CustomizablePickUp and SandboxVars.CustomizablePickUp.Limit == true
end

local function isPortableContainer(item)
    return item and instanceof(item, "InventoryContainer")
end

local function isPlayerInventory(character, container)
    return character and container == character:getInventory()
end

local function needsCapacityBypass(character, item, source, destination)
    if not isEnabled() or not isPortableContainer(item) then
        return false
    end

    if not source or not isPlayerInventory(character, destination) or source == destination then
        return false
    end

    return not destination:hasRoomFor(character, item)
end

local function draggedHeavyContainerFits(character, item, destination)
    local source = item and item:getContainer()
    if not needsCapacityBypass(character, item, source, destination) then
        return false
    end

    return source:contains(item)
        and source:isRemoveItemAllowed(item)
        and destination:isItemAllowed(item)
        and not destination:isInside(item)
end

local function anyDraggedHeavyContainerFits(character, destination)
    if not character or not destination or not ISMouseDrag.dragging or ISMouseDrag.dragging == true then
        return false
    end

    local items = ISInventoryPane.getActualItems(ISMouseDrag.dragging)
    for _, item in ipairs(items) do
        if draggedHeavyContainerFits(character, item, destination) then
            return true
        end
    end

    return false
end

local function isSourceNearby(character, item, source)
    if source:isInCharacterInventory(character) then
        return true
    end

    local square = source:getSourceGrid()
    if item:getWorldItem() then
        square = item:getWorldItem():getSquare()
    end

    if not square then
        return false
    end

    return math.abs(square:getX() - character:getX()) <= 2
        and math.abs(square:getY() - character:getY()) <= 2
        and math.abs(square:getZ() - character:getZ()) < 1
end

function ISCCPickupHeavyContainer:isValid()
    if not isEnabled() or not isPortableContainer(self.item) then
        return false
    end

    if not self.source or not isPlayerInventory(self.character, self.destination) then
        return false
    end

    if not self.source:contains(self.item) or not self.source:isRemoveItemAllowed(self.item) then
        return false
    end

    if not self.destination:isItemAllowed(self.item) or self.destination:isInside(self.item) then
        return false
    end

    return isSourceNearby(self.character, self.item, self.source)
end

function ISCCPickupHeavyContainer:waitToStart()
    return false
end

function ISCCPickupHeavyContainer:update()
    self.item:setJobDelta(self:getJobDelta())
end

function ISCCPickupHeavyContainer:start()
    self.item:setJobType(getText("ContextMenu_Grab"))
    self.item:setJobDelta(0)
    self:setActionAnim("Loot")
    self.character:SetVariable("LootPosition", "Mid")
    self:setOverrideHandModels(nil, nil)
    self.character:reportEvent("EventLootItem")
end

function ISCCPickupHeavyContainer:stop()
    self.item:setJobDelta(0)
    ISBaseTimedAction.stop(self)
end

function ISCCPickupHeavyContainer:perform()
    self.item:setJobDelta(0)
    ISBaseTimedAction.perform(self)
end

function ISCCPickupHeavyContainer:complete()
    if isClient() then
        return true
    end

    if not self:isValid() then
        return false
    end

    local item = ISTransferAction:transferItem(self.character, self.item, self.source, self.destination)
    if not item then
        return false
    end

    if self.extraType then
        local newItem = ISClothingExtraAction:createItem(item, self.extraType)
        if not newItem then
            return false
        end

        self.destination:Remove(item)
        self.destination:AddItem(newItem)

        if newItem:IsInventoryContainer() and newItem:canBeEquipped() and newItem:canBeEquipped() ~= "" then
            self.character:setWornItem(newItem:canBeEquipped(), newItem)
        end

        triggerEvent("OnClothingUpdated", self.character)

        if isServer() then
            sendAddItemToContainer(self.destination, newItem)
            sendClothing(self.character, nil, newItem)
            sendEquip(self.character)
            syncVisuals(self.character)
        end

        return true
    end

    if isServer() then
        sendAddItemToContainer(self.destination, item)
    end

    if self.wearAfterPickup and item:canBeEquipped() and item:canBeEquipped() ~= "" then
        self.character:removeFromHands(item)
        self.character:setWornItem(item:canBeEquipped(), item)
        triggerEvent("OnClothingUpdated", self.character)

        if isServer() then
            sendClothing(self.character, nil, item)
            sendEquip(self.character)
        end
    end

    return true
end

function ISCCPickupHeavyContainer:getDuration()
    if self.character:isTimedActionInstant() then
        return 1
    end

    return 50
end

function ISCCPickupHeavyContainer:new(character, item, source, destination, wearAfterPickup, extraType)
    local o = ISBaseTimedAction.new(self, character)
    o.item = item
    o.source = source
    o.destination = destination
    o.wearAfterPickup = wearAfterPickup == true
    o.extraType = extraType
    o.maxTime = o:getDuration()
    return o
end

local function hookMeUp()
    if isServer() or not isEnabled() or ISCCPickupHeavyContainer.hooksInstalled then
        return
    end

    require "ISUI/ISInventoryPaneContextMenu"
    require "ISUI/ISInventoryPage"
    require "TimedActions/ISInventoryTransferAction"

    local newTransferAction = ISInventoryTransferAction.new
    local wearItem = ISInventoryPaneContextMenu.wearItem
    local clothingItemExtra = ISInventoryPaneContextMenu.onClothingItemExtra
    local updateDraggedItems = ISInventoryPaneDraggedItems.update
    local inventoryPaneCanPutIn = ISInventoryPane.canPutIn
    local inventoryPageCanPutIn = ISInventoryPage.canPutIn

    function ISInventoryTransferAction:new(character, item, source, destination, time, ...)
        if needsCapacityBypass(character, item, source, destination) then
            return ISCCPickupHeavyContainer:new(character, item, source, destination, false)
        end

        return newTransferAction(self, character, item, source, destination, time, ...)
    end

    ISInventoryPaneContextMenu.wearItem = function(item, player, ...)
        local character = getSpecificPlayer(player)
        local source = item and item:getContainer()
        local destination = character and character:getInventory()

        if needsCapacityBypass(character, item, source, destination) then
            ISTimedActionQueue.add(ISCCPickupHeavyContainer:new(character, item, source, destination, true))
            return
        end

        return wearItem(item, player, ...)
    end

    ISInventoryPaneContextMenu.onClothingItemExtra = function(item, extra, character, ...)
        local source = item and item:getContainer()
        local destination = character and character:getInventory()

        if needsCapacityBypass(character, item, source, destination) then
            ISTimedActionQueue.add(ISCCPickupHeavyContainer:new(character, item, source, destination, false, extra))
            return
        end

        return clothingItemExtra(item, extra, character, ...)
    end

    function ISInventoryPaneDraggedItems:update(...)
        local result = updateDraggedItems(self, ...)
        local character = getSpecificPlayer(self.playerNum or self.inventoryPane.player)
        local destination = self.mouseOverContainer

        if character and destination and self.items then
            for _, item in ipairs(self.items) do
                if draggedHeavyContainerFits(character, item, destination) then
                    self.itemNotOK[item] = nil
                end
            end
        end

        return result
    end

    function ISInventoryPane:canPutIn(...)
        if inventoryPaneCanPutIn(self, ...) then
            return true
        end

        return anyDraggedHeavyContainerFits(getSpecificPlayer(self.player), self.inventory)
    end

    function ISInventoryPage:canPutIn(...)
        if inventoryPageCanPutIn(self, ...) then
            return true
        end

        local destination = self.mouseOverButton and self.mouseOverButton.inventory or nil
        return anyDraggedHeavyContainerFits(getSpecificPlayer(self.player), destination)
    end

    ISCCPickupHeavyContainer.hooksInstalled = true
end

Events.OnLoad.Add(hookMeUp)
