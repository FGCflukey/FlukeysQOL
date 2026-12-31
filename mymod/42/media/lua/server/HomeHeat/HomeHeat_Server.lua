-- HomeHeat_Server.lua
-- Server-authoritative state for HomeHeat heaters. The client only ever
-- requests a change; this is the only place that actually writes it,
-- after re-validating everything itself.
--
-- State lives in the vent's own modData (on, presetKey). A vent nobody
-- has touched has neither, which reads as off + default preset, so
-- nothing is written to vents that are just part of the map.

if isClient() then return end

local MAX_DISTANCE = 3

local function findHeaterAt(x, y, z, spriteName)
    local square = getCell():getGridSquare(x, y, z)
    if not square then return nil, nil end

    local objects = square:getObjects()
    for i = 0, objects:size() - 1 do
        local obj = objects:get(i)
        if HomeHeat_Util.isHeater(obj) and HomeHeat_Util.spriteName(obj) == spriteName then
            return obj, square
        end
    end
    return nil, square
end

local function fail(player, reason)
    sendServerCommand(player, "HomeHeat", "stateResult", { success = false, reason = reason })
end

-----------------------------------------------------
-- CLIENT COMMAND HANDLER
-----------------------------------------------------
local function OnClientCommand(module, command, player, args)
    if module ~= "HomeHeat" then return end
    if command ~= "setState" then return end
    if not player or not args or not args.x or not args.y or not args.z then return end

    local isoObject, square = findHeaterAt(args.x, args.y, args.z, args.sprite)
    if not isoObject
        or math.abs(player:getX() - args.x) > MAX_DISTANCE
        or math.abs(player:getY() - args.y) > MAX_DISTANCE
        or math.floor(player:getZ()) ~= args.z then
        return fail(player, "missing")
    end

    if not HomeHeat_Util.mayUse(player, square) then
        return fail(player, "safehouse")
    end

    local on = args.on == true
    local preset = HomeHeat_Util.presetByKey(args.presetKey) or HomeHeat_Util.presetByKey(HomeHeat_Util.DEFAULT_PRESET)

    if on and not HomeHeat_Util.hasPower(square) then
        return fail(player, "power")
    end

    if on and square:isOutside() then
        return fail(player, "outside")
    end

    local modData = isoObject:getModData()
    modData.on = on
    modData.presetKey = preset.key
    isoObject:transmitModData()

    sendServerCommand(player, "HomeHeat", "stateResult", { success = true })
end
Events.OnClientCommand.Add(OnClientCommand)
