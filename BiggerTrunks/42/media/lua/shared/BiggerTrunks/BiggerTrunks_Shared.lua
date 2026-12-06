------------------------------------------------------------
-- Bigger Trunks - shared rules (client and server)
--
-- How a vehicle trunk's size works in B42 (checked in projectzomboid.jar):
--  * The trunk's capacity lives on its ItemContainer, which is NOT saved.
--    Every time a vehicle loads, the game rebuilds it from the trunk's part
--    item (InventoryItem maxCapacity, which IS saved and sent to clients),
--    scaled down by condition when the part says conditionAffectsCapacity.
--  * So the server sets the part item's maxCapacity and lets vanilla's own
--    doInventoryItemStats() rebuild the container: the size then survives
--    reloads, reaches every client, and keeps vanilla's damage rule.
--  * Two cases the part item can't carry, which need the container set
--    directly (server) and mirrored on clients:
--      - a cargo part with no part item;
--      - "TrailerTrunk": vanilla setCondition() hard-resets its capacity to
--        max(80, condition) on every load and every condition change.
--  * The vehicle script's own capacity can't be read from Lua on a live
--    server (reflection is debug-only), so a part's normal size is recorded
--    in ModData the first time it is seen, and on the part item too so it
--    travels with an uninstalled trunk.
--  * The game caps any vehicle container at 1000 (ItemContainer.getCapacity).
------------------------------------------------------------

BiggerTrunks = BiggerTrunks or {}

local DEBUG = false
function BiggerTrunks.dbg(side, msg)
    if DEBUG then print("[BiggerTrunks:" .. tostring(side) .. "] " .. tostring(msg)) end
end

BiggerTrunks.KEY_BASE   = "BT_Base"     -- normal (unboosted) capacity
BiggerTrunks.KEY_TARGET = "BT_Target"   -- capacity this mod last applied
BiggerTrunks.GAME_CAP   = 1000

BiggerTrunks.MULTIPLIERS = { 1, 1.5, 2, 3, 4, 5, 10 }

-- Part ids are matched case-insensitively. A part counts as cargo when its id
-- contains one of INCLUDE and none of EXCLUDE. Checked against every vehicle
-- script installed (vanilla, KI5, H3, semi trucks, Backcountry, motorhome).
local INCLUDE = { "trunk", "truckbed" }
local EXCLUDE = {
    "glovebox", "seat", "door", "animal", "roof", "rack", "saddle",
    "toolbox", "gastank", "tire", "extra",
}

local function sandbox()
    return SandboxVars and SandboxVars.BiggerTrunks or {}
end

function BiggerTrunks.getMultiplier()
    local opt = tonumber(sandbox().Multiplier) or 3
    return BiggerTrunks.MULTIPLIERS[opt] or 2
end

function BiggerTrunks.getMaxBoostedSize()
    return tonumber(sandbox().MaxBoostedSize) or 200
end

function BiggerTrunks.getMaxCapacity()
    local cap = tonumber(sandbox().MaxCapacity) or BiggerTrunks.GAME_CAP
    return math.min(cap, BiggerTrunks.GAME_CAP)
end

-- True for trunks and cargo beds; false for seats, glove boxes, racks etc.
function BiggerTrunks.isCargoPart(part)
    if not part or not part:getItemContainer() then return false end
    local seat = part:getContainerSeatNumber()
    if seat and seat >= 0 then return false end

    local id = string.lower(tostring(part:getId() or ""))
    local hit = false
    for _, word in ipairs(INCLUDE) do
        if id:find(word, 1, true) then hit = true; break end
    end
    if not hit then return false end
    for _, word in ipairs(EXCLUDE) do
        if id:find(word, 1, true) then return false end
    end
    return true
end

-- Capacity a cargo part with this normal size should have now.
function BiggerTrunks.targetFor(base)
    base = tonumber(base)
    if not base or base <= 0 then return nil end
    local mult = BiggerTrunks.getMultiplier()
    if mult <= 1 or base > BiggerTrunks.getMaxBoostedSize() then
        return base
    end
    local target = math.floor(base * mult + 0.5)
    target = math.min(target, BiggerTrunks.getMaxCapacity())
    return math.max(target, base)   -- a low MaxCapacity never shrinks a trunk
end

-- Loaded vehicles as an ArrayList. IsoCell:getVehicles() is a java Set in
-- B42 (no get(i)), so copy it the way vanilla copies sets (ArrayList:addAll,
-- see ISDesignationAnimalZoneUI). The copy also can't change mid-loop.
function BiggerTrunks.getLoadedVehicles()
    local cell = getCell()
    local set = cell and cell:getVehicles() or nil
    if not set then return nil end
    local list = ArrayList.new()
    list:addAll(set)
    return list
end

-- Parts whose container size the part item can't carry (see top of file).
function BiggerTrunks.needsDirectCapacity(part)
    return part:getInventoryItem() == nil or part:getId() == "TrailerTrunk"
end
