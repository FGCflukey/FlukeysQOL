------------------------------------------------------------
-- Bigger Trunks - multiplayer client mirror
--
-- Most trunks need nothing here: the server's enlarged part item reaches the
-- client and the game rebuilds the container from it. Two kinds can't carry
-- their size that way (a cargo part with no part item, and vanilla's
-- TrailerTrunk, which the game resets on every load/condition change), so the
-- client copies the server's applied size from the part's ModData onto its
-- own container, for nearby vehicles about once a second. Display and
-- client-side checks only: the server keeps its own authoritative size.
------------------------------------------------------------
if not isClient() then return end

require "BiggerTrunks/BiggerTrunks_Shared"

local BT = BiggerTrunks
local function dbg(msg) BT.dbg("client", msg) end

local function mirrorVehicle(vehicle)
    if not vehicle then return end
    for i = 0, vehicle:getPartCount() - 1 do
        local part = vehicle:getPartByIndex(i)
        if BT.isCargoPart(part) and BT.needsDirectCapacity(part) then
            local target = tonumber(part:getModData()[BT.KEY_TARGET])
            if target and part:getContainerCapacity() ~= target then
                part:setContainerCapacity(target)
                dbg(tostring(vehicle:getScriptName()) .. " " .. tostring(part:getId())
                    .. ": mirrored server size " .. target)
            end
        end
    end
end

local TICKS = 60
local tick = 0
Events.OnTick.Add(function()
    tick = tick + 1
    if tick < TICKS then return end
    tick = 0
    local cell = getCell()
    local vehicles = cell and cell:getVehicles() or nil
    if not vehicles then return end
    for i = 0, vehicles:size() - 1 do
        mirrorVehicle(vehicles:get(i))
    end
end)

Events.OnSpawnVehicleEnd.Add(mirrorVehicle)
