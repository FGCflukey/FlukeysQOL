-- PaintVehicle_Shared.lua
-- Everything the paint menu (client), the paint action (client) and the server handler
-- all need, kept in one place so the three can't drift apart.

PaintVehicle = PaintVehicle or {}

-----------------------------------------------------
-- COLORS
-----------------------------------------------------
-- Color name -> spraycan item type + the HSV it paints (each 0..1).
-- NAMES is the menu order (alphabetical).
PaintVehicle.COLORS = {
    Black        = { item = "Base.SpraycanBlack",        hsv = { 0.00, 0.00, 0.10 } },
    Blue         = { item = "Base.SpraycanBlue",         hsv = { 0.60, 1.00, 0.71 } },
    Brown        = { item = "Base.SpraycanBrown",        hsv = { 0.07, 0.75, 0.45 } },
    Cyan         = { item = "Base.SpraycanCyan",         hsv = { 0.50, 0.94, 0.86 } },
    DarkGray     = { item = "Base.SpraycanDarkGray",     hsv = { 0.00, 0.00, 0.32 } },
    ForestGreen  = { item = "Base.SpraycanForestGreen",  hsv = { 0.33, 1.00, 0.57 } },
    Gray         = { item = "Base.SpraycanGray",         hsv = { 0.00, 0.00, 0.50 } },
    Green        = { item = "Base.SpraycanGreen",        hsv = { 0.33, 0.88, 0.45 } },
    Mauve        = { item = "Base.SpraycanMauve",        hsv = { 0.00, 0.59, 0.52 } },
    Olive        = { item = "Base.SpraycanOlive",        hsv = { 0.20, 0.62, 0.48 } },
    Orange       = { item = "Base.SpraycanOrange",       hsv = { 0.05, 1.00, 1.00 } },
    PastelBlue   = { item = "Base.SpraycanPastelBlue",   hsv = { 0.58, 0.64, 0.55 } },
    PastelGreen  = { item = "Base.SpraycanPastelGreen",  hsv = { 0.39, 0.88, 0.67 } },
    PastelPink   = { item = "Base.SpraycanPastelPink",   hsv = { 0.95, 0.50, 0.88 } },
    PastelYellow = { item = "Base.SpraycanPastelYellow", hsv = { 0.15, 0.84, 0.78 } },
    Pink         = { item = "Base.SpraycanPink",         hsv = { 0.92, 0.88, 1.00 } },
    Purple       = { item = "Base.SpraycanPurple",       hsv = { 0.76, 1.00, 0.90 } },
    Red          = { item = "Base.SpraycanRed",          hsv = { 0.00, 1.00, 0.76 } },
    Tan          = { item = "Base.SpraycanTan",          hsv = { 0.12, 0.67, 0.86 } },
    White        = { item = "Base.SpraycanWhite",        hsv = { 0.00, 0.00, 1.00 } },
    Yellow       = { item = "Base.SpraycanYellow",       hsv = { 0.15, 1.00, 0.84 } },
}

PaintVehicle.NAMES = {}
for name in pairs(PaintVehicle.COLORS) do table.insert(PaintVehicle.NAMES, name) end
table.sort(PaintVehicle.NAMES)

-- Item type -> color name, so the server can tell which color a spraycan really paints
PaintVehicle.BY_ITEM = {}
for name, c in pairs(PaintVehicle.COLORS) do PaintVehicle.BY_ITEM[c.item] = name end

PaintVehicle.SANDING_BLOCK = "Base.SandingBlock"

-----------------------------------------------------
-- BLOCKED (commercial / faction) VEHICLES
-----------------------------------------------------
local blockedKeywords = {
    "Ambulance","Blacksmith","Burnt","Butchers","Cereal","CraftSupplies",
    "Fire","Florist","Fossoil","_Glass","Genuine_Beer","Gigamart","Greenes",
    "Heralds","Jorgensen","JoyToy","Knox","Landscaping","Laundry","LectroMax",
    "LightsKST","Locksmith","LouisvilleCounty","LouisvillePD","LouisvilleSWAT",
    "Lumber","Mail","Masonry","MassGen","MassGenFac","McCoy","Mccoy",
    "MeltingPoint","News","OvoFarm","Plonkies","Police","Postal","Prison",
    "Radio","Ranger","Scarlet","SouthEasternHosp","SouthEasternPaint",
    "SemiTruck","Spiffo","Taxi","Trailer","Transit","Trippy","Uncloggers","Utility","W900",
    "YingsWood","Zippee",
}

-- Only vanilla vehicles can be repainted. Modded vehicles (KI5, H3, skin packs...)
-- bake their paint into their own textures, so an HSV repaint would use up the can
-- and change nothing. Every vanilla vehicle script name, generated from the game's
-- media/scripts folder (241 names). The script's mod of origin isn't readable from Lua
-- (BaseScriptObject.modId has no getter), and modded vehicles use module Base too,
-- so the name is the only reliable test. A vehicle added in a future game update
-- simply won't offer the option until its name is added here.
local VANILLA_VEHICLES = {
    AmbulanceBurnt = true, CarLightsBulletinSheriff = true, CarLightsKST = true,
    CarLightsLouisvilleCounty = true, CarLightsMuldraughPolice = true, CarLightsPolice = true,
    CarLightsRanger = true, CarLightsSmashedFront = true, CarLightsSmashedLeft = true,
    CarLightsSmashedRear = true, CarLightsSmashedRight = true, CarLuxury = true,
    CarLuxurySmashedFront = true, CarLuxurySmashedLeft = true, CarLuxurySmashedRear = true,
    CarLuxurySmashedRight = true, CarNormal = true, CarNormalBurnt = true,
    CarNormalSmashedFront = true, CarNormalSmashedLeft = true, CarNormalSmashedRear = true,
    CarNormalSmashedRight = true, CarSmall02SmashedFront = true, CarSmall02SmashedLeft = true,
    CarSmall02SmashedRear = true, CarSmall02SmashedRight = true, CarSmallSmashedFront = true,
    CarSmallSmashedLeft = true, CarSmallSmashedRear = true, CarSmallSmashedRight = true,
    CarStationWagon = true, CarStationWagon2 = true, CarStationWagonSmashedFront = true,
    CarStationWagonSmashedLeft = true, CarStationWagonSmashedRear = true,
    CarStationWagonSmashedRight = true, CarTaxi = true, CarTaxi2 = true, LuxuryCarBurnt = true,
    ModernCar = true, ModernCar_Martin = true, ModernCar02 = true, ModernCar02Burnt = true,
    ModernCar02SmashedFront = true, ModernCar02SmashedLeft = true, ModernCar02SmashedRear = true,
    ModernCar02SmashedRight = true, ModernCarBurnt = true, ModernCarLightsCityLouisvillePD = true,
    ModernCarLightsMeadeSheriff = true, ModernCarLightsWestPoint = true,
    ModernCarSmashedFront = true, ModernCarSmashedLeft = true, ModernCarSmashedRear = true,
    ModernCarSmashedRight = true, NormalCarBurntPolice = true, OffRoad = true, OffRoadBurnt = true,
    OffRoadSmashedFront = true, OffRoadSmashedLeft = true, OffRoadSmashedRear = true,
    OffRoadSmashedRight = true, PickupBurnt = true, PickupSpecialBurnt = true, PickUpTruck = true,
    PickUpTruck_Camo = true, PickUpTruckJPLandscaping = true, PickUpTruckLightsAirport = true,
    PickUpTruckLightsAirportSecurity = true, PickUpTruckLightsFire = true,
    PickUpTruckLightsFossoil = true, PickUpTruckLightsRanger = true,
    PickUpTruckLightsSmashedFront = true, PickUpTruckLightsSmashedLeft = true,
    PickUpTruckLightsSmashedRear = true, PickUpTruckLightsSmashedRight = true,
    PickUpTruckMccoy = true, PickUpTruckSmashedFront = true, PickUpTruckSmashedLeft = true,
    PickUpTruckSmashedRear = true, PickUpTruckSmashedRight = true, PickUpVan = true,
    PickUpVan_Camo = true, PickUpVanBrickingIt = true, PickUpVanBuilder = true,
    PickUpVanBurnt = true, PickUpVanCallowayLandscaping = true, PickUpVanHeltonMetalWorking = true,
    PickUpVanKimbleKonstruction = true, PickUpVanLightsBurnt = true,
    PickUpVanLightsCarpenter = true, PickUpVanLightsFire = true, PickUpVanLightsFossoil = true,
    PickUpVanLightsKentuckyLumber = true, PickUpVanLightsLouisvilleCounty = true,
    PickUpVanLightsPolice = true, PickUpVanLightsRanger = true, PickUpVanLightsSmashedFront = true,
    PickUpVanLightsSmashedLeft = true, PickUpVanLightsSmashedRear = true,
    PickUpVanLightsSmashedRight = true, PickUpVanLightsStatePolice = true,
    PickUpVanMarchRidgeConstruction = true, PickUpVanMccoy = true, PickUpVanMetalworker = true,
    PickUpVanSmashedFront = true, PickUpVanSmashedLeft = true, PickUpVanSmashedRear = true,
    PickUpVanSmashedRight = true, PickUpVanWeldingbyCamille = true, PickUpVanYingsWood = true,
    RaceCar12 = true, RaceCar34 = true, RaceCar58 = true, RaceCarBurnt = true, SmallCar = true,
    SmallCar02 = true, SmallCar02Burnt = true, SmallCarBurnt = true, SportsCar = true,
    SportsCar_ez = true, SportsCarBurnt = true, StepVan = true, StepVan_Blacksmith = true,
    StepVan_Butchers = true, StepVan_Cereal = true, StepVan_Citr8 = true,
    StepVan_CompleteRepairShop = true, StepVan_Florist = true, StepVan_Genuine_Beer = true,
    StepVan_Glass = true, StepVan_Heralds = true, StepVan_HuangsLaundry = true,
    StepVan_Jorgensen = true, StepVan_LouisvilleMotorShop = true, StepVan_LouisvilleSWAT = true,
    StepVan_MarineBites = true, StepVan_Masonry = true, StepVan_Mechanic = true,
    StepVan_MobileLibrary = true, StepVan_Plonkies = true, StepVan_Propane = true,
    StepVan_RandisPlants = true, StepVan_Scarlet = true, StepVan_SmartKut = true,
    StepVan_SouthEasternHosp = true, StepVan_SouthEasternPaint = true, StepVan_USL = true,
    StepVan_Zippee = true, StepVanAirportCatering = true, StepVanMail = true,
    StepVanMailSmashedFront = true, StepVanMailSmashedLeft = true, StepVanMailSmashedRear = true,
    StepVanMailSmashedRight = true, StepVanSmashedFront = true, StepVanSmashedLeft = true,
    StepVanSmashedRear = true, StepVanSmashedRight = true, SUV = true, SUVBurnt = true,
    SUVSmashedFront = true, SUVSmashedLeft = true, SUVSmashedRear = true, SUVSmashedRight = true,
    TaxiBurnt = true, Trailer = true, Trailer_Horsebox = true, Trailer_Livestock = true,
    TrailerAdvert = true, TrailerCover = true, Van = true, Van_Blacksmith = true,
    Van_BugWipers = true, Van_Charlemange_Beer = true, Van_CraftSupplies = true, Van_Glass = true,
    Van_HeritageTailors = true, Van_KnoxDisti = true, Van_Leather = true, Van_LectroMax = true,
    Van_Locksmith = true, Van_Masonry = true, Van_MassGenFac = true, Van_Perfick_Potato = true,
    Van_Transit = true, Van_VoltMojo = true, VanAmbulance = true, VanBeckmans = true,
    VanBrewsterHarbin = true, VanBuilder = true, VanBurnt = true, VanCarpenter = true,
    VanCoastToCoast = true, VanDeerValley = true, VanFossoil = true, VanGardener = true,
    VanGardenGods = true, VanGreenes = true, VanJohnMcCoy = true, VanJonesFabrication = true,
    VanKerrHomes = true, VanKnobCreekGas = true, VanKnoxCom = true, VanKorshunovs = true,
    VanLouisvilleLandscaping = true, VanMail = true, VanMccoy = true, VanMechanic = true,
    VanMeltingPointMetal = true, VanMetalheads = true, VanMetalworker = true, VanMicheles = true,
    VanMobileMechanics = true, VanMooreMechanics = true, VanOldMill = true, VanOvoFarm = true,
    VanPennSHam = true, VanPlattAuto = true, VanPluggedInElectrics = true, VanRadio = true,
    VanRadio_3N = true, VanRadioBurnt = true, VanRiversideFabrication = true,
    VanRosewoodworking = true, VanSchwabSheetMetal = true, VanSeats = true,
    VanSeats_Creature = true, VanSeats_LadyDelighter = true, VanSeats_Mural = true,
    VanSeats_Prison = true, VanSeats_Space = true, VanSeats_Trippy = true, VanSeats_Valkyrie = true,
    VanSeatsAirportShuttle = true, VanSeatsBurnt = true, VanSpiffo = true, VanTreyBaines = true,
    VanUncloggers = true, VanUtility = true, VanWPCarpentry = true,
}

function PaintVehicle.isBlockedCommercial(vehicle)
    local script = vehicle and vehicle:getScript()
    local name = script and script:getName() or ""
    -- Liveried vehicles handled by the vinyl swap system get vinyls, not paint.
    -- (Plain base vehicles like Base.Van aren't in that registry, so they stay paintable.)
    local fullName = script and script:getFullName()
    if fullName and SwapVehicleRegistry and SwapVehicleRegistry.Groups
            and SwapVehicleRegistry.Groups[fullName] then
        return true, name
    end
    -- Anything not a vanilla Base vehicle: no paint.
    if not (VANILLA_VEHICLES[name] and fullName == "Base." .. name) then
        return true, name
    end
    for _, keyword in ipairs(blockedKeywords) do
        if string.find(name, keyword, 1, true) then return true, name end
    end
    return false, name
end

-----------------------------------------------------
-- OWNERSHIP (same rule as the vinyl swap system)
-----------------------------------------------------
-- A vehicle with no key system (keyId -1) can't be gated this way, so it's allowed through.
-- haveThisKeyId is the same check vanilla uses (VehicleUtils.RequiredKeyNotFound).
function PaintVehicle.hasVehicleKey(character, vehicle)
    local keyId = vehicle:getKeyId()
    if not keyId or keyId == -1 then return true end
    return character:getInventory():haveThisKeyId(keyId)
end

-----------------------------------------------------
-- WEATHER / LIGHT / CLEANLINESS
-----------------------------------------------------
function PaintVehicle.isBadWeather()
    local climate = getClimateManager()
    if climate:getRainIntensity() > 0 then return true end
    if climate:getSnowIntensity() > 0 then return true end
    if climate:getFogIntensity() > 0 then return true end
    local storm = climate:getThunderStorm()
    if storm and storm.active then return true end
    return false
end

function PaintVehicle.hasEnoughLight(character)
    local square = character:getSquare()
    if not square then return false end
    local playerIndex = character:getPlayerNum()

    -- Indoors: must have some light
    if not square:isOutside() then
        return square:getLightLevel(playerIndex) > 0.3
    end

    -- Outdoors: daytime is always fine, at night it needs strong artificial light
    if getClimateManager():getNightStrength() <= 0.5 then return true end
    return square:getLightLevel(playerIndex) > 0.6
end

function PaintVehicle.isBloody(vehicle)
    if not vehicle or not vehicle.getBloodIntensity then return false end
    for _, side in ipairs({ "Front", "Rear", "Left", "Right" }) do
        if vehicle:getBloodIntensity(side) > 0 then return true end
    end
    return false
end

-----------------------------------------------------
-- PAINT TIME (scales with vehicle size)
-----------------------------------------------------
-- A regular car takes BASE_TIME; bigger/smaller vehicles scale by their footprint
-- (width x length) compared to a vanilla Base.CarNormal, clamped to MIN..MAX.
-- Comparing against a real vanilla car keeps this right whatever units getExtents() uses.
local BASE_TIME, MIN_TIME, MAX_TIME = 600, 400, 1200
local refFootprint = nil

local function footprint(script)
    local ext = script and script:getExtents()
    if not ext then return nil end
    local a = ext:x() * ext:z()
    if a > 0 then return a end
    return nil
end

function PaintVehicle.getPaintTime(vehicle)
    if refFootprint == nil then
        refFootprint = false
        local scripts = getScriptManager():getAllVehicleScripts()
        for i = 0, scripts:size() - 1 do
            local s = scripts:get(i)
            if s:getFullName() == "Base.CarNormal" then
                refFootprint = footprint(s) or false
                break
            end
        end
    end
    local area = footprint(vehicle and vehicle:getScript())
    if not area or not refFootprint then return BASE_TIME end
    local t = math.floor(BASE_TIME * area / refFootprint + 0.5)
    return math.max(MIN_TIME, math.min(MAX_TIME, t))
end

-----------------------------------------------------
-- NOISE (attracts zombies while spraying)
-----------------------------------------------------
PaintVehicle.NOISE_RADIUS   = 20      -- tiles
PaintVehicle.NOISE_VOLUME   = 20
PaintVehicle.NOISE_EVERY_MS = 3000    -- re-emit while the action runs
