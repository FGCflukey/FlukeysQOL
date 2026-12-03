-- client/WallRepair/WallRepair_Menu.lua
--
-- Right-click a wall that has cracks -> "Patch Wall Cracks".
-- One wall tile per action. Greyed out with a reason when you can't
-- (no trowel, no plaster/concrete, someone else's safehouse).

require "WallRepair/WallRepair_Defs"
require "WallRepair/ISPatchWallCracksAction"

local function doPatch(_worldobjects, player, wall)
    local inv = player:getInventory()
    local interior = WallRepair.isInterior(wall)
    local trowel = WallRepair.findTrowel(inv)
    local material = WallRepair.findMaterial(inv, interior)
    if not trowel or not material then return end

    local north = WallRepair.isNorth(wall)
    local walked
    if north == nil then
        walked = luautils.walkAdj(player, wall:getSquare(), false)
    else
        walked = luautils.walkAdjWall(player, wall:getSquare(), north, false)
    end
    if not walked then return end

    ISWorldObjectContextMenu.transferIfNeeded(player, trowel)
    ISWorldObjectContextMenu.transferIfNeeded(player, material)
    ISTimedActionQueue.add(ISPatchWallCracksAction:new(player, wall))
end

local function addTooltip(option, text)
    local tip = ISWorldObjectContextMenu.addToolTip()
    tip.description = text
    option.toolTip = tip
end

local function onFillMenu(playerNum, context, worldobjects, test)
    if test then return end
    local player = getSpecificPlayer(playerNum)
    if not player or player:getVehicle() then return end

    -- Every cracked wall object on the clicked squares, once each.
    local targets, seenSq = {}, {}
    for _, w in ipairs(worldobjects) do
        local sq = w:getSquare()
        if sq and not seenSq[sq] then
            seenSq[sq] = true
            for _, t in ipairs(WallRepair.targetsOn(sq)) do table.insert(targets, t) end
        end
    end
    if #targets == 0 then return end

    local function addFor(menu, label, t)
        local opt = menu:addOption(label, worldobjects, doPatch, player, t.obj)
        local ok, why = WallRepair.canPatch(player, t.obj)
        local where = getText(WallRepair.isInterior(t.obj) and "Tooltip_WallRepair_Interior" or "Tooltip_WallRepair_Exterior")
        local text = getText("Tooltip_WallRepair_Found", t.count) .. " <LINE> " .. where
        if not ok then
            opt.notAvailable = true
            text = text .. " <LINE> <RGB:1,0.4,0.4> " .. getText("Tooltip_WallRepair_" .. why)
        end
        addTooltip(opt, text)
    end

    local label = getText("ContextMenu_WallRepair_Patch")
    if #targets == 1 then
        addFor(context, label, targets[1])
    else
        local parent = context:addOption(label)
        local sub = ISContextMenu:getNew(context)
        context:addSubMenu(parent, sub)
        for _, t in ipairs(targets) do
            local north = WallRepair.isNorth(t.obj)
            local key = north == true and "ContextMenu_WallRepair_NorthWall"
                or north == false and "ContextMenu_WallRepair_WestWall"
                or "ContextMenu_WallRepair_Wall"
            addFor(sub, getText(key), t)
        end
    end
end

Events.OnFillWorldObjectContextMenu.Add(onFillMenu)
