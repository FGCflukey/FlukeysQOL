-- client/ClothingSalvage/ClothingSalvage_Menu.lua
--
-- Right-click a piece of clothing, a stack, or several selected items:
--   * "Rip All (N)"        clothing the game can rip: queues the game's own
--                          rip recipe once per item (the game's "Rip
--                          Clothing" option still does just one).
--   * "Salvage Clothing"   clothing the game won't rip: One / All (N).
--
-- Only the items you right-clicked or selected are used. Worn or equipped
-- items are never touched, and "All" skips favourites (rip a favourite
-- on its own if you really mean it).

require "ClothingSalvage/ClothingSalvage_Defs"
require "ClothingSalvage/ISSalvageClothingAction"

local DEBUG = false
local function dbg(msg) if DEBUG then print("[ClothingSalvage:Menu] " .. tostring(msg)) end end

-- Every real item in the selection, once each (a stack's list repeats
-- its first item, so de-duplicate by ID).
local function selectedItems(items)
    local out, seen = {}, {}
    local function add(it)
        if it and it.getID and not seen[it:getID()] then
            seen[it:getID()] = true
            table.insert(out, it)
        end
    end
    for _, v in ipairs(items) do
        if type(v) == "table" and v.items then
            for _, it in ipairs(v.items) do add(it) end
        else
            add(v)
        end
    end
    return out
end

local function isFree(player, item)
    return not (item:isWorn() or player:isEquippedClothing(item) or player:isEquipped(item))
end

local recipeCache = {}
local function gameRecipe(name)
    if recipeCache[name] == nil then
        recipeCache[name] = getScriptManager():getCraftRecipe(name) or false
    end
    return recipeCache[name] or nil
end

---------------------------------------------------------
-- Rip All: the game's own rip, once per item
---------------------------------------------------------
local function ripAll(list, playerNum)
    for _, entry in ipairs(list) do
        ISInventoryPaneContextMenu.OnNewCraft(entry.item, entry.recipe, playerNum, false)
    end
    dbg("queued game rip x" .. #list)
end

---------------------------------------------------------
-- Salvage: our own action, once per item
---------------------------------------------------------
local function salvage(list, player)
    for _, item in ipairs(list) do
        ISInventoryPaneContextMenu.transferIfNeeded(player, item)
        ISTimedActionQueue.add(ISSalvageClothingAction:new(player, item))
    end
    dbg("queued salvage x" .. #list)
end

local function greyOut(option, text)
    option.notAvailable = true
    local tip = ISInventoryPaneContextMenu.addToolTip()
    tip.description = text
    option.toolTip = tip
end

local function onFillMenu(playerNum, context, items)
    local player = getSpecificPlayer(playerNum)
    if not player then return end
    local all = selectedItems(items)
    if #all == 0 then return end

    local rippable, salvageAll, salvageFirst = {}, {}, nil
    for _, item in ipairs(all) do
        if isFree(player, item) then
            local rName = ClothingSalvage.gameRipRecipe(item)
            local recipe = rName and gameRecipe(rName)
            if recipe then
                if not item:isFavorite() then table.insert(rippable, { item = item, recipe = recipe }) end
            elseif ClothingSalvage.salvageInfo(item) then
                salvageFirst = salvageFirst or item
                if not item:isFavorite() then table.insert(salvageAll, item) end
            end
        end
    end

    -- Rip All (the game's own option already covers a single item)
    if #rippable >= 2 then
        context:addOption(getText("ContextMenu_ClothingSalvage_RipAll", #rippable), rippable, ripAll, playerNum)
    end

    -- Salvage
    if salvageFirst then
        local hasTool = ClothingSalvage.findTool(player:getInventory()) ~= nil
        local label = getText("ContextMenu_ClothingSalvage_Salvage")
        if not hasTool then
            greyOut(context:addOption(label), getText("ContextMenu_ClothingSalvage_NeedTool"))
            return
        end

        -- Items that would be refused right now (e.g. a wallet with money in it)
        local ready = {}
        for _, item in ipairs(salvageAll) do
            if ClothingSalvage.canSalvage(player, item) then table.insert(ready, item) end
        end
        local firstOk, why = ClothingSalvage.canSalvage(player, salvageFirst)

        if #ready <= 1 then
            local opt = context:addOption(label, { salvageFirst }, salvage, player)
            if not firstOk then
                greyOut(opt, why == "not empty" and getText("ContextMenu_ClothingSalvage_NotEmpty")
                    or getText("ContextMenu_ClothingSalvage_NeedTool"))
            end
        else
            local opt = context:addOption(label)
            local sub = ISContextMenu:getNew(context)
            context:addSubMenu(opt, sub)
            local one = sub:addOption(getText("ContextMenu_ClothingSalvage_One"), { salvageFirst }, salvage, player)
            if not firstOk then greyOut(one, getText("ContextMenu_ClothingSalvage_NotEmpty")) end
            sub:addOption(getText("ContextMenu_ClothingSalvage_All", #ready), ready, salvage, player)
        end
    end
end

Events.OnFillInventoryObjectContextMenu.Add(onFillMenu)
