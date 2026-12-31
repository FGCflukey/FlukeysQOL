-- Cut Down Gate: right-click option on a security gate.
-- Requirements and the gate sprite list live in shared/SecurityGate_Util.lua
-- so this menu and the server check exactly the same things.

require "SecurityGate_Util"

BlowtorchGateRemoval = {}

local function getGateNear(player)
    local sq = player:getSquare()
    if not sq then return nil end
    local gate = SecurityGate.getGateOnSquare(sq)
    if gate then return gate end
    return SecurityGate.getGateOnSquare(sq:getAdjacentSquare(player:getDir()))
end

function BlowtorchGateRemoval.onFillWorldObjectContextMenu(playerNum, context, worldobjects, test)
    if test then return end
    local player = getSpecificPlayer(playerNum)
    if not player then return end

    local gateObj = getGateNear(player)
    if gateObj and SecurityGate.canCut(player) then
        context:addOption("Cut Down Gate", worldobjects, BlowtorchGateRemoval.startCutting, player, gateObj)
    end
end

function BlowtorchGateRemoval.startCutting(worldobjects, player, gateObj)
    -- The gate's own square: the server looks the gate up at these coords
    -- Welder's mask goes on before cutting and comes off after.
    TorchMask.queueWithMask(player, ISCutGateAction:new(player, gateObj:getSquare(), gateObj, SecurityGate.CutReq.time))
end

Events.OnFillWorldObjectContextMenu.Add(BlowtorchGateRemoval.onFillWorldObjectContextMenu)
