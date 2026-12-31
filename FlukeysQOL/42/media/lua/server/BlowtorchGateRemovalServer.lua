-- Cut Down Gate: server authority.
--
-- The server re-checks everything, then does every change itself so all
-- clients stay in sync: removes the gate, uses 1 torch fuel (synced with
-- sendItemStats / sendRemoveItemFromContainer), drops scrap, gives XP.

require "SecurityGate_Util"

local DEBUG = false
local function dbg(msg) if DEBUG then print("[BlowtorchGateRemoval:Server] " .. tostring(msg)) end end

local function playerIsNearSquare(player, square)
    local psq = player:getSquare()
    if not psq or not square or psq:getZ() ~= square:getZ() then return false end
    return math.abs(psq:getX() - square:getX()) <= 1 and math.abs(psq:getY() - square:getY()) <= 1
end

-- One torch use, never below zero. Same pattern as CarPartRepair_Server.
local function useTorch(torch)
    local container = torch:getContainer()
    for i = 1, SecurityGate.CutReq.torchUses do
        if not torch:getContainer() or torch:getCurrentUses() <= 0 then break end
        torch:Use()
    end
    if torch:getContainer() then
        sendItemStats(torch)
    elseif container then
        sendRemoveItemFromContainer(container, torch)
    end
end

local function OnClientCommand(module, command, player, args)
    if module ~= "BlowtorchGateRemoval" or command ~= "cutGate" then return end

    if not player or not args or not args.x or not args.y or not args.z then
        dbg("Rejected: missing player or coordinates")
        return
    end
    local who = tostring(player:getUsername())

    local square = getCell():getGridSquare(args.x, args.y, args.z)
    if not square then dbg("Rejected: invalid square"); return end
    if not playerIsNearSquare(player, square) then dbg("Rejected: " .. who .. " not near target square"); return end

    local gateObj = SecurityGate.getGateOnSquare(square)
    if not gateObj then dbg("Rejected: no gate here (already cut?)"); return end

    if not SecurityGate.canCut(player) then
        dbg("Rejected: " .. who .. " missing torch fuel / welding mask / Welding " .. SecurityGate.CutReq.weldLevel)
        return
    end
    if not TorchMask.isWorn(player) then
        dbg("Rejected: " .. who .. " welding mask not worn")
        return
    end

    local torch = SecurityGate.findTorch(player:getInventory())
    useTorch(torch)

    square:transmitRemoveItemFromSquare(gateObj)
    square:RemoveTileObject(gateObj)

    local dropCount = ZombRand(0, 6) -- 0-5 scrap
    for i = 1, dropCount do
        square:AddWorldInventoryItem("Base.ScrapMetal", 0, 0, 0)
    end

    addXp(player, Perks.MetalWelding, SecurityGate.CutReq.xp)

    dbg("Gate cut by " .. who .. " at " .. args.x .. "," .. args.y .. "," .. args.z .. ", scrap " .. dropCount)
end

Events.OnClientCommand.Add(OnClientCommand)
