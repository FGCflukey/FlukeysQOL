-- media/lua/client/AnyClothesRepair/ClothingRepair_NearbyMaterials.lua
--
-- Clothing repair (the garment window's right-click menu) can use thread,
-- needle and fabric from nearby containers -- the wardrobe / crate / shelf
-- shown in your loot panel -- not just from your own inventory. The
-- character fetches what's needed, sews, then puts the leftovers (needle,
-- thread, unused fabric, and the garment itself if it came from a
-- container) back where they came from.
--
-- Vanilla already does the fetching (repairClothing / removePatch transfer
-- anything not in main inventory, walking over if needed) and the putting
-- back (ISCraftingUI.ReturnItemsToOriginalContainer, used by crafting; it
-- skips used-up items and respects the Disorganized trait). Vanilla's menu
-- just never LOOKS outside the inventory, so this replaces only the menu.
-- If anything here throws, the vanilla menu is used instead.
--
-- Client-only: all real changes go through vanilla's own timed actions.

require "ISUI/ISGarmentUI"
require "ISUI/ISInventoryPaneContextMenu"
require "ISUI/ISCraftingUI"

local DEBUG = false
local function dbg(msg) if DEBUG then print("[ClothingRepairNearby] " .. tostring(msg)) end end

local FABRIC_TYPES = { "RippedSheets", "DenimStrips", "LeatherStrips" } -- same three vanilla offers

local function isThread(it)
    return it:getType() == "Thread" or it:hasTag(ItemTag.THREAD)
end
-- Thread uses left; a non-drainable thread-tagged item counts as 1 use.
local function threadUses(it)
    if it.getCurrentUses then return it:getCurrentUses() end
    return 1
end
local function isNeedle(it)
    return it:getType() == "Needle" or it:hasTag(ItemTag.SEWING_NEEDLE)
end

---------------------------------------------------------
-- Gather materials from every reachable container. The list is the
-- player's inventory + worn bags first, then the loot panel, so the
-- character's own items are always preferred over a crate's.
---------------------------------------------------------
local function gather(player)
    local mats = { threads = {}, needle = nil, fabrics = {} }
    for _, ft in ipairs(FABRIC_TYPES) do mats.fabrics[ft] = {} end

    local seen = {}
    local containers = ISInventoryPaneContextMenu.getContainers(player)
    if not containers then return mats end
    for c = 0, containers:size() - 1 do
        local items = containers:get(c):getItems()
        for i = 0, items:size() - 1 do
            local it = items:get(i)
            local id = it:getID()
            if not seen[id] then
                seen[id] = true
                if isThread(it) and threadUses(it) > 0 then
                    table.insert(mats.threads, it)
                elseif isNeedle(it) then
                    mats.needle = mats.needle or it
                elseif mats.fabrics[it:getType()] then
                    table.insert(mats.fabrics[it:getType()], it)
                end
            end
        end
    end
    dbg("gather: threads=" .. #mats.threads .. " needle=" .. tostring(mats.needle ~= nil)
        .. " sheets=" .. #mats.fabrics.RippedSheets .. " denim=" .. #mats.fabrics.DenimStrips
        .. " leather=" .. #mats.fabrics.LeatherStrips)
    return mats
end

---------------------------------------------------------
-- Put-back bookkeeping. Remember each item that isn't in main inventory
-- (by ID, once), then after all sewing is queued, queue the return trips.
-- getContainer() is read at queue time, i.e. while the item is still in
-- its original container -- exactly how vanilla crafting does it.
---------------------------------------------------------
local function newReturnList(player)
    local list, ids = {}, {}
    local mainInv = player:getInventory()
    return {
        add = function(item)
            if item and not ids[item:getID()] and item:getContainer() ~= mainInv then
                ids[item:getID()] = true
                table.insert(list, item)
            end
        end,
        queue = function()
            if #list > 0 then
                dbg("returning " .. #list .. " item(s) to their containers")
                ISCraftingUI.ReturnItemsToOriginalContainer(player, list)
            end
        end,
    }
end

---------------------------------------------------------
-- Actions
---------------------------------------------------------
local function doRepair(player, clothing, part, fabric, thread, needle)
    local ret = newReturnList(player)
    ret.add(clothing); ret.add(thread); ret.add(needle)
    ISInventoryPaneContextMenu.repairClothing(player, clothing, part, fabric, thread, needle)
    ret.queue()
end

-- Patch every hole (onlyHoles) or pad every bare part, one fabric per part,
-- moving to the next thread when one runs out of uses.
local function doRepairAll(player, clothing, parts, fabrics, threads, needle, onlyHoles)
    local ret = newReturnList(player)
    ret.add(clothing); ret.add(needle)

    local fi, ti = 1, 1
    local usesLeft = threads[1] and threadUses(threads[1]) or 0
    for _, part in ipairs(parts) do
        local hole = clothing:getVisual():getHole(part) > 0
        local bare = not hole and clothing:getPatchType(part) == nil
        if (onlyHoles and hole) or (not onlyHoles and bare) then
            if not fabrics[fi] then break end
            while usesLeft <= 0 do
                ti = ti + 1
                if not threads[ti] then break end
                usesLeft = threadUses(threads[ti])
            end
            if usesLeft <= 0 then break end

            ret.add(threads[ti])
            ISInventoryPaneContextMenu.repairClothing(player, clothing, part, fabrics[fi], threads[ti], needle)
            fi = fi + 1
            usesLeft = usesLeft - 1
        end
    end
    ret.queue()
end

local function doRemove(player, clothing, part, needle)
    local ret = newReturnList(player)
    ret.add(clothing); ret.add(needle)
    ISInventoryPaneContextMenu.removePatch(player, clothing, part, needle)
    ret.queue()
end

local function doRemoveAll(player, clothing, parts, needle)
    local ret = newReturnList(player)
    ret.add(clothing); ret.add(needle)
    for _, part in ipairs(parts) do
        if clothing:getPatchType(part) then
            ISInventoryPaneContextMenu.removePatch(player, clothing, part, needle)
        end
    end
    ret.queue()
end

---------------------------------------------------------
-- Menu (same options and texts as vanilla's)
---------------------------------------------------------
local function addPatchOptions(self, context, part, mats)
    local clothing, player = self.clothing, self.chr
    if not clothing:getFabricType() then return end

    local hole = clothing:getVisual():getHole(part) > 0
    local text = hole and getText("ContextMenu_PatchHole") or getText("ContextMenu_AddPadding")
    local parent = context:addOption(text)
    local submenu = context:getNew(context)
    context:addSubMenu(parent, submenu)

    local thread = mats.threads[1]
    for _, ft in ipairs(FABRIC_TYPES) do
        local list = mats.fabrics[ft]
        local fabric = list[1]
        if fabric then
            local opt = submenu:addOption(fabric:getDisplayName(), player, doRepair, clothing, part, fabric, thread, mats.needle)
            opt.itemForTexture = fabric
            local tip = ISInventoryPaneContextMenu.addToolTip()
            local skill = getText("IGUI_perks_Tailoring") .. " :" .. player:getPerkLevel(Perks.Tailoring) .. " <LINE>" .. ISGarmentUI.ghs
            if clothing:canFullyRestore(player, part, fabric) then
                tip.description = skill .. getText("Tooltip_FullyRestore")
            else
                tip.description = skill .. getText("Tooltip_ScratchDefense") .. " +" .. Clothing.getScratchDefenseFromItem(player, fabric)
                    .. " <LINE> " .. getText("Tooltip_BiteDefense") .. " +" .. Clothing.getBiteDefenseFromItem(player, fabric)
            end
            opt.toolTip = tip

            -- "all" option: only when there's more than one part to do and
            -- more than one piece of this fabric
            if #list > 1 then
                local count = 0
                for _, p in ipairs(self.parts) do
                    local h = clothing:getVisual():getHole(p) > 0
                    if (hole and h) or (not hole and not h and clothing:getPatchType(p) == nil) then count = count + 1 end
                end
                if count > 1 then
                    local allText = (hole and getText("ContextMenu_PatchAllHoles") or getText("ContextMenu_AddPaddingAll")) .. " " .. fabric:getDisplayName()
                    local all = submenu:addOption(allText, player, doRepairAll, clothing, self.parts, list, mats.threads, mats.needle, hole)
                    all.itemForTexture = fabric
                    local allTip = ISInventoryPaneContextMenu.addToolTip()
                    allTip.description = (hole and getText("Tooltip_PatchAllHoles") or getText("Tooltip_AddPaddingToAll")) .. " " .. fabric:getDisplayName()
                    all.toolTip = allTip
                end
            end
        end
    end
end

local function addRemoveOptions(self, context, part, patch, mats)
    local clothing, player, needle = self.clothing, self.chr, mats.needle
    local opt = context:addOption(getText("ContextMenu_RemovePatch"), player, doRemove, clothing, part, needle)
    local tip = ISInventoryPaneContextMenu.addToolTip()
    opt.toolTip = tip

    local patches = clothing:getPatchesNumber()
    local allOpt, allTip
    if patches > 1 then
        allOpt = context:addOption(getText("ContextMenu_RemoveAllPatches"), player, doRemoveAll, clothing, self.parts, needle)
        allTip = ISInventoryPaneContextMenu.addToolTip()
        allOpt.toolTip = allTip
    end

    if needle then
        local chance = ISRemovePatch.chanceToGetPatchBack(player)
        tip.description = getText("Tooltip_GetPatchBack", chance) .. " <LINE>" .. ISGarmentUI.bhs
            .. getText("Tooltip_ScratchDefense") .. " -" .. patch:getScratchDefense()
            .. " <LINE> " .. getText("Tooltip_BiteDefense") .. " -" .. patch:getBiteDefense()
        if allTip then
            allTip.description = getText("Tooltip_GetPatchesBack", chance) .. " <LINE>" .. ISGarmentUI.bhs
                .. getText("Tooltip_ScratchDefense") .. " -" .. (patch:getScratchDefense() * patches)
                .. " <LINE> " .. getText("Tooltip_BiteDefense") .. " -" .. (patch:getBiteDefense() * patches)
        end
    else
        tip.description = getText("ContextMenu_CantRemovePatch")
        opt.notAvailable = true
        if allOpt then
            allTip.description = getText("ContextMenu_CantRemovePatch")
            allOpt.notAvailable = true
        end
    end
end

local function buildMenu(self, part, x, y)
    local context = ISContextMenu.get(self.chr:getPlayerNum(), x, y)
    local mats = gather(self.chr)

    local patch = self.clothing:getPatchType(part)
    if patch then
        addRemoveOptions(self, context, part, patch, mats)
        return context
    end

    local anyFabric = false
    for _, ft in ipairs(FABRIC_TYPES) do
        if mats.fabrics[ft][1] then anyFabric = true end
    end
    if not mats.threads[1] or not mats.needle or not anyFabric then
        local opt = context:addOption(getText("ContextMenu_Patch"))
        opt.notAvailable = true
        local tip = ISInventoryPaneContextMenu.addToolTip()
        tip.description = getText("ContextMenu_CantRepair")
        opt.toolTip = tip
        return context
    end

    addPatchOptions(self, context, part, mats)
    return context
end

---------------------------------------------------------
-- Hook: our menu, vanilla's on any error
---------------------------------------------------------
local vanillaDoContextMenu = ISGarmentUI.doContextMenu

function ISGarmentUI:doContextMenu(part, x, y)
    local ok, result = pcall(buildMenu, self, part, x, y)
    if ok then return result end
    print("[ClothingRepairNearby] error, using vanilla menu: " .. tostring(result))
    return vanillaDoContextMenu(self, part, x, y)
end
