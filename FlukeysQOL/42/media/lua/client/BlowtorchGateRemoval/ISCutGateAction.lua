-- Cut Down Gate: timed action (client side = animation, sound, sparks only).
--
-- Everything that changes an item or the world happens on the server
-- (BlowtorchGateRemovalServer.lua): torch fuel, gate removal, scrap, XP.
-- This used to drain the torch, re-add it to its bag, give XP and swap the
-- welding mask on here in the client only -- none of which the server ever
-- saw, so the client's inventory drifted out of sync with the server's
-- (duplicate item IDs, rejected equip packets, later actions silently
-- ignored). The mask is now put on and taken off with vanilla's own wear /
-- unequip actions around this one (client/TorchMask_Queue.lua), and the
-- server checks it is worn.

require "SecurityGate_Util"

ISCutGateAction = ISBaseTimedAction:derive("ISCutGateAction")

function ISCutGateAction:isValid()
    if not self.obj or not self.character then return false end
    -- Gate already gone (someone else cut it). Tools are checked when the
    -- action is queued and again by the server, not every frame.
    return self.obj:getSquare() ~= nil
end

function ISCutGateAction:update()
    self.character:faceThisObject(self.obj)
    self.character:setMetabolicTarget(Metabolics.HeavyWork)
end

function ISCutGateAction:start()
    -- Torch shown in hand for the animation only (visual, no item move)
    self.torch = SecurityGate.findTorch(self.character:getInventory())
    self:setActionAnim("BlowTorch")
    self:setOverrideHandModels(self.torch, nil)
    self.character:reportEvent("EventBlowTorch")
    self.sound = self.character:playSound("BlowTorch")
end

function ISCutGateAction:stop()
    if self.sound then self.character:stopOrTriggerSound(self.sound) end
    ISBaseTimedAction.stop(self)
end

function ISCutGateAction:perform()
    if self.sound then self.character:stopOrTriggerSound(self.sound) end

    -- The server re-checks everything, then removes the gate, uses the
    -- torch fuel, drops scrap and gives XP.
    sendClientCommand(self.character, "BlowtorchGateRemoval", "cutGate", {
        x = self.square:getX(),
        y = self.square:getY(),
        z = self.square:getZ(),
    })

    ISBaseTimedAction.perform(self)
end

function ISCutGateAction:new(character, square, obj, time)
    local o = ISBaseTimedAction.new(self, character)
    o.square = square
    o.obj = obj
    o.maxTime = time
    o.stopOnWalk = true
    o.stopOnRun = true
    return o
end
