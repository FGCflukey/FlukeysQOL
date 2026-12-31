-- media/lua/server/BladeRepair/BladeRepair_Server.lua
--
-- The only place a blade repair actually happens. Re-checks everything
-- the client checked (never trusts it), consumes materials, restores the
-- weapon, then pushes the changes to the owning client.
--
-- syncItemFields() is enough for the weapon: SyncItemFieldsPacket carries
-- condition, head condition, sharpness and haveBeenRepaired (checked in
-- the 42.x jar).

if isClient() then return end

local DEBUG = false
local function dbg(msg) if DEBUG then print("[BladeRepair:Server] " .. tostring(msg)) end end

local function reply(player, success, reason)
    sendServerCommand(player, "BladeRepair", "result", { success = success, reason = reason })
end

-- Use() the torch N times, never below 0 (torches are KeepOnDeplete and
-- stay in the container at 0, so Use() alone would push them negative).
local function drainTorch(torch, uses)
    local container = torch:getContainer()
    for _ = 1, uses do
        if not torch:getContainer() or torch:getCurrentUses() <= 0 then break end
        torch:Use()
    end
    if torch:getContainer() then
        sendItemStats(torch)
    elseif container then
        sendRemoveItemFromContainer(container, torch)
    end
end

-- Remove `count` scrap metal, wherever in the player's bags it sits.
-- Each piece's container is captured BEFORE Remove() clears the link.
local function takeScrap(inv, count)
    local all = inv:getAllTypeRecurse(BladeRepair.Req.scrapType)
    for i = 0, math.min(count, all:size()) - 1 do
        local piece = all:get(i)
        local container = piece:getContainer() or inv
        container:Remove(piece)
        sendRemoveItemFromContainer(container, piece)
    end
end

-- Light whetstone wear: rolls against the whetstone's OWN
-- ConditionLowerChanceOneIn (1 in 10 for a Whetstone, 1 in 5 for a
-- Crude Whetstone) and loses 1 condition on a hit.
local function wearWhetstone(stone)
    local oneIn = math.max(1, stone:getConditionLowerChance())
    if ZombRand(oneIn) == 0 then
        stone:setCondition(math.max(0, stone:getCondition() - 1))
        stone:syncItemFields()
        dbg("whetstone wore down to " .. stone:getCondition())
    end
end

local function restoreWeapon(item)
    local ft = item:getFullType()

    -- Condition first: anything derived from condition is then computed
    -- from the restored value.
    item:setCondition(item:getConditionMax())

    if item:hasHeadCondition() then
        item:setHeadCondition(item:getHeadConditionMax())
        local fresh = instanceItem(ft)
        if fresh then item:setTimesHeadRepaired(fresh:getTimesHeadRepaired()) end
    end

    item:setHaveBeenRepaired(BladeRepair.getFreshRepairCount(ft))

    if item:hasSharpness() then
        item:setSharpness(item:getMaxSharpness())
    end

    if DEBUG then
        dbg("restored " .. ft
            .. " cond=" .. tostring(item:getCondition()) .. "/" .. tostring(item:getConditionMax())
            .. " sharp=" .. tostring(item:hasSharpness() and item:getSharpness())
            .. "/" .. tostring(item:hasSharpness() and item:getMaxSharpness())
            .. " repaired=" .. tostring(item:getHaveBeenRepaired()))
    end

    item:syncItemFields()
end

local function OnClientCommand(module, command, player, args)
    if module ~= "BladeRepair" or command ~= "repair" then return end
    if not player or not args or not args.itemID then return end

    local inv = player:getInventory()
    local item = BladeRepair.findItemByID(inv, args.itemID)
    if not item then
        dbg("item " .. tostring(args.itemID) .. " not in player inventory")
        return reply(player, false, "Weapon not found")
    end
    if not BladeRepair.isRepairable(item) then
        return reply(player, false, "That can't be repaired this way")
    end
    if not BladeRepair.needsRepair(item) then
        return reply(player, false, "It's already in perfect shape")
    end

    local ok, lines = BladeRepair.check(player, item)
    if not ok then
        for _, l in ipairs(lines) do
            if not l.ok then return reply(player, false, "Missing " .. l.label) end
        end
        return reply(player, false, "Missing requirements")
    end
    if not TorchMask.isWorn(player) then
        return reply(player, false, "Welder's mask not worn")
    end

    -- Re-fetched here, server-side, after the check passed.
    local whetstone = BladeRepair.findWhetstone(inv)
    local torch     = BladeRepair.findTorch(inv)

    drainTorch(torch, BladeRepair.Req.torchUses)
    takeScrap(inv, BladeRepair.Req.scrapCount)
    wearWhetstone(whetstone)
    -- Welder's mask is required but not consumed.

    restoreWeapon(item)

    addXp(player, Perks[BladeRepair.Req.xpPerk], BladeRepair.Req.xpAward)

    reply(player, true)
end
Events.OnClientCommand.Add(OnClientCommand)
