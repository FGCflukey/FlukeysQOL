-- HomeHeat_Context.lua
-- Right-click menu entry for heater vents in your safehouse.
--
-- Doesn't rely on `worldobjects` (vanilla's own right-click candidate
-- list) at all -- confirmed by testing that vanilla's hit-testing for
-- wall-mounted, directional moveables only offers them as a click
-- candidate from the one tile the sprite visually projects into (its
-- "front"), not from tiles beside it along the same wall. Scanning the
-- surrounding tiles directly works from any of them.

local SCAN_RADIUS = 1

-- Nearest heater this player may use. Vents in unclaimed buildings or
-- someone else's safehouse are ignored, and so are ones on the outside
-- of a wall, since they can't heat anything.
local function findNearbyHeater(player)
    local cell = getCell()
    local px, py, pz = player:getX(), player:getY(), math.floor(player:getZ())
    local best, bestDist

    for dx = -SCAN_RADIUS, SCAN_RADIUS do
        for dy = -SCAN_RADIUS, SCAN_RADIUS do
            local x, y = math.floor(px) + dx, math.floor(py) + dy
            local sq = cell:getGridSquare(x, y, pz)
            if sq and not sq:isOutside() then
                local objs = sq:getObjects()
                for i = 0, objs:size() - 1 do
                    local obj = objs:get(i)
                    if HomeHeat_Util.isHeater(obj) and HomeHeat_Util.mayUse(player, sq) then
                        local dist = (x + 0.5 - px) ^ 2 + (y + 0.5 - py) ^ 2
                        if not best or dist < bestDist then
                            best, bestDist = obj, dist
                        end
                    end
                end
            end
        end
    end

    return best
end

local function OnFillWorldObjectContextMenu(playerNum, context, worldobjects, test)
    if test then return end

    local player = getSpecificPlayer(playerNum)
    if not player then return end

    local isoObject = findNearbyHeater(player)
    if not isoObject then return end

    local option = context:addOption("Home Heat Settings", worldobjects, function()
        HomeHeat_UI.open(player, isoObject)
    end)

    if not HomeHeat_Util.hasPower(isoObject:getSquare()) then
        option.notAvailable = true
        local tip = ISWorldObjectContextMenu.addToolTip()
        tip.description = "This vent needs power to work as a heater."
        option.toolTip = tip
    end
end

Events.OnFillWorldObjectContextMenu.Add(OnFillWorldObjectContextMenu)
