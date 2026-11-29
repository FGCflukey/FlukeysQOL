if isClient() then return end

local DEBUG = false
local function dbg(msg) if DEBUG then print("[CarKeyCraft:Server] " .. tostring(msg)) end end

local Commands = {}

-- Which vehicle the player is cutting for, re-checked here (never trusts
-- the client): in the driver's seat with the engine off, or standing next
-- to it (cars, trailers, campers).
local function resolveVehicle(player, args)
    local seated = player:getVehicle()
    if seated then
        if not seated:isDriver(player) then return nil, "not the driver" end
        if seated:isEngineStarted() or seated:isEngineRunning() then return nil, "engine running" end
        return seated
    end
    local vehicle = getVehicleById(tonumber(args.vehicle) or -1)
    if not vehicle then return nil, "vehicle not found" end
    if not CarKeyCraft.isNear(player, vehicle) then return nil, "too far from vehicle" end
    return vehicle
end

function Commands.cutKey(player, args)
    local who = tostring(player:getUsername())
    local vehicle, why = resolveVehicle(player, args)
    if not vehicle then
        dbg("cutKey rejected for " .. who .. ": " .. why)
        return
    end
    if not CarKeyCraft.claimAllows(player, vehicle) then
        dbg("cutKey rejected for " .. who .. ": vehicle " .. tostring(vehicle:getId()) .. " is claimed by someone else")
        player:Say("Someone has claimed this vehicle.")
        return
    end
    if not CarKeyCraft.meetsCutSkill(player) then
        dbg("cutKey rejected for " .. who .. ": insufficient skill")
        return
    end

    local blank = CarKeyCraft.getKeyBlank(player)
    if not blank then
        dbg("cutKey rejected for " .. who .. ": no key blank")
        return
    end
    if not CarKeyCraft.getCutTool(player) then
        dbg("cutKey rejected for " .. who .. ": no cutting tool")
        return
    end

    local key = vehicle:createVehicleKey()
    if not key then
        dbg("cutKey rejected for " .. who .. ": createVehicleKey returned nil")
        player:Say("Couldn't make a key for this vehicle...")
        return
    end

    local inv = player:getInventory()

    -- blank was located via getFirstTypeRecurse(), so it may actually
    -- live inside a nested container (e.g. a backpack) rather than the
    -- top-level inventory -- removing it from the wrong container is a
    -- silent no-op, so remove it from wherever it actually is.
    local blankContainer = blank:getContainer() or inv
    blankContainer:Remove(blank)
    sendRemoveItemFromContainer(blankContainer, blank)

    inv:AddItem(key)
    key:syncItemFields()
    sendAddItemToContainer(inv, key)

    player:getXp():AddXP(Perks.MetalWelding, 25)
    dbg("cut key for vehicle " .. tostring(vehicle:getId()) .. " (" .. tostring(vehicle:getScriptName()) .. ") for " .. who)
end

local function OnClientCommand(module, command, player, args)
    if module ~= "CarKeyCraft" then return end
    if Commands[command] then
        Commands[command](player, args or {})
    end
end

Events.OnClientCommand.Add(OnClientCommand)
