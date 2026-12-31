-- server/WallRepair/WallRepair_Server.lua
--
-- Patch Wall Cracks, server side. The client only walks over, plays the
-- animation and asks; the server re-checks everything and makes every
-- change itself:
--   * crack sprites removed from the wall + transmitUpdatedSpriteToClients
--     (the same call the game's own Clean Graffiti / Remove Wall Vines use)
--   * one use of plaster (interior) or concrete (exterior), UseAndSync
--   * a little Carpentry XP (addXp)

require "WallRepair/WallRepair_Defs"

local DEBUG = false
local function dbg(msg) if DEBUG then print("[WallRepair:Server] " .. tostring(msg)) end end

-- The client sends the object's index on the square plus the wall's own
-- sprite name; if the index has shifted, fall back to the first object
-- with that sprite that still has cracks.
local function findWall(sq, index, spriteName)
    local objs = sq:getObjects()
    local function matches(o)
        local s = o and o:getSprite()
        return s and s:getName() == spriteName and WallRepair.crackCount(o) > 0
    end
    if index and index >= 0 and index < objs:size() and matches(objs:get(index)) then
        return objs:get(index)
    end
    for i = 0, objs:size() - 1 do
        if matches(objs:get(i)) then return objs:get(i) end
    end
    return nil
end

local function patch(player, args)
    local who = tostring(player:getUsername())
    if not args or not args.x or not args.y or not args.z then dbg("Rejected: bad args from " .. who); return end

    local sq = getCell():getGridSquare(args.x, args.y, args.z)
    if not sq then dbg("Rejected: square not loaded for " .. who); return end

    local dx, dy = player:getX() - (args.x + 0.5), player:getY() - (args.y + 0.5)
    if math.abs(player:getZ() - args.z) > 0.5 or (dx * dx + dy * dy) > WallRepair.MAX_DIST * WallRepair.MAX_DIST then
        dbg("Rejected: " .. who .. " too far from wall at " .. args.x .. "," .. args.y .. "," .. args.z); return
    end

    local wall = findWall(sq, tonumber(args.index), args.sprite)
    if not wall then dbg("Rejected: no cracked wall '" .. tostring(args.sprite) .. "' at " .. args.x .. "," .. args.y .. "," .. args.z); return end

    local ok, why = WallRepair.canPatch(player, wall)
    if not ok then dbg("Rejected for " .. who .. ": " .. tostring(why)); return end

    local interior = WallRepair.isInterior(wall)
    local material = WallRepair.findMaterial(player:getInventory(), interior)

    -- Remove every crack sprite (backwards, so indexes stay valid)
    local list = wall:getAttachedAnimSprite()
    local removed = 0
    for j = list:size() - 1, 0, -1 do
        local p = list:get(j):getParentSprite()
        local name = p and p:getName()
        if name and luautils.stringStarts(name, WallRepair.CRACK_PREFIX) then
            wall:RemoveAttachedAnim(j)
            removed = removed + 1
        end
    end
    wall:transmitUpdatedSpriteToClients()

    material:UseAndSync()
    addXp(player, Perks.Woodwork, WallRepair.XP)

    dbg(who .. " patched " .. removed .. " crack(s) on " .. tostring(args.sprite) .. " at " .. args.x .. "," .. args.y .. "," .. args.z
        .. " (" .. (interior and "interior, plaster" or "exterior, concrete") .. "), +" .. WallRepair.XP .. " Carpentry XP")
end

local function OnClientCommand(module, command, player, args)
    if module ~= "WallRepair" or command ~= "patch" or not player then return end
    patch(player, args)
end

Events.OnClientCommand.Add(OnClientCommand)
dbg("loaded, listening for patch requests")
