------------------------------------------------------------
-- Bigger Trunks - server (also runs in single player)
--
-- The server alone decides trunk sizes. It enlarges every cargo part of a
-- vehicle when the vehicle is created or loaded (OnSpawnVehicleEnd fires for
-- both: it is at the end of BaseVehicle.createPhysics), and re-checks all
-- loaded vehicles every ten game minutes to catch sandbox changes, swapped
-- trunk parts and the vanilla trailer-trunk reset (see BiggerTrunks_Shared).
------------------------------------------------------------
if isClient() then return end

require "BiggerTrunks/BiggerTrunks_Shared"

local BT = BiggerTrunks
local function dbg(msg) BT.dbg("server", msg) end

-- The normal (unboosted) capacity of a cargo part, or nil if unknown.
-- The part item's record wins: it travels with a trunk that is uninstalled
-- and fitted to another vehicle.
local function getBase(part, item)
    local imd = item and item:getModData() or nil
    local base = imd and tonumber(imd[BT.KEY_BASE]) or nil
    if base then return base end

    local pmd = part:getModData()
    base = tonumber(pmd[BT.KEY_BASE])
    if base then return base end

    -- A trunk already enlarged by an older storage mod keeps its original
    -- size under this key; use it so the enlargement isn't applied twice.
    base = tonumber(pmd.EVSB42_OriginalCapacity)
    if base and base > 0 then return base end

    -- First time this part is seen: whatever it holds now is its normal size.
    if item and item:getMaxCapacity() > 0 then
        return item:getMaxCapacity()
    end
    local cap = part:getContainerCapacity()
    if cap and cap > 0 then return cap end
    return nil
end

-- Returns true if anything about this part changed.
local function applyPart(vehicle, part)
    local item = part:getInventoryItem()
    local base = getBase(part, item)
    if not base then return false end
    local target = BT.targetFor(base)
    if not target then return false end

    local pmd = part:getModData()
    local imd = item and item:getModData() or nil

    -- A normal-sized part this mod never touched: leave it completely alone.
    if target == base and pmd[BT.KEY_TARGET] == nil then return false end

    local mdChanged = false
    if tonumber(pmd[BT.KEY_BASE]) ~= base or tonumber(pmd[BT.KEY_TARGET]) ~= target then
        pmd[BT.KEY_BASE] = base
        pmd[BT.KEY_TARGET] = target
        mdChanged = true
    end
    if imd and tonumber(imd[BT.KEY_BASE]) ~= base then
        imd[BT.KEY_BASE] = base
    end

    -- Part item: set its max capacity and let vanilla rebuild the container
    -- (same call vanilla's own repair code makes). Saved and synced with the item.
    local itemChanged = false
    if item and item:getMaxCapacity() ~= target then
        item:setMaxCapacity(target)
        part:doInventoryItemStats(item, part:getMechanicSkillInstaller())
        itemChanged = true
    end

    -- No part item, or a vanilla trailer trunk: set the container directly.
    local directChanged = false
    if BT.needsDirectCapacity(part) and part:getContainerCapacity() ~= target then
        part:setContainerCapacity(target)
        directChanged = true
    end

    if isServer() then
        if itemChanged then vehicle:transmitPartItem(part) end
        if mdChanged or itemChanged then vehicle:transmitPartModData(part) end
    end

    local changed = mdChanged or itemChanged or directChanged
    if changed then
        dbg(tostring(vehicle:getScriptName()) .. " #" .. tostring(vehicle:getId())
            .. " " .. tostring(part:getId()) .. ": normal=" .. base .. " now=" .. target
            .. " (container " .. tostring(part:getContainerCapacity())
            .. ", item=" .. tostring(item ~= nil) .. ")")
    end
    return changed
end

function BT.processVehicle(vehicle)
    if not vehicle then return end
    for i = 0, vehicle:getPartCount() - 1 do
        local part = vehicle:getPartByIndex(i)
        if BT.isCargoPart(part) then
            applyPart(vehicle, part)
        end
    end
end

local function sweepLoadedVehicles(reason)
    local cell = getCell()
    local vehicles = cell and cell:getVehicles() or nil
    if not vehicles then
        dbg("sweep (" .. reason .. "): no cell/vehicle list available")
        return
    end
    local count = vehicles:size()
    for i = 0, count - 1 do
        BT.processVehicle(vehicles:get(i))
    end
    dbg("sweep (" .. reason .. "): checked " .. count .. " loaded vehicles, x"
        .. BT.getMultiplier() .. ", boost up to " .. BT.getMaxBoostedSize()
        .. ", cap " .. BT.getMaxCapacity())
end

Events.OnSpawnVehicleEnd.Add(function(vehicle) BT.processVehicle(vehicle) end)
Events.EveryTenMinutes.Add(function() sweepLoadedVehicles("10 min") end)
Events.OnGameStart.Add(function() sweepLoadedVehicles("game start") end)
if Events.OnServerStarted then
    Events.OnServerStarted.Add(function() sweepLoadedVehicles("server start") end)
end
