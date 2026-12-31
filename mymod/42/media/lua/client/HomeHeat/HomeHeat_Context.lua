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

-- Heaters this player may use on the nearest tile that has any (one tile
-- can hold several: high and low, or one per wall in a corner). Vents in unclaimed buildings or
-- someone else's safehouse are ignored, and so are ones on the outside
-- of a wall, since they can't heat anything.
local function findNearbyHeaters(player)
    local cell = getCell()
    local px, py, pz = player:getX(), player:getY(), math.floor(player:getZ())
    local best, bestDist = {}, nil

    for dx = -SCAN_RADIUS, SCAN_RADIUS do
        for dy = -SCAN_RADIUS, SCAN_RADIUS do
            local x, y = math.floor(px) + dx, math.floor(py) + dy
            local sq = cell:getGridSquare(x, y, pz)
            if sq and not sq:isOutside() then
                local dist = (x + 0.5 - px) ^ 2 + (y + 0.5 - py) ^ 2
                if not bestDist or dist < bestDist then
                    local found = {}
                    local objs = sq:getObjects()
                    for i = 0, objs:size() - 1 do
                        local obj = objs:get(i)
                        if HomeHeat_Util.isHeater(obj) then table.insert(found, obj) end
                    end
                    if #found > 0 and HomeHeat_Util.mayUse(player, sq) then
                        best, bestDist = found, dist
                    end
                end
            end
        end
    end

    return best
end

-- Only used to tell heaters on the same tile apart. A vent facing south
-- hangs on the north wall, and so on.
local WALL_BY_FACING = { S = "North Wall", E = "West Wall", N = "South Wall", W = "East Wall" }

local function describe(isoObject)
    local props = isoObject:getSprite():getProperties()
    local height = props:has("IsHigh") and "Upper" or "Lower"
    local wall = WALL_BY_FACING[props:get("Facing")]
    return wall and (height .. ", " .. wall) or height
end

local function OnFillWorldObjectContextMenu(playerNum, context, worldobjects, test)
    if test then return end

    local player = getSpecificPlayer(playerNum)
    if not player then return end

    local heaters = findNearbyHeaters(player)
    for _, isoObject in ipairs(heaters) do
        local label = "Home Heat Settings"
        if #heaters > 1 then label = label .. " (" .. describe(isoObject) .. ")" end

        local option = context:addOption(label, worldobjects, function()
            HomeHeat_UI.open(player, isoObject)
        end)

        if not HomeHeat_Util.hasPower(isoObject:getSquare()) then
            option.notAvailable = true
            local tip = ISWorldObjectContextMenu.addToolTip()
            tip.description = "This vent needs power to work as a heater."
            option.toolTip = tip
        end
    end
end

Events.OnFillWorldObjectContextMenu.Add(OnFillWorldObjectContextMenu)
