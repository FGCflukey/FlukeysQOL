-- shared/ClothingSalvage/ClothingSalvage_Defs.lua
--
-- Clothing Salvage: rip clothing one at a time or all at once.
--
--   * Clothing the game can already rip (t-shirts, jeans, leather jackets...)
--     uses the game's own rip recipe. "Rip All" just queues that recipe once
--     per item, so the game itself does the ripping and its own yield rules.
--   * Clothing the game won't rip (shoes, socks, underwear, gloves, belts,
--     holsters, wallets, ties, bandanas...) is listed below and salvaged by
--     our own server-side code.
--   * Both give Tailoring XP by material (ClothingSalvage_RipXP.lua and the
--     server file), always on the server.
--
-- Shared by the client menu and the server, so both check the same rules.

ClothingSalvage = ClothingSalvage or {}

-- Tailoring XP per item, by what it's made of
ClothingSalvage.XP = { leather = 5, denim = 2, cloth = 1 }

ClothingSalvage.Output = {
    leather = "Base.LeatherStrips",
    denim   = "Base.DenimStrips",
    cloth   = "Base.RippedSheets",
}

-- Ticks per item for our salvage action (game rips use their own times)
ClothingSalvage.Time = { small = 100, large = 150 }

---------------------------------------------------------
-- Items the game won't rip. Grouped by material, then by how much
-- material they give. Built from the game's own item list (every wearable
-- with no rip tag), keeping only the ones really made of leather, denim
-- or cloth. Armour, jewellery, plastic, tarp and garbage-bag items are
-- deliberately left out.
---------------------------------------------------------
local LIST = {
    leather = {
        [1] = {
            "Gloves_LeatherGloves", "Gloves_LeatherGlovesBlack", "Gloves_LeatherGlovesBrown",
            "Gloves_FingerlessLeatherGloves", "Gloves_FingerlessLeatherGloves_Black",
            "Gloves_FingerlessLeatherGloves_Brown", "Gloves_LeatherWrap",
            "Gloves_BoxingBlue", "Gloves_BoxingRed",
            "Gloves_IceHockeyGloves", "Gloves_IceHockeyGloves_Black",
            "Gloves_IceHockeyGloves_Blue", "Gloves_IceHockeyGloves_White",
            "Bra_Strapless_Hide", "Bra_Straps_Hide", "Briefs_Hide", "Underpants_Hide",
            "Wallet", "Wallet_Female", "Wallet_Male", "Wallet_Hide",
            "HolsterAnkle",
        },
        [2] = {
            "Belt2", "HolsterSimple", "HolsterSimple_Black", "HolsterSimple_Brown",
            "HolsterSimple_Green", "HolsterDouble", "HolsterShoulder", "Holster_Hide",
            "Shoes_ArmyBoots", "Shoes_ArmyBootsDesert", "Shoes_BlackBoots", "Shoes_Black",
            "Shoes_Brown", "Shoes_Bowling", "Shoes_Fancy", "Shoes_Random", "Shoes_Strapped",
            "Shoes_CowboyBoots", "Shoes_CowboyBoots_Black", "Shoes_CowboyBoots_Brown",
            "Shoes_CowboyBoots_Fancy", "Shoes_CowboyBoots_SnakeSkin",
            "Shoes_HikingBoots", "Shoes_RidingBoots", "Shoes_WorkBoots",
            "Shoes_HideBoots", "Shoes_CrudeLeatherFootwear", "Shoes_LeatherWrap",
        },
        [3] = { "Trousers_Hide", "Trousers_DeerHide" },
    },
    denim = {
        [1] = { "Briefs_Denim", "Gloves_DenimWrap" },
    },
    cloth = {
        [1] = {
            -- socks and legwear
            "Socks_Ankle", "Socks_Ankle_Black", "Socks_Ankle_White", "Socks_Heavy",
            "Socks_Long", "Socks_Long_Black", "Socks_Long_White", "Socks_LegWarmers",
            -- underwear
            "Boxers_Hearts", "Boxers_RedStripes", "Boxers_Silk_Black", "Boxers_Silk_Red", "Boxers_White",
            "Briefs_AnimalPrints", "Briefs_White", "Briefs_Rag", "Briefs_Burlap",
            "Briefs_SmallTrunks_Black", "Briefs_SmallTrunks_Blue", "Briefs_SmallTrunks_Red",
            "Briefs_SmallTrunks_WhiteTINT",
            "FrillyUnderpants_Black", "FrillyUnderpants_Pink", "FrillyUnderpants_Red",
            "Underpants_AnimalPrint", "Underpants_Black", "Underpants_RedSpots", "Underpants_White",
            "Bra_Strapless_AnimalPrint", "Bra_Strapless_Black", "Bra_Strapless_FrillyBlack",
            "Bra_Strapless_FrillyPink", "Bra_Strapless_FrillyRed", "Bra_Strapless_RedSpots",
            "Bra_Strapless_White", "Bra_Straps_AnimalPrint", "Bra_Straps_Black",
            "Bra_Straps_FrillyBlack", "Bra_Straps_FrillyPink", "Bra_Straps_FrillyRed", "Bra_Straps_White",
            "Corset", "Corset_Black", "Corset_Red",
            "Bikini_Pattern01", "Bikini_TINT", "Swimsuit_TINT",
            "SwimTrunks_Blue", "SwimTrunks_Green", "SwimTrunks_Red", "SwimTrunks_Yellow",
            -- gloves
            "Gloves_FingerlessGloves", "Gloves_HuntingCamo", "Gloves_LongWomenGloves",
            "Gloves_WhiteTINT", "Gloves_RagWrap", "Gloves_BurlapWrap",
            -- ties, bandanas, masks, hats
            "Tie_Full", "Tie_Worn", "Tie_Full_Spiffo", "Tie_Worn_Spiffo", "Tie_BowTieFull", "Tie_BowTieWorn",
            "Hat_Bandana", "Hat_BandanaTINT", "Hat_Bandana_Green", "Hat_BandanaTied",
            "Hat_BandanaTiedTINT", "Hat_BandanaTied_Green", "Hat_RagBandana", "Hat_RagBandanaTied",
            "Hat_BandanaMask", "Hat_BandanaMaskTINT", "Hat_BandanaMask_Green", "Hat_RagBandanaMask",
            "Hat_BalaclavaFace", "Hat_BalaclavaFull", "Hat_WoolyHat",
            -- cloth shoes
            "Shoes_BlueTrainers", "Shoes_RedTrainers", "Shoes_TrainerTINT", "Shoes_Sandals",
            "Shoes_Slippers", "Shoes_FlipFlop", "Shoes_BurlapWrap", "Shoes_Twine",
            -- other
            "Shorts_HockeyPants", "Shorts_HockeyPants_Black", "Shorts_HockeyPants_Red",
            "Shorts_HockeyPants_UniBlue", "Shorts_HockeyPants_White",
            -- AHZ Clothing (Workshop 3388910383 / 3744506717): all cotton but
            -- shipped with no rip tag, so the game never offers Rip on them.
            -- Harmless when that mod isn't installed (the names just never match).
            "ahzfitnesssocks", "ahzfitnessarms", "ahzfitnesspants", "ahzfitnessbra",
            "ahzuwhighwaist_t", "ahzuwtightsshort",
            "ahzshortpleatedskirt", "ahzshortpleatedskirt_close",
            "ahzshortpleatedskirt_t", "ahzshortpleatedskirt_t_close",
            "ahzshortpleatedskirt_t_plaid1", "ahzshortpleatedskirt_t_plaid1_close",
            "ahzshortpleatedskirt_t_plaid2", "ahzshortpleatedskirt_t_plaid2_close",
            "ahzpleatedminiskirt", "ahzpleatedminiskirt_t",
            "ahzpleatedminiskirt_t_plaid1", "ahzpleatedminiskirt_t_plaid2",
        },
        [2] = {
            "Tshirt_IndieStoneDECAL",
            "ahztoplongsleeve", "ahztoplongsleevecut",
            "ShemaghScarf", "ShemaghScarf_Green", "ShemaghScarfFace", "ShemaghScarfFace_Green",
            "Hat_ShemaghFace", "Hat_ShemaghFace_Green", "Hat_ShemaghFace_Burlap", "Hat_ShemaghFace_Cotton",
            "Hat_ShemaghFull", "Hat_ShemaghFull_Green", "Hat_ShemaghFull_Burlap", "Hat_ShemaghFull_Cotton",
        },
    },
}

-- fullType -> { material = "leather", count = 2 }
ClothingSalvage.Items = {}
for material, bySize in pairs(LIST) do
    for count, types in pairs(bySize) do
        for _, t in ipairs(types) do
            ClothingSalvage.Items["Base." .. t] = { material = material, count = count }
        end
    end
end

---------------------------------------------------------
-- Rules
---------------------------------------------------------

function ClothingSalvage.salvageInfo(item)
    return item and ClothingSalvage.Items[item:getFullType()] or nil
end

-- Which of the game's own rip recipes takes this item (nil if none)
function ClothingSalvage.gameRipRecipe(item)
    if not item or not item.hasTag then return nil end
    if item:hasTag(ItemTag.RIP_CLOTHING_COTTON) then return "RipClothing" end
    if item:hasTag(ItemTag.RIP_CLOTHING_DENIM) or item:hasTag(ItemTag.RIP_CLOTHING_LEATHER) then
        return "RipDenimClothing"
    end
    return nil
end

-- Material of an item the game rips, for XP
function ClothingSalvage.gameRipMaterial(item)
    if not item or not item.hasTag then return nil end
    if item:hasTag(ItemTag.RIP_CLOTHING_LEATHER) then return "leather" end
    if item:hasTag(ItemTag.RIP_CLOTHING_DENIM) then return "denim" end
    if item:hasTag(ItemTag.RIP_CLOTHING_COTTON) then return "cloth" end
    return nil
end

-- Scissors or a sharp knife, anywhere in the player's bags, not dull/broken.
local function goodTool(it)
    if it:isBroken() then return false end
    if it.isDull and it:isDull() then return false end
    return true
end
function ClothingSalvage.findTool(inv)
    return inv:getFirstTagEvalRecurse(ItemTag.SCISSORS, goodTool)
        or inv:getFirstTagEvalRecurse(ItemTag.SHARP_KNIFE, goodTool)
end

-- Is the item free to be cut up? Returns false + a short reason if not.
function ClothingSalvage.canSalvage(player, item)
    local info = ClothingSalvage.salvageInfo(item)
    if not info then return false, "not salvageable" end
    if item:isWorn() or player:isEquippedClothing(item) or player:isEquipped(item) then
        return false, "worn or equipped"
    end
    if item.getInventory then
        local inner = item:getInventory()
        if inner and not inner:isEmpty() then return false, "not empty" end
    end
    if not ClothingSalvage.findTool(player:getInventory()) then return false, "no scissors or sharp knife" end
    return true
end
