-- media/lua/client/TorchMask_Queue.lua
--
-- TorchMask.queueWithMask(player, action)
--   Queues a torch job with the welder's mask actually worn for it:
--     1. take the mask out of its bag (if it's in one) and put it on
--     2. the torch job itself
--     3. take the mask off, put it back in the bag it came from, and
--        re-wear anything the mask knocked off (hat, bandana, gas mask...)
--   Every step is a vanilla timed action (ISWearClothing, ISUnequipAction,
--   inventory transfer), so the server does the real clothing change
--   and keeps it in sync -- no client-side setWornItem.
--
--   If the mask is already worn, the job is queued as-is and the mask stays
--   on afterwards. If the job is interrupted (walking away), vanilla clears
--   the queue, so the mask simply stays on.

require "TimedActions/ISBaseTimedAction"

local DEBUG = false
local function dbg(msg) if DEBUG then print("[TorchMask] " .. tostring(msg)) end end

local function isWornItem(player, item)
    local worn = player:getWornItems()
    for i = 0, worn:size() - 1 do
        if worn:get(i):getItem() == item then return true end
    end
    return false
end

---------------------------------------------------------
-- Step 3: runs after the torch job finished
---------------------------------------------------------
ISTorchMaskRestore = ISBaseTimedAction:derive("ISTorchMaskRestore")

function ISTorchMaskRestore:isValid() return true end

function ISTorchMaskRestore:perform()
    local player = self.character
    local ctx = self.ctx
    local inv = player:getInventory()

    if ctx.mask and isWornItem(player, ctx.mask) then
        dbg("removing mask")
        ISTimedActionQueue.add(ISUnequipAction:new(player, ctx.mask, 50))

        -- Back into the bag it came from, if that bag is still carried.
        local home = ctx.home
        if home and home ~= inv and home:isInCharacterInventory(player) then
            ISTimedActionQueue.add(ISInventoryTransferUtil.newInventoryTransferAction(player, ctx.mask, inv, home))
        end
    end

    -- Whatever was worn before and got knocked off by the mask goes back on.
    for _, item in ipairs(ctx.before) do
        if item ~= ctx.mask and not isWornItem(player, item) and item:getContainer() == inv then
            dbg("re-wearing " .. item:getFullType())
            ISTimedActionQueue.add(ISWearClothing:new(player, item))
        end
    end

    ISBaseTimedAction.perform(self)
end

function ISTorchMaskRestore:new(character, ctx)
    local o = ISBaseTimedAction.new(self, character)
    o.ctx = ctx
    o.maxTime = 1
    o.stopOnWalk = false
    o.stopOnRun = false
    return o
end

---------------------------------------------------------
-- Public entry point
---------------------------------------------------------
function TorchMask.queueWithMask(player, action)
    if TorchMask.isWorn(player) then
        ISTimedActionQueue.add(action)
        return
    end

    local mask = TorchMask.find(player)
    if not mask then
        -- Menus only offer torch jobs when a mask is carried; the server will
        -- refuse the job anyway, so just queue it and let that message show.
        ISTimedActionQueue.add(action)
        return
    end

    local before = {}
    local worn = player:getWornItems()
    for i = 0, worn:size() - 1 do
        table.insert(before, worn:get(i):getItem())
    end

    local ctx = { mask = mask, home = mask:getContainer(), before = before }
    dbg("wearing " .. mask:getFullType() .. " from " .. tostring(ctx.home and ctx.home:getType())
        .. ", " .. #before .. " item(s) worn before")

    ISInventoryPaneContextMenu.transferIfNeeded(player, mask)
    ISTimedActionQueue.add(ISWearClothing:new(player, mask))
    ISTimedActionQueue.add(action)
    ISTimedActionQueue.add(ISTorchMaskRestore:new(player, ctx))
end
