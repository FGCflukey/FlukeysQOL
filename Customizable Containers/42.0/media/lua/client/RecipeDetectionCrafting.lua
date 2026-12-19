require "daneLibrary_Recipes"

function CCApplyCraftingRecipeDetection()
    local craftableFannyPack = SandboxVars
        and SandboxVars.CustomizableRecipes
        and SandboxVars.CustomizableRecipes.CraftableFannyPack == true

    if not craftableFannyPack then
        daneLibrary.Recipes.hide("Craft Fanny Pack")
    end

    if RecipeDetectionCContainer then
        RecipeDetectionCContainer()
    end
end

Events.OnLoad.Add(CCApplyCraftingRecipeDetection)
Events.OnGameStart.Add(CCApplyCraftingRecipeDetection)
