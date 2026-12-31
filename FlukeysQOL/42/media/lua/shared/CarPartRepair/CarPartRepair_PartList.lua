-- media/lua/shared/CarPartRepair/CarPartRepair_PartList.lua
--
-- THE LIST OF EXTRA PARTS THE REPAIR KITS CAN FIX.
--
-- Most vanilla-style parts are found automatically by name (anything with
-- Door / Hood / TrunkLid / Brake / Suspension / Muffler / GasTank / Tire in
-- its item name -- see CarPartRepair_Util.lua). Modded parts with other
-- names (bumpers, armor, roof racks, truck beds...) have to be listed here.
--
-- HOW TO ADD A NEW VEHICLE MOD
--   1. Copy one of the blocks below and change the title comment.
--   2. Put each part's full item type ("Module.ItemName", exactly as in the
--      mod's script, e.g. "Base.92jeepYJRoofrack2") under the kit that
--      should repair it:
--        "BodyParts"   = Body Repair Kit        + Sheet Metal       + torch + mask
--                        (bumpers, bullbars, armor, covers, tailgates)
--        "Accessories" = Car Accessories Kit    + Small Metal Sheet + torch + mask
--                        (roof racks, roofs, rollbars, spoilers, mudflaps, trim)
--        "GasTank"     = Gas Tank Repair Kit    + Scrap Metal       + torch + mask
--        "Tire"        = Tire Repair Kit        + Tire Piece + screwdriver + pump
--        "Suspension", "Brakes", "Muffler" also work.
--   3. A part listed here that a mod no longer has is simply ignored, so
--      removing a vehicle mod never needs an edit here.
--
-- ONLY PARTS THAT CAN BE TAKEN OFF THE VEHICLE belong here: the kits repair a
-- part in your inventory. Trunks / truck beds and some tanks have no uninstall,
-- so they get an in-place welding fixing instead (repaired from the vehicle
-- mechanics window) -- see scripts/items/vehicles/Vehicle_InPlace_Fixes.txt.
--
--   tools/scan_vehicle_parts.py (repo root) lists every installed part that
--   no kit covers yet, and marks the ones that can't be removed -- run it
--   after subscribing to a new vehicle mod.
--
-- Glass, seats, lights, batteries, radios and glove boxes are NOT listed on
-- purpose: they have their own fixes (superglue, upholstery kit, etc.).
-- Fabric parts (tarps, soft tops, awnings) and Tsar's tuning parts/furniture
-- are also left out.

CarPartRepair_PartList = CarPartRepair_PartList or {}

local function add(group, types)
    for _, fullType in ipairs(types) do
        CarPartRepair_PartList[fullType] = group
    end
end

-- Other files can add parts too: CarPartRepair_AddParts("BodyParts", { ... })
CarPartRepair_AddParts = add

---------------------------------------------------------------------------
-- Vanilla pickup bed (only where a vehicle lets it be uninstalled; on the
-- vanilla pickup it can't be, and vanilla's own "Fix Trunk Welding" applies)
---------------------------------------------------------------------------
add("BodyParts", {
    "Base.NormalTrunk1", "Base.NormalTrunk2", "Base.NormalTrunk3",
})

---------------------------------------------------------------------------
-- KI5 shared parts (that DAMN Library, Workshop 3171167894)
---------------------------------------------------------------------------
add("BodyParts", {
    "Base.80sPickupBullbarFront", "Base.80sPickupBullbarRear",
})
add("Accessories", {
    "Base.80sPickupRollbarA", "Base.80sPickupRoofrackA",
})
add("Tire", {
    "Base.CUDAtire3", "Base.CamaroSStire3", "Base.DodgeRTtire3",
    "Base.V103Axle2", "runFlat.LargeDoubleTires",
})

---------------------------------------------------------------------------
-- '04 Dodge RAM (KI5, Workshop 3846879111)
-- (glass, seats and the roof/bumper lights have their own fixings)
---------------------------------------------------------------------------
add("BodyParts", {
    "Base.04dodgeRamBullbarFrontA", "Base.04dodgeRamBumperFront0", "Base.04dodgeRamBumperFront1",
    "Base.04dodgeRamBumperRear0", "Base.04dodgeRamBedCap2",
    "Base.04dodgeRamWindshieldArmor", "Base.04dodgeRamWindshieldRearArmor",
    "Base.04dodgeRamFrontWindowArmor", "Base.04dodgeRamRearWindowArmor",
})
add("Accessories", {
    "Base.04dodgeRamBumperWinch2", "Base.04dodgeRamRoofrack2", "Base.04dodgeRamToolbox2",
})
add("Tire", {
    "Base.04dodgeRam3500Tires2",
})

---------------------------------------------------------------------------
-- '70 Dodge Challenger (Workshop 2873290424)
---------------------------------------------------------------------------
add("BodyParts", {
    "Base.DG70FrontBumper0", "Base.DG70FrontBumperA", "Base.DG70FrontBumperB", "Base.DG70FrontBumperC",
    "Base.DG70RearBumper0", "Base.DG70RearBumperA", "Base.DG70RearBumperB", "Base.DG70RearBumperC",
})
add("Accessories", {
    "Base.DG70RTRoof0", "Base.DG70Spoiler0", "Base.DG70Spoiler1", "Base.OldSmallRoofrack3",
})

---------------------------------------------------------------------------
-- '78 AM General M35 Series Trucks (Workshop 2799152995)
---------------------------------------------------------------------------
add("BodyParts", {
    "Base.M35A2Bumper1", "Base.M35A2Bumper1_Item",
    "Base.M35A2BumperRear1",
    "Base.M35A2Grille1", "Base.M35A2Grille1_Item",
    "Base.M35A2HardCover1", "Base.M35A2HardCover1_Item",
    "Base.M35A2tailgate2",
})
add("Accessories", {
    "Base.M35A2Mudflaps1", "Base.M35A2Mudflaps1_Item",
})

---------------------------------------------------------------------------
-- '78 Lamborghini Countach (Workshop 3726526329)
---------------------------------------------------------------------------
add("BodyParts", {
    "Base.78lamboCountachBullbarA",
    "Base.78lamboCountachBumperFront", "Base.78lamboCountachBumperFrontA",
    "Base.78lamboCountachSBumperFront", "Base.78lamboCountachSBumperFrontB",
    "Base.78lamboCountachSBumperRear",
})
add("Accessories", {
    "Base.78lamboCountachFrontSpoiler3", "Base.78lamboCountachRearSpoiler3",
    "Base.78lamboCountachRearSpoilerTwo3", "Base.78lamboCountachRoofrack3",
    "Base.78lamboCountachWipers3",
})

---------------------------------------------------------------------------
-- '82 Porsche 911 (Workshop 3379334330)
---------------------------------------------------------------------------
add("BodyParts", {
    "Base.82porsche911BullbarFrontA",
    "Base.82porsche911RWBBumperFront1", "Base.82porsche911RWBBumperFrontA", "Base.82porsche911RWBBumperRear1",
    "Base.82porsche911SCBumperFront0", "Base.82porsche911SCBumperFrontA",
    "Base.82porsche911SCBumperRear0", "Base.82porsche911SCBumperRear1",
    "Base.82porsche911turboBumperFront0", "Base.82porsche911turboBumperFrontA", "Base.82porsche911turboBumperRear0",
})
add("Accessories", {
    "Base.82porsche911RWBSpoiler0", "Base.82porsche911SCSpoiler1", "Base.82porsche911SClip",
    "Base.82porsche911targaRoof3",
})

---------------------------------------------------------------------------
-- '84 Chevrolet Corvette (Workshop 3684254299)
---------------------------------------------------------------------------
add("BodyParts", {
    "Base.84corvetteBullbarFrontA",
    "Base.84corvetteBumperFront0", "Base.84corvetteBumperFrontB", "Base.84corvetteBumperRear",
    "Base.93corvetteBumperFront1", "Base.93corvetteBumperFrontC", "Base.93corvetteBumperRear",
})
add("Accessories", {
    "Base.84corvetteRoofPanel3", "Base.84corvetteRoofPanelBlack3",
})

---------------------------------------------------------------------------
-- '88 Chevrolet S10 (Workshop 2886832936)
---------------------------------------------------------------------------
add("BodyParts", {
    "Base.88ChevyS10BedCover", "Base.88ChevyS10BullbarFront",
    "Base.88ChevyS10BumperFront", "Base.88ChevyS10BumperRear",
})

---------------------------------------------------------------------------
-- '92 AM General M998 + M101A3 Trailer (Workshop 2642541073)
---------------------------------------------------------------------------
add("BodyParts", {
    "Base.92amgeneralM998BackCover2", "Base.M998BackCover1_Item",
    "Base.92amgeneralM998BullbarA", "Base.92amgeneralM998BullbarB",
    "Base.M998Bullbar1_Item", "Base.M998Bullbar2_Item",
    "Base.92amgeneralM998FrontArmor", "Base.92amgeneralM998RearArmor",
    "Base.M998CarFrontDoorArmor1_Item", "Base.M998CarRearDoorArmor1_Item",
    "Base.M998WindshieldArmor1_Item", "Base.M998WindshieldArmor2_Item",
    "Base.92amgeneralM998TrunkBarrier1", "Base.92amgeneralM998TrunkBarrier2",
    "Base.M998TrunkBarrier1_Item", "Base.M998TrunkBarrier2_Item",
    "Base.M101A3Cover1_Item", "Base.M101A3Cover2",
})
add("Accessories", {
    "Base.92amgeneralM998Roofrack", "Base.M998Roofrack1_Item",
    "Base.92amgeneralM998Mudflap0", "Base.M998Mudflaps1_Item",
})

---------------------------------------------------------------------------
-- '92 Jeep Wrangler YJ (Workshop 3287727378)
---------------------------------------------------------------------------
add("BodyParts", {
    "Base.92jeepYJBullbarFrontA",
    "Base.92jeepYJBumperFront0", "Base.92jeepYJBumperFront1",
    "Base.92jeepYJBumperRear0", "Base.92jeepYJBumperRear1",
})
add("Accessories", {
    "Base.92jeepYJBodykitA2", "Base.92jeepYJBodykitB2",
    "Base.92jeepYJFamilyRollbar2", "Base.92jeepYJSportRollbar2",
    "Base.92jeepYJHardTop2", "Base.92jeepYJRoofrack2",
    "Base.92jeepYJSnorkel2", "Base.92jeepYJWinch2",
})

---------------------------------------------------------------------------
-- Campers! (KI5, Workshop 3670064951)
---------------------------------------------------------------------------
add("BodyParts", {
    "Base.54airstreamCamperBumperRear0", "Base.61airstreamCamperBumperRear0",
    "Base.61shastaCamperBumperRear0", "Base.87ScampCamperBumperRear0",
})
add("Accessories", {
    "Base.61airstreamCamperToolboxLid2", "Base.61shastaCamperToolboxLid2", "Base.61shastaCamperWings",
})

---------------------------------------------------------------------------
-- Trailers! (KI5, Workshop 3330403100)
---------------------------------------------------------------------------
add("BodyParts", {
    "Base.KI5trailersSplitDoors2", "Base.KI5trailersSplitDoorsRamp2",
})
add("Accessories", {
    "Base.KI5trailersMudflaps2", "Base.KI5trailersToolBox2",
    "Base.KI5trailersSideFlaresLarge2", "Base.KI5trailersSideFlaresMedium2", "Base.KI5trailersSideFlaresSmall2",
})

---------------------------------------------------------------------------
-- Constelar Motorhome (Workshop 3839864949) -- "Blindagem" = armor plating
---------------------------------------------------------------------------
add("BodyParts", {
    "Base.ConstelarBlind_CabineDir_Leve", "Base.ConstelarBlind_CabineDir_Pesada",
    "Base.ConstelarBlind_CabineEsq_Leve", "Base.ConstelarBlind_CabineEsq_Pesada",
    "Base.ConstelarBlind_CasaDir_Leve", "Base.ConstelarBlind_CasaDir_Pesada",
    "Base.ConstelarBlind_CasaEsq_Leve", "Base.ConstelarBlind_CasaEsq_Pesada",
    "Base.ConstelarBlind_Frente_Leve", "Base.ConstelarBlind_Frente_Pesada", "Base.ConstelarBlind_Frente_MataZumbi",
    "Base.ConstelarBlind_Parabrisa_Leve", "Base.ConstelarBlind_Parabrisa_Pesada",
    "Base.ConstelarBlind_Traseira_Leve", "Base.ConstelarBlind_Traseira_Pesada",
})

---------------------------------------------------------------------------
-- HUMMER H3 (Workshop 3832058760)
---------------------------------------------------------------------------
add("BodyParts", {
    "Base.PibeH3ArmorBullbar2", "Base.PibeH3ArmorPlow2", "Base.PibeH3ArmorRamFront2",
    "Base.PibeH3RamRearBumper2", "Base.PibeH3RearBumper2",
    "Base.PibeH3ArmorWindshield2", "Base.PibeH3ArmorWindowFront2",
    "Base.PibeH3ArmorWindowRear2", "Base.PibeH3ArmorRearWindow2",
})
add("Accessories", {
    "Base.PibeH3RoofRack2", "Base.PibeH3Snorkel2",
})
-- Base.PibeH3RollBar2 is really the "H3 Roof LED Light Bar" (in-game name):
-- repaired with wire + electronics scrap by "Fix Lightbar" instead.

---------------------------------------------------------------------------
-- W900 Semi-Truck (Workshop 3409472393)
---------------------------------------------------------------------------
add("BodyParts", {
    "Base.SemiTrailerArmor2", "Base.SemiTruckArmorFront_Item2", "Base.SemiTruckArmorRear_Item2",
    "Base.SemiTruckArmorTires_Item2", "Base.SemiTruckBullbar_Item2",
})
add("Accessories", {
    "Base.TrailerLadder2", "Base.TrailerRoofrack2",
})
-- Fuel/cistern tanks: their names (Tank125_2...) never contain "GasTank".
add("GasTank", {
    "Base.Tank125_2", "Rotators.Tank125_2",
    "Base.Tank2000_2", "Base.Tank2000W_2", "Base.Tank2000M_2",
    "Rotators.Tank750_2",
})

