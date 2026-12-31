-- server/items/InfectionCure_OnCraft.lua
--
-- OnCreate for the blood-cure mortar recipes (FillSyringesWithBlood,
-- FillTestTubeWithBaseSerum): +2 First Aid (Doctor) XP.
--
-- B42 calls OnCreate as (craftRecipeData, character), and only where the
-- craft is authoritative: the server in MP, the game itself in single
-- player. So the crafter comes from the arguments, never getPlayer()
-- (which is nil on a dedicated server), and XP goes through addXp so it
-- syncs to the client. The mortar sound is already played by the
-- recipe's MixingMortarPestle timed action, so nothing is played here.

function OnCreate_FilledSyringes(_craftRecipeData, character)
    if not character then return end
    addXp(character, Perks.Doctor, 2)
end
