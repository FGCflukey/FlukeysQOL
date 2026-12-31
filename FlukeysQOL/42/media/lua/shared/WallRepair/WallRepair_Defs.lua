-- shared/WallRepair/WallRepair_Defs.lua
--
-- Patch Wall Cracks: shared rules used by the client menu/action and the
-- server handler.
--
-- How cracks exist in the world: when the map loads, every tile flagged
-- WallOverlay (cracks, grime, graffiti...) is ATTACHED to the wall on that
-- edge as an attached sprite (or to a window/garage door if there is no
-- wall). Removing one = RemoveAttachedAnim on that wall + send the change
-- to clients, which is exactly how the game's own Clean Graffiti and
-- Remove Wall Vines work. Attached sprites are saved with the wall, so the
-- repair is permanent.
--
-- Grime is NOT handled here: the game's own "Clean Stains" option already
-- removes wall grime (it shows when you carry bleach/cleaning liquid AND a
-- sponge, dish cloth or mop).
--
-- Interior vs exterior: decided by the wall's own square. A wall's
-- overlays show on the face of the square it belongs to, so a wall on a
-- square inside a room is an interior face, otherwise it's exterior.
--   interior -> Bucket of Plaster  + Plaster Trowel
--   exterior -> Bucket of Concrete + Plaster Trowel

WallRepair = WallRepair or {}

WallRepair.CRACK_PREFIX = "d_wallcracks"
WallRepair.XP = 3          -- Carpentry, per wall tile patched
WallRepair.TIME = 150      -- same ballpark as the game's plaster/clean actions
WallRepair.MAX_DIST = 3    -- server-side reach check, in tiles

local function spriteName(inst)
    local p = inst and inst:getParentSprite()
    return p and p:getName() or nil
end

-- Number of crack sprites attached to this object.
function WallRepair.crackCount(obj)
    local list = obj and obj:getAttachedAnimSprite()
    if not list then return 0 end
    local n = 0
    for j = 0, list:size() - 1 do
        local name = spriteName(list:get(j))
        if name and luautils.stringStarts(name, WallRepair.CRACK_PREFIX) then n = n + 1 end
    end
    return n
end

-- Every object on this square that carries cracks: { {obj=, index=, count=}, ... }
function WallRepair.targetsOn(sq)
    local out = {}
    if not sq then return out end
    local objs = sq:getObjects()
    for i = 0, objs:size() - 1 do
        local o = objs:get(i)
        local n = WallRepair.crackCount(o)
        if n > 0 then table.insert(out, { obj = o, index = i, count = n }) end
    end
    return out
end

function WallRepair.isInterior(obj)
    local sq = obj and obj:getSquare()
    return sq ~= nil and sq:getRoom() ~= nil
end

-- Which way the wall faces, for walking up to it. nil = unknown/corner.
function WallRepair.isNorth(obj)
    local props = obj and obj:getProperties()
    if not props then return nil end
    if props:has(IsoFlagType.WallNW) then return nil end
    if props:has(IsoFlagType.WallN) or props:has(IsoFlagType.WindowN) or props:has(IsoFlagType.DoorWallN) then return true end
    if props:has(IsoFlagType.WallW) or props:has(IsoFlagType.WindowW) or props:has(IsoFlagType.DoorWallW) then return false end
    return nil
end

local function notBroken(it) return not it:isBroken() end
local function hasUses(it) return it:getCurrentUses() > 0 end

function WallRepair.findTrowel(inv)
    return inv:getFirstTagEvalRecurse(ItemTag.PLASTER_TROWEL, notBroken)
end

function WallRepair.findMaterial(inv, interior)
    return inv:getFirstTagEvalRecurse(interior and ItemTag.PLASTER_BUCKET or ItemTag.CONCRETE, hasUses)
end

-- Blocked if this wall (either side of it) is inside a safehouse the
-- player isn't allowed in. Your own and unclaimed buildings are fine.
function WallRepair.safehouseBlocked(player, obj)
    local sq = obj and obj:getSquare()
    if not sq then return false end
    local squares = { sq }
    local north = WallRepair.isNorth(obj)
    local cell = getCell()
    if north ~= false then table.insert(squares, cell:getGridSquare(sq:getX(), sq:getY() - 1, sq:getZ())) end
    if north ~= true then table.insert(squares, cell:getGridSquare(sq:getX() - 1, sq:getY(), sq:getZ())) end
    for _, s in ipairs(squares) do
        if s then
            local safe = SafeHouse.isSafeHouse(s, nil, false)
            if safe and not safe:playerAllowed(player) then return true end
        end
    end
    return false
end

-- Can this player patch this wall right now? true, or false + reason key.
function WallRepair.canPatch(player, obj)
    if WallRepair.crackCount(obj) == 0 then return false, "NoCracks" end
    if WallRepair.safehouseBlocked(player, obj) then return false, "Safehouse" end
    local inv = player:getInventory()
    if not WallRepair.findTrowel(inv) then return false, "NeedTrowel" end
    if not WallRepair.findMaterial(inv, WallRepair.isInterior(obj)) then
        return false, WallRepair.isInterior(obj) and "NeedPlaster" or "NeedConcrete"
    end
    return true
end
