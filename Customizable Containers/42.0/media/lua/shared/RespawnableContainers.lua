local MOD = "CustomizableRespawn"
local REFRESH_CMD = "RefreshContainerStats"
local REROLL_CMD = "RerollContainerStats"
local APPLY_CMD = "ApplyContainerStats"

local function isEnabled()
    return SandboxVars
        and SandboxVars.CustomizableRespawn
        and SandboxVars.CustomizableRespawn.Respawnable == true
end

local function findPlayerContainer(player, itemId)
    local inventory = player and player:getInventory() or nil
    local item = inventory and inventory:getItemById(itemId) or nil

    if not item or not item:isInPlayerInventory() or not item:IsInventoryContainer() then
        return nil
    end

    return item
end

local function syncContainerStats(item)
    item:syncItemFields()
    if sendItemStats then
        sendItemStats(item)
    end
end

local function applyAction(item, reroll)
    if reroll and not CCCanRerollContainerStats(item) then
        return false
    end

    if reroll then
        CCRerollContainerStats(item)
    else
        CCRefreshContainerItemStats(item)
    end

    if isClient() or isServer() then
        syncContainerStats(item)
    end

    return true
end

local function getContainerStatsArgs(item)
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

if isServer() then
    Events.OnClientCommand.Add(function(module, command, player, args)
        if module ~= MOD
            or (command ~= REFRESH_CMD and command ~= REROLL_CMD)
            or not args
            or not isEnabled() then
            return
        end

        local item = findPlayerContainer(player, args.itemId)
        if not item then
            return
        end

        if applyAction(item, command == REROLL_CMD) and sendServerCommand then
            local stats = getContainerStatsArgs(item)
            if stats then
                sendServerCommand(player, MOD, APPLY_CMD, stats)
            end
        end
    end)

    return
end

local function applyContainerStats(args)
    if not args or not args.itemId then
        return
    end

    local item
    for playerIndex = 0, 3 do
        local player = getSpecificPlayer(playerIndex)
        item = findPlayerContainer(player, args.itemId)
        if item then
            break
        end
    end

    if not item then
        return
    end

    local modData = item:getModData()
    if not modData then
        return
    end

    if args.capacity ~= nil then
        modData.CC_RandomizedCapacity = args.capacity
    end
    if args.weightReduction ~= nil then
        modData.CC_RandomizedWeightReduction = args.weightReduction
    end
    if args.instanceID ~= nil then
        modData.CC_RandomizedContainerID = args.instanceID
    end

    CCRefreshContainerItemStats(item)
end

Events.OnServerCommand.Add(function(module, command, args)
    if module == MOD and command == APPLY_CMD then
        applyContainerStats(args)
    end
end)

local function checkRespawn()
    if not isEnabled() then
        return
    end

    local function OnInventoryContextMenu(character, context, items)
        local player = getSpecificPlayer(character)
        if not player then return end

        for _, v in pairs(items) do
            local item = v
            if not instanceof(v, "InventoryItem") then
                item = v.items and v.items[1] or nil
            end

            if item and item:IsInventoryContainer() and item:isInPlayerInventory() then
                context:insertOptionBefore(getText("ContextMenu_Drop"), getText("IGUI_CC_RefreshContainerStats"), player, function()
                    if isClient() then
                        sendClientCommand(player, MOD, REFRESH_CMD, { itemId = item:getID() })
                    else
                        applyAction(item, false)
                    end
                end)

                if CCCanRerollContainerStats(item) then
                    context:insertOptionBefore(getText("ContextMenu_Drop"), getText("IGUI_CC_RerollContainerStats"), player, function()
                        if isClient() then
                            sendClientCommand(player, MOD, REROLL_CMD, { itemId = item:getID() })
                        else
                            applyAction(item, true)
                        end
                    end)
                end
            end
        end
    end

    Events.OnFillInventoryObjectContextMenu.Add(OnInventoryContextMenu)
end

Events.OnLoad.Add(checkRespawn)
