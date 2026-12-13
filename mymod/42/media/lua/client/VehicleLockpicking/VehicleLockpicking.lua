require "VehicleLockpicking/VehicleLockpickTimedAction"

local DEBUG = false
local function dbg(msg) if DEBUG then print("[VehicleLockpicking:Client] " .. tostring(msg)) end end

-------------------------------------------------
-- Reliable recursive item search (42.20 safe)
-------------------------------------------------

local function findItemRecursive(container, itemTypes)
    if not container then return nil end

    if type(itemTypes) == "string" then
        itemTypes = { itemTypes }
    end

    -- direct check
    for _, t in ipairs(itemTypes) do
        local item = container:getFirstType(t)
        if item then return item end
    end

    -- nested containers
    local items = container:getItems()
    for i = 0, items:size() - 1 do
        local obj = items:get(i)
        if obj:IsInventoryContainer() then
            local found = findItemRecursive(obj:getItemContainer(), itemTypes)
            if found then return found end
        end
    end

    return nil
end

-------------------------------------------------
-- Tool checks (supports multitools)
-------------------------------------------------

local function hasTools(player)
    local inv = player:getInventory()

    -- Any of these count as the "tool"
    local tool = findItemRecursive(inv, {
        "Screwdriver",
        "Base.Multitool",
        "Base.SurvivorMultitool"
    })

    -- Paperclip still required
    local paperclip = findItemRecursive(inv, "Paperclip")

    return tool ~= nil and paperclip ~= nil
end

-------------------------------------------------
-- Detect locked vehicle door within reach of player
-------------------------------------------------

-- player:getNearVehicle() is a coarse "is there a vehicle roughly
-- nearby" check (same one vanilla's own general vehicle context menu
-- uses) -- on its own it doesn't confirm the player is actually close
-- enough to reach a SPECIFIC part, so the option used to show up for
-- any locked door on any car getNearVehicle() considered "near" (e.g.
-- another vehicle elsewhere in a garage), even a fair distance away.
-- vehicle:isInArea(part:getArea(), player) is the same real per-part
-- reachability check the server now enforces (see
-- VehicleLockpicking_Server.lua) -- checking it here too keeps the
-- menu option honest about what will actually be accepted.
local function getLockedVehicleDoor(player)
    local vehicle = player:getNearVehicle()
    if not vehicle then return nil, nil end

    local parts = {
        "DoorFrontLeft",
        "DoorFrontRight",
        "DoorRearLeft",
        "DoorRearRight"
    }

    for _, id in ipairs(parts) do
        local part = vehicle:getPartById(id)
        if part and part:getDoor() and part:getDoor():isLocked() then
            local area = part:getArea()
            if area and vehicle:isInArea(area, player) then
                return vehicle, part
            end
        end
    end

    return nil, nil
end

-------------------------------------------------
-- Context menu entry
-------------------------------------------------

local function onFillWorldObjectContextMenu(playerIndex, context, worldobjects, test)
    if test then return end

    local player = getSpecificPlayer(playerIndex)
    if not player then return end

    local vehicle, part = getLockedVehicleDoor(player)
    if not vehicle or not part then return end

    -- Carrying this vehicle's key (anywhere, bags included) means no lockpicking.
    local keyId = vehicle:getKeyId()
    local hasKey = keyId and keyId ~= -1 and player:getInventory():haveThisKeyId(keyId) or false
    if DEBUG then
        local script = vehicle:getScript()
        -- List every vehicle key the player carries (bags included) to compare key IDs
        local keys = player:getInventory():getAllTypeRecurse("Base.CarKey")
        local held = {}
        for i = 0, keys:size() - 1 do
            local k = keys:get(i)
            table.insert(held, tostring(k:getName()) .. "=" .. tostring(k:getKeyId()))
        end
        dbg("near vehicle id=" .. tostring(vehicle:getId())
            .. " script=" .. tostring(script and script:getFullName())
            .. " lockedPart=" .. tostring(part:getId())
            .. " keyId=" .. tostring(keyId)
            .. " hasKey=" .. tostring(hasKey)
            .. " keysInIgnition=" .. tostring(vehicle:isKeysInIgnition())
            .. " carriedKeys=[" .. table.concat(held, ", ") .. "]")
    end
    if hasKey then return end

    if not hasTools(player) then return end

    context:addOption(
        "Pick Vehicle Lock",
        worldobjects,
        function()
            ISTimedActionQueue.add(
                VehicleLockpickTimedAction:new(
                    player,
                    vehicle,
                    part,
                    ZombRand(6, 11) * 30
                )
            )
        end
    )
end

Events.OnFillWorldObjectContextMenu.Add(onFillWorldObjectContextMenu)
