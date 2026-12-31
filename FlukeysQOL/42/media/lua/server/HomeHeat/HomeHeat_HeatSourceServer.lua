-- HomeHeat_HeatSourceServer.lua
-- Server-side counterpart to the client's HomeHeat_HeatSource.lua.
--
-- The client-side IsoHeatSource we already create is what drives the
-- local ambient-temperature HUD reading, and that part was confirmed
-- working. But the actual body-temperature/cold-moodle simulation is
-- server-authoritative in MP and only reads heat sources the SERVER
-- itself knows about -- a client-only IsoHeatSource is invisible to
-- it. Vanilla's own precedent (campfires) creates its heat-emitting
-- object server-side, in server/Camping/SCampfireGlobalObject.lua,
-- gated by server/Camping/SCampfireSystem.lua's "if isClient() then
-- return end" -- the client there never builds its own heat source at
-- all, it only mirrors replicated state. This file closes that same
-- gap for HomeHeat: without it, standing next to a radiator can show
-- a warm local temperature reading while the character still shows
-- cold hands/feet and the cold moodle, because the server-side body-
-- warmth calculation never found a heat source to factor in.

-- CONFIRMED ROOT CAUSE (2026-09-17): this file never actually had the
-- "if isClient() then return end" guard its own comment above
-- describes as the pattern to follow -- it was missing entirely, so
-- this "server-side" file has been running on the CLIENT too the
-- whole time. That means client and server were each maintaining
-- their own completely independent knownRadiators registry and each
-- independently deciding which heat sources were active, with no
-- coordination between them at all -- confirmed live by server and
-- client logs reporting different active-heat-source counts at
-- nearly the same world-age timestamp. This single missing guard
-- explains the original "warm thermometer, still cold" report and
-- every inconsistent reading since. Added below now.
if isClient() then return end

-- TEMPORARY debug logging -- added 2026-09-17 to catch the above
-- report. Logs every state transition (created/removed/why) plus a
-- periodic heartbeat. Safe to remove once confirmed stable with the
-- isClient() guard now in place.
local DEBUG = false
local function dbg(msg) if DEBUG then print("[HomeHeat:HeatSourceServer] " .. tostring(msg)) end end

local knownRadiators = {} -- HomeHeat_Util.makeKey(obj) -> { isoObject, key, heatsrc }
local heartbeatCounter = 0

local function dropHeat(entry, why)
    if entry.heatsrc then
        dbg("REMOVED heat source for " .. tostring(entry.key) .. " -- " .. why)
        getCell():removeHeatSource(entry.heatsrc)
        entry.heatsrc = nil
    end
end

local function register(isoObject)
    if not HomeHeat_Util.isHeater(isoObject) then return end
    local k = HomeHeat_Util.makeKey(isoObject)
    local existing = knownRadiators[k]
    if existing then
        if existing.isoObject == isoObject then return end
        dropHeat(existing, "replaced by a new object on the same spot")
    end
    knownRadiators[k] = { isoObject = isoObject, key = k }
    dbg("Registered new radiator at " .. k)
end

Events.OnObjectAdded.Add(register)

-----------------------------------------------------
-- Active fallback scan around every connected player -- same
-- reasoning as the client-side scan: OnObjectAdded alone doesn't
-- reliably catch a radiator that already existed before a player
-- connected/reconnected or before the server itself restarted.
-----------------------------------------------------
local SCAN_RADIUS = HomeHeat_Util.HEAT_RADIUS + 4

local function scanForRadiators()
    local cell = getCell()
    local players = getOnlinePlayers()

    for i = 0, players:size() - 1 do
        local player = players:get(i)
        if player then
            local px = math.floor(player:getX())
            local py = math.floor(player:getY())
            local pz = player:getZ()

            for dx = -SCAN_RADIUS, SCAN_RADIUS do
                for dy = -SCAN_RADIUS, SCAN_RADIUS do
                    local sq = cell:getGridSquare(px + dx, py + dy, pz)
                    if sq then
                        local objs = sq:getObjects()
                        for j = 0, objs:size() - 1 do
                            register(objs:get(j))
                        end
                    end
                end
            end
        end
    end
end

-----------------------------------------------------
-- Sync one radiator's server-side heat source to its current
-- modData (on/preset) and power state. Returns false if the
-- entry is stale and should be dropped from the registry.
-----------------------------------------------------
local function updateOne(entry)
    if HomeHeat_Util.isStale(entry) then
        dropHeat(entry, "picked up, rotated or unloaded")
        return false
    end

    local isoObject = entry.isoObject
    local square = isoObject:getSquare()

    local modData = isoObject:getModData()
    local on = modData.on == true
    -- Only heats indoors, with power, in a claimed safehouse.
    local active = on and HomeHeat_Util.canHeat(square)

    if active then
        local preset = HomeHeat_Util.presetByKey(modData.presetKey) or HomeHeat_Util.presetByKey(HomeHeat_Util.DEFAULT_PRESET)
        local temp = preset.tempC
        local radius = HomeHeat_Util.HEAT_RADIUS

        if not entry.heatsrc then
            entry.heatsrc = IsoHeatSource.new(isoObject:getX(), isoObject:getY(), isoObject:getZ(), radius, temp)
            getCell():addHeatSource(entry.heatsrc)
            dbg("CREATED heat source for " .. tostring(entry.key) .. " temp=" .. tostring(temp) .. " radius=" .. tostring(radius))
        else
            entry.heatsrc:setTemperature(temp)
            entry.heatsrc:setRadius(radius)
        end
    else
        dropHeat(entry, "on=" .. tostring(on) .. " power=" .. tostring(HomeHeat_Util.hasPower(square))
            .. " outside=" .. tostring(square:isOutside()) .. " claimed=" .. tostring(HomeHeat_Util.isClaimed(square)))
    end

    return true
end

-----------------------------------------------------
-- Runs on EveryOneMinute rather than OnTick: body warmth
-- doesn't need sub-second responsiveness.
-----------------------------------------------------
local function EveryOneMinute()
    -- Heartbeat every 30 calls (~30 in-game minutes) -- confirms this
    -- event keeps firing through a sleep time-skip at all, which is
    -- the single biggest unknown in the "warm thermometer, still cold
    -- after sleeping" report this is instrumenting.
    heartbeatCounter = heartbeatCounter + 1
    if heartbeatCounter >= 30 then
        heartbeatCounter = 0
        local tracked, active = 0, 0
        for _, entry in pairs(knownRadiators) do
            tracked = tracked + 1
            if entry.heatsrc then active = active + 1 end
        end
        -- getGameTime():getWorldAgeHours() is a real, widely-used vanilla
        -- call (e.g. server/Vehicles/Vehicles.lua) -- used here instead of
        -- guessing at an unconfirmed timestamp method.
        dbg("Heartbeat: tracking " .. tracked .. " radiator(s), " .. active
            .. " with an active heat source, at world age " .. tostring(getGameTime():getWorldAgeHours()) .. "h")
    end

    scanForRadiators()

    for k, entry in pairs(knownRadiators) do
        if not updateOne(entry) then
            knownRadiators[k] = nil
        end
    end
end

Events.EveryOneMinute.Add(EveryOneMinute)
