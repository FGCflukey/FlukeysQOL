-- HomeHeat_Util.lua
-- Shared constants + helpers for HomeHeat: vanilla wall vents that work
-- as heaters inside a powered safehouse. Used by both client and server
-- so the two sides can never drift out of sync on what is a heater,
-- where it may run, or what the preset temperatures are.

HomeHeat_Util = {}

-----------------------------------------------------
-- PRESETS -- tempC is the IsoHeatSource's own radiated
-- source temperature, not the felt room temperature.
-- In-game testing on a cold snowy night showed a fairly
-- consistent ~7C gap between source temp and felt temp
-- at typical standing distance (nominal 15/20/24 read as
-- roughly 8/13/17), so these run well above the old
-- 15/20/24 figures to compensate.
-----------------------------------------------------
HomeHeat_Util.PRESETS = {
    { key = "cool", label = "Cool",   tempC = 22 },
    { key = "warm", label = "Normal", tempC = 28 },
    { key = "hot",  label = "Hot",    tempC = 34 },
}
HomeHeat_Util.DEFAULT_PRESET = "warm"

-- In-game testing confirmed heat propagation respects walls/room
-- boundaries (doesn't cross into an adjacent room through a dividing
-- wall, drops instantly at a doorway threshold) -- so a bigger radius
-- just fills the room more evenly rather than leaking into neighbours.
-- Bumped well past the old 7 on that basis; may still want further
-- tuning once tested against your actual room sizes.
HomeHeat_Util.HEAT_RADIUS = 12

function HomeHeat_Util.presetByKey(key)
    for _, preset in ipairs(HomeHeat_Util.PRESETS) do
        if preset.key == key then return preset end
    end
    return nil
end

-----------------------------------------------------
-- Does this square have power to run the heater?
-- Generator coverage, or grid power indoors.
-----------------------------------------------------
function HomeHeat_Util.hasPower(square)
    if not square then return false end
    return square:haveElectricity() or (square:hasGridPower() and not square:isOutside())
end

-----------------------------------------------------
-- WHICH TILES ARE HEATERS
-- Vanilla wall vents (the game names them "Air Conditioner").
-- Each pair is the same vent facing east / south; to add another, the
-- south sprite must be the one right after the east sprite. They're ordinary
-- map moveables: take one off any wall with a hammer, place it in
-- your safehouse and it can be used as a heater there.
-----------------------------------------------------
local VENT_PAIRS = {
    { east = "rooftop_furniture_32", south = "rooftop_furniture_33" }, -- white slatted, high
    { east = "rooftop_furniture_34", south = "rooftop_furniture_35" }, -- white slatted, low
    { east = "rooftop_furniture_48", south = "rooftop_furniture_49" }, -- tan slatted, high
    { east = "rooftop_furniture_50", south = "rooftop_furniture_51" }, -- tan slatted, low
    { east = "rooftop_furniture_52", south = "rooftop_furniture_53" }, -- brass patterned, high
    { east = "rooftop_furniture_54", south = "rooftop_furniture_55" }, -- brass patterned, low
}

local HEATER_SPRITES = {
    -- LEGACY: the old Home Heat Radiator sprites. Only here so radiators
    -- already placed on the server keep working while players swap them
    -- for vents. Remove together with the eds_hk files.
    eds_hk_0 = true, eds_hk_1 = true, eds_hk_2 = true, eds_hk_3 = true,
}
for _, pair in ipairs(VENT_PAIRS) do
    HEATER_SPRITES[pair.east] = true
    HEATER_SPRITES[pair.south] = true
end

function HomeHeat_Util.spriteName(isoObject)
    local sprite = isoObject and isoObject:getSprite()
    return sprite and sprite:getName() or nil
end

-- Is this world object one of the heater tiles? Says nothing about
-- whether it may be used here -- see isClaimed / mayUse for that.
function HomeHeat_Util.isHeater(isoObject)
    local name = HomeHeat_Util.spriteName(isoObject)
    return name ~= nil and HEATER_SPRITES[name] == true
end

-----------------------------------------------------
-- SAFEHOUSE RULES
-- Heaters only exist as heaters inside a claimed safehouse; the same
-- vent in an unclaimed building is just a vent. Singleplayer has no
-- safehouses, so there any building counts.
-----------------------------------------------------
local function isSingleplayer()
    return not isClient() and not isServer()
end

function HomeHeat_Util.isClaimed(square)
    if not square then return false end
    if isSingleplayer() then return true end
    return SafeHouse.isSafeHouse(square, nil, false) ~= nil
end

function HomeHeat_Util.mayUse(player, square)
    if not player or not square then return false end
    if isSingleplayer() then return true end
    local safe = SafeHouse.isSafeHouse(square, nil, false)
    return safe ~= nil and safe:playerAllowed(player)
end

-- Everything that must hold for a switched-on heater to give off heat.
function HomeHeat_Util.canHeat(square)
    return HomeHeat_Util.isClaimed(square)
        and not square:isOutside()
        and HomeHeat_Util.hasPower(square)
end

-----------------------------------------------------
-- TRACKING HELPERS (client + server heat source registries)
-- The sprite is part of the key because one tile can hold several
-- vents: high and low, and one per wall in a corner.
-----------------------------------------------------
function HomeHeat_Util.makeKey(isoObject)
    return isoObject:getX() .. "," .. isoObject:getY() .. "," .. isoObject:getZ()
        .. "," .. tostring(HomeHeat_Util.spriteName(isoObject))
end

-- True once the tracked object was picked up, rotated or unloaded.
-- A picked-up object still returns its old square from getSquare(), so
-- checking that alone would leave the heat behind at the old spot.
function HomeHeat_Util.isStale(entry)
    local obj = entry.isoObject
    if not obj or obj:getObjectIndex() == -1 then return true end
    if not getCell():getGridSquare(obj:getX(), obj:getY(), obj:getZ()) then return true end
    return HomeHeat_Util.makeKey(obj) ~= entry.key
end

-----------------------------------------------------
-- ROTATION
-- The game links the facings of a moveable by itself, but gives up on
-- groups of more than 4 matching sprites, and there are 40 of these
-- vents. Without the link, a vent taken off a west wall only ever fits
-- another west wall. Same events + props:set as vanilla's
-- CustomTileProps.lua.
-----------------------------------------------------
local function linkVentFacings()
    for _, pair in ipairs(VENT_PAIRS) do
        local east, south = getSprite(pair.east), getSprite(pair.south)
        if east and south then
            east:getProperties():set("Soffset", "1")
            south:getProperties():set("Eoffset", "-1")
        end
    end
end
Events.OnGameStart.Add(linkVentFacings)
Events.OnServerStarted.Add(linkVentFacings)
