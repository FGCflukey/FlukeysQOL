require "Items/Distributions"
require "Items/ProceduralDistributions"
require "Items/Distribution_BagsAndContainers"
require "Vehicles/VehicleDistributions"

---------------------------------------------------------
-- DEBUG TOGGLE
---------------------------------------------------------
local QOL_DEBUG = false  -- set to true to enable debug logging

local function qolDebug(msg)
    if QOL_DEBUG then
        print("[QOL Loot Debug] " .. tostring(msg))
    end
end

---------------------------------------------------------
-- Helper: Safe Insert with Debug
---------------------------------------------------------
local function safeInsert(listName, tableToInsert)
    local dist = ProceduralDistributions.list[listName]
    if not dist or not dist.items then
        qolDebug("WARNING: Procedural container '" .. listName .. "' does not exist!")
        return
    end

    local target = dist.items
    local before = #target
    local added = #tableToInsert

    for i = 1, added do
        target[before + i] = tableToInsert[i]
    end

    qolDebug("Inserted into " .. listName .. ": +" .. added .. " entries")
end

---------------------------------------------------------
-- Item Tables
---------------------------------------------------------

-- Medical / Cure Items
local qolMedsDistribTable = {
    "Base.BoxedSyringes",      8.0,
    "Base.BoxedLabTestTubes",  8.0,
    "Base.EmptySyringe",       12.0,
    "Base.LabTestTube",        9.0,
    "Base.AntibioticsBox",     5.0,
    "Base.CurezMagazine",      3.0,
}

-- Storage Items
local qolStorageDistribTable = {
    "Base.HCHanddolly",         3.0,
    "Base.HCToywagon",          4.0,
    "Base.HingesBox",           3.0,
    "Base.DoorknobsBox",        3.0,
}

-- Weapons
local qolWeapDistribTable = {
    "Base.cfcombataxe",         5.0,
    "Base.cflongreachaxe",      5.0,
    "Base.BastardSword",        5.0,
    "Base.CanteenFLuKeez",      4.0,
}

-- Car / Mechanics
local qolCarDistribTable = {
    "Base.BoxedEngineParts",    7.0,
    "Base.SandingBlock",        7.0,
    "Base.BrakeKit",            4.0,
    "Base.SuspensionKit",       4.0,
    "Base.MufflerPatchKit",     4.0,
    "Base.GasTankRepairKit",    4.0,
    "Base.BodyRepairKit",       4.0,
    "Base.CarAccessoriesRepairKit", 4.0,
    "Base.TireRepairKit",       4.0,
    "Base.BatteryCleanerKit",   4.0,
    "Base.Superglue",           6.0,
}

-- Spray Cans
local qolSprayDistribTable = {
    "Base.SpraycanWhite",        2.0,
    "Base.SpraycanBlack",        2.0,
    "Base.SpraycanGray",         2.0,
    "Base.SpraycanDarkGray",     2.0,
    "Base.SpraycanRed",          2.0,
    "Base.SpraycanBlue",         2.0,
    "Base.SpraycanGreen",        2.0,
    "Base.SpraycanYellow",       2.0,
    "Base.SpraycanOrange",       2.0,
    "Base.SpraycanPurple",       2.0,
    "Base.SpraycanPastelBlue",   2.0,
    "Base.SpraycanPastelPink",   2.0,
    "Base.SpraycanPastelGreen",  2.0,
    "Base.SpraycanPastelYellow", 2.0,
    "Base.SpraycanMauve",        2.0,
    "Base.SpraycanBrown",        2.0,
    "Base.SpraycanTan",          2.0,
    "Base.SpraycanOlive",        2.0,
    "Base.SpraycanForestGreen",  2.0,
    "Base.SpraycanPink",         2.0,
    "Base.SpraycanCyan",         2.0,
    "Base.SpraycanVinylCoat",    4.0,
    "Base.Superglue",            2.0,
    "Base.HingesBox",            2.0,
    "Base.DoorknobsBox",         2.0,
}

---------------------------------------------------------
-- Procedural targets (only ones confirmed by your logs)
---------------------------------------------------------

local storageTargets = {
    "FireDeptLockers",
    "CrateTools",
    "CrateToolsOld",
    "GardenStoreTools",
    "GasStorageMechanics",
    "GigamartTools",
    "GroceryStorageCrate1",
    "GroceryStorageCrate2",
    "PawnShopTools",
}

local medTargets = {
    "MedicalClinicDrugs",
    "MedicalStorageDrugs",
    "StoreShelfMedical",
    "BathroomCounter",
    "ArmyStorageMedical",
    "MedicalCabinet",
}

local weaponTargets = {
    "ArmyStorageGuns",
    "ArmyHangarTools",
    "ArmySurplusCases",
    "GunStoreKnives",
    "GunStorePistols",
    "GunStoreRifles",
    "GunStoreGuns",
    "PoliceStorageGuns",
    "FiremanTools",
}

local carTargets = {
    "FireStorageMechanics",
    "CrateMechanics",
    "GarageMechanics",
    "GasStorageMechanics",
    "MechanicSpecial",
    "ArmySurplusMisc",
    "FireDeptLockers",
    "ToolCabinetMechanics",
}

local sprayTargets = {
    "CrateMechanics",
    "GarageMechanics",
    "GasStorageMechanics",
    "GigamartTools",
    "FireStorageMechanics",
    "StoreShelfCombo",
    "ClosetShelfGeneric",
    "StoreShelfMechanics",
    "MechanicSpecial",
    "FireStorageTools",
}

---------------------------------------------------------
-- Insertions
---------------------------------------------------------

for _, name in ipairs(storageTargets) do
    safeInsert(name, qolStorageDistribTable)
end

for _, name in ipairs(medTargets) do
    safeInsert(name, qolMedsDistribTable)
end

for _, name in ipairs(weaponTargets) do
    safeInsert(name, qolWeapDistribTable)
end

for _, name in ipairs(carTargets) do
    safeInsert(name, qolCarDistribTable)
end

for _, name in ipairs(sprayTargets) do
    safeInsert(name, qolSprayDistribTable)
end

---------------------------------------------------------
-- Skill Books (additional_books.txt)
--
-- Weights are per volume, 1 to 5. The general spots use the
-- same lists and weights as vanilla's BookLongBlade, the only
-- melee weapon skill book the base game has. Themed spots use
-- vanilla's usual specialist-shelf weights (10/8/6/4/2).
---------------------------------------------------------

local meleeBooks    = { "BookAxe", "BookBlunt", "BookSmallBlunt", "BookSmallBlade", "BookSpear" }
local fitnessBooks  = { "BookSprinting", "BookNimble" }
local stealthBooks  = { "BookSneaking", "BookLightfooted" }

local allBooks = {}
for _, group in ipairs({ meleeBooks, fitnessBooks, stealthBooks }) do
    for _, book in ipairs(group) do
        table.insert(allBooks, book)
    end
end

local function insertBooks(target, label, books, weights)
    if not target then
        qolDebug("WARNING: Book loot list '" .. label .. "' does not exist!")
        return
    end

    local added = 0
    for _, book in ipairs(books) do
        for volume, weight in ipairs(weights) do
            table.insert(target, "Base." .. book .. volume)
            table.insert(target, weight)
            added = added + 1
        end
    end

    qolDebug("Inserted into " .. label .. ": +" .. added .. " books")
end

local bookstoreWeights = { 1, 0.8, 0.6, 0.4, 0.2 }
local crateWeights     = { 0.6, 0.4, 0.2, 0.1, 0.05 }
local homeWeights      = { 0.005, 0.0025, 0.0001 }  -- homes only get volumes 1-3
local themedWeights    = { 10, 8, 6, 4, 2 }

local bookTargets = {
    { list = "BookstoreBooks",           books = allBooks,     weights = bookstoreWeights },
    { list = "CrateBooks",               books = allBooks,     weights = crateWeights },
    { list = "PostOfficeBooks",          books = allBooks,     weights = crateWeights },
    { list = "LivingRoomShelf",          books = allBooks,     weights = homeWeights },
    { list = "LivingRoomShelfClassy",    books = allBooks,     weights = homeWeights },
    { list = "LivingRoomShelfRedneck",   books = allBooks,     weights = homeWeights },
    { list = "LivingRoomWardrobe",       books = allBooks,     weights = homeWeights },
    { list = "RecRoomShelf",             books = allBooks,     weights = homeWeights },
    { list = "ShelfGeneric",             books = allBooks,     weights = homeWeights },
    { list = "SurvivalGear",             books = allBooks,     weights = { 2, 1, 0.5, 0.1, 0.01 } },
    { list = "SafehouseBookShelf",       books = allBooks,     weights = { 1, 1, 1, 1, 0.5 } },
    { list = "MedievalBooks",            books = meleeBooks,   weights = themedWeights },
    { list = "BookstoreSports",          books = fitnessBooks, weights = themedWeights },
    { list = "BookstoreMilitaryHistory", books = stealthBooks, weights = themedWeights },
}

for _, t in ipairs(bookTargets) do
    local dist = ProceduralDistributions.list[t.list]
    insertBooks(dist and dist.items, t.list, t.books, t.weights)
end

-- All survivor bags share this one table, so insert once. Half of
-- vanilla's 8/8/8/8/4 so nine extra skills don't flood the bags.
insertBooks(BagsAndContainers and BagsAndContainers.SurvivorItems, "SurvivorItems",
    allBooks, { 4, 4, 4, 4, 2 })

local libraryTruck = VehicleDistributions and VehicleDistributions.MobileLibraryTruckBed
insertBooks(libraryTruck and libraryTruck.items, "MobileLibraryTruckBed", allBooks, bookstoreWeights)
