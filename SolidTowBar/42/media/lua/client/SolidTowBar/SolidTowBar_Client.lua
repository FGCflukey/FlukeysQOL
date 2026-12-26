------------------------------------------------------------
-- Solid Tow Bar - client
-- Car-to-car towing uses the trailer hitch instead of the rope.
--
-- Checked in projectzomboid.jar (BaseVehicle.addPointConstraint):
--  * If either script name contains "Trailer" the two hitch points are locked
--    together (6DoF hitch). Otherwise they get a 1.5 tile rope, which does not
--    stop the towed car from rolling into the one in front.
--  * Only that name decides. So the hitch is remade with a "Trailer" name set
--    for the length of that one call, then the real name is put back.
--  * Hitch points sit at the bumpers, so the rear car's point is moved forward
--    by the bar length (and levelled with the front car's) for the same call.
--  * The connection only exists on clients. The one that matters belongs to the
--    game running both cars' physics (the driver's), so only that one acts.
--  * The game can remake the rope later (seat change, reconnect, reload), and
--    Lua can't ask which kind is in use. It is noticed by: physics becoming
--    ours, isAttachingTrailer() coming back on, or the gap being wrong.
------------------------------------------------------------

SolidTowBar = SolidTowBar or {}

local DEBUG = false
local function dbg(msg)
    if DEBUG then print("[SolidTowBar] " .. tostring(msg)) end
end

local TEMP_NAME    = "Base.TrailerSolidTowBar"  -- only has to contain "." and "Trailer"
local CHECK_MS     = 250
local HARDEN_MS    = 1900    -- the game stiffens a new hitch after 2 seconds
local SETTLE_MS    = 4000    -- leave a new hitch alone this long before measuring it
local GAP_ERROR    = 0.35    -- tiles off the expected spot = not on the bar
local BAD_CHECKS   = 3       -- in a row
local MAX_REDOS    = 5       -- give up on gap repairs after this many without a good reading
local MIN_UPRIGHT  = 0.8
local MAX_LEVEL    = 0.8     -- tiles of height the bar may make up for
local FLOOR_HEIGHT = 2.44949 -- physics height of one floor

-- W900 trucks bring their own towing
local SKIP_NAMES = { "SemiTruck", "W900" }

local tows = {}              -- [id of the towing vehicle] = state
local nextCheck = 0

local function barLength()
    local opts = SandboxVars and SandboxVars.SolidTowBar
    return tonumber(opts and opts.BarLength) or 1.0
end

local function nameHas(vehicle, text)
    return string.find(vehicle:getScriptName(), text, 1, true) ~= nil
end

local function isSkipped(vehicle)
    if nameHas(vehicle, "Trailer") then return true end
    for _, text in ipairs(SKIP_NAMES) do
        if nameHas(vehicle, text) then return true end
    end
    return false
end

-- Is this game running the physics of both cars?
local function isOurs(a, b)
    return not isClient() or (a:isLocalPhysicSim() and b:isLocalPhysicSim())
end

-- Which car is in front (hooked by its rear) and which follows (hooked by its front).
-- nil when hooked rear-to-rear or front-to-front: the hitch only swings 90 degrees each way.
local function findEnds(a, b)
    local attA, attB = a:getTowAttachmentSelf(), b:getTowAttachmentSelf()
    if not attA or not attB then return nil end
    local pa = a:getTowingLocalPos(attA, Vector3f.new())
    local pb = b:getTowingLocalPos(attB, Vector3f.new())
    if not pa or not pb then return nil end
    if pa:z() < 0 and pb:z() > 0 then
        return { front = a, frontAtt = attA, rear = b, rearAtt = attB }
    elseif pa:z() > 0 and pb:z() < 0 then
        return { front = b, frontAtt = attB, rear = a, rearAtt = attA }
    end
    return nil
end

-- Height of a hitch point, in tiles
local function hitchHeight(vehicle, att)
    local middle = vehicle:getWorldPos(0, 0, 0, Vector3f.new()):z()
    local point = vehicle:getTowingWorldPos(att, Vector3f.new()):z()
    return middle * FLOOR_HEIGHT + (point - middle)
end

-- Tiles between the front car's hitch and where the end of the bar is
local function gapError(ends, length)
    local p = ends.rear:getTowingLocalPos(ends.rearAtt, Vector3f.new())
    local tip = ends.rear:getWorldPos(p:x(), p:y(), p:z() + length, Vector3f.new())
    local hitch = ends.front:getTowingWorldPos(ends.frontAtt, Vector3f.new())
    local dx, dy = tip:x() - hitch:x(), tip:y() - hitch:y()
    return math.sqrt(dx * dx + dy * dy)
end

-- Upright and pointing roughly the same way, so the hitch won't yank them around
local function canConnect(ends)
    if ends.front:getUpVectorDot() < MIN_UPRIGHT or ends.rear:getUpVectorDot() < MIN_UPRIGHT then
        return false
    end
    local f = ends.front:getForwardVector(Vector3f.new())
    local r = ends.rear:getForwardVector(Vector3f.new())
    return f:x() * r:x() + f:z() * r:z() > 0.1
end

-- Is a player here still busy hooking this car up? The bar moves the cars a little, and
-- Tow From Vehicle's attach action (driver's seat) cancels and unhooks if the car moves.
local function isBeingHooked(a)
    for i = 0, getNumActivePlayers() - 1 do
        local player = getSpecificPlayer(i)
        local queue = player and ISTimedActionQueue.getTimedActionQueue(player)
        local action = queue and queue.queue and queue.queue[1]
        if action and action.attachmentA and action.vehicleA == a then return true end
    end
    return false
end

local function connect(a, b, ends, length)
    local attachment = ends.rear:getScript():getAttachmentById(ends.rearAtt)
    if not attachment then return false end

    local level = hitchHeight(ends.front, ends.frontAtt) - hitchHeight(ends.rear, ends.rearAtt)
    level = math.max(-MAX_LEVEL, math.min(MAX_LEVEL, level))

    local attA, attB = a:getTowAttachmentSelf(), b:getTowAttachmentSelf()
    local offset = attachment:getOffset()
    local x, y, z = offset:x(), offset:y(), offset:z()
    local name = ends.rear:getScriptName()

    -- Both changes are undone right below, also if the call fails
    local ok, err = pcall(function()
        offset:set(x, y + level, z + length)
        ends.rear:setScriptName(TEMP_NAME)
        a:addPointConstraint(getPlayer(), b, attA, attB)
    end)
    ends.rear:setScriptName(name)
    offset:set(x, y, z)

    if not ok then
        dbg("connect FAILED: " .. tostring(err))
        return false
    end
    dbg("bar on: " .. ends.front:getScriptName() .. " pulls " .. name
        .. " length=" .. tostring(length) .. " level=" .. string.format("%.2f", level)
        .. " still towing=" .. tostring(a:getVehicleTowing() == b))
    return true
end

local function checkTow(a, b, now)
    local id = a:getId()
    local s = tows[id]
    if not s or s.a ~= a or s.b ~= b then
        s = { a = a, b = b, ours = false, redos = 0 }
        tows[id] = s
        dbg("tow found: " .. a:getScriptName() .. " -> " .. b:getScriptName()
            .. " (" .. tostring(a:getTowAttachmentSelf()) .. "/" .. tostring(b:getTowAttachmentSelf()) .. ")")
    end
    s.seen = now

    if not isOurs(a, b) then
        if s.ours then dbg("physics handed over, waiting") end
        s.ours = false
        return
    end

    local ends = findEnds(a, b)
    if not ends then
        if not s.toldRope then dbg("hooked rear-to-rear or front-to-front, rope kept") end
        s.toldRope = true
        return
    end

    local length = barLength()
    local reason = nil
    if not s.ours then
        reason = "new or physics now ours"
        s.redos = 0
    elseif a:isAttachingTrailer() then
        if s.hard then reason = "game remade the connection" end
    elseif not s.hard then
        if now - s.softSince < HARDEN_MS then
            -- The attach action ending cancels the stiffening; start it again
            a:beginAttachingTrailer()
            s.softSince = now
            dbg("stiffening restarted")
        else
            s.hard = true
            dbg("bar stiff, gap error=" .. string.format("%.2f", gapError(ends, length)))
        end
    end

    if not reason and s.hard and now - s.connectedAt > SETTLE_MS then
        local err = gapError(ends, length)
        if err <= GAP_ERROR then
            s.bad = 0
            s.redos = 0
        else
            s.bad = s.bad + 1
            if s.bad >= BAD_CHECKS and s.redos < MAX_REDOS then
                s.redos = s.redos + 1
                reason = "gap off by " .. string.format("%.2f", err) .. ", redo " .. tostring(s.redos)
            end
        end
    end

    if not reason then return end
    if isBeingHooked(a) then
        if not s.toldHooking then dbg("waiting for the attach action to finish") end
        s.toldHooking = true
        return
    end
    s.toldHooking = false
    if not canConnect(ends) then
        if not s.toldWait then dbg("tipped or too sharp an angle, waiting") end
        s.toldWait = true
        return
    end
    s.toldWait = false
    dbg("connecting: " .. reason)
    -- Marked as ours even if it failed, so a failure can't repeat four times a second
    connect(a, b, ends, length)
    s.ours = true
    s.hard = false
    s.bad = 0
    s.softSince = now
    s.connectedAt = now
end

local function onTick()
    local now = getTimestampMs()
    if now < nextCheck then return end
    nextCheck = now + CHECK_MS

    local cell = getCell()
    if not cell then return end
    local vehicles = ArrayList.new()    -- getVehicles() is a Set, no get(i)
    vehicles:addAll(cell:getVehicles())
    for i = 0, vehicles:size() - 1 do
        local a = vehicles:get(i)
        local b = a:getVehicleTowing()
        if b and not a:isRemovedFromWorld() and not b:isRemovedFromWorld()
                and not isSkipped(a) and not isSkipped(b) then
            checkTow(a, b, now)
        end
    end

    local gone = {}
    for id, s in pairs(tows) do
        if s.seen ~= now then table.insert(gone, id) end
    end
    for _, id in ipairs(gone) do
        tows[id] = nil
        dbg("tow ended, vehicle " .. tostring(id))
    end
end

Events.OnTick.Add(onTick)
