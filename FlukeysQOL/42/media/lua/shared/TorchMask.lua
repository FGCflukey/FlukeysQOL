-- media/lua/shared/TorchMask.lua
--
-- Welder's mask helpers shared by every torch job in the pack
-- (CarPartRepair, Dismantle Car Part, Cut Down Gate, BladeRepair).
--
--   TorchMask.find(player)    -> a usable mask: the worn one first, otherwise
--                                the first unbroken one carried (bags count)
--   TorchMask.isWorn(player)  -> true if an unbroken welding mask is worn
--
-- The rule: the menu only needs the mask to be carried; the client puts it on
-- before the job (client/TorchMask_Queue.lua) and the server refuses to finish
-- a torch job unless the mask is actually worn.

TorchMask = TorchMask or {}

local function isMask(item)
    return item and item:hasTag(ItemTag.WELDING_MASK) and not item:isBroken()
end

function TorchMask.getWorn(player)
    local worn = player and player:getWornItems()
    if not worn then return nil end
    for i = 0, worn:size() - 1 do
        local item = worn:get(i):getItem()
        if isMask(item) then return item end
    end
    return nil
end

function TorchMask.isWorn(player)
    return TorchMask.getWorn(player) ~= nil
end

function TorchMask.find(player)
    if not player then return nil end
    local worn = TorchMask.getWorn(player)
    if worn then return worn end
    return player:getInventory():getFirstEvalRecurse(isMask)
end
