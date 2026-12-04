-- client/WallRepair/ISPatchWallCracksAction.lua
--
-- Patch the cracks on one wall tile. Client side is the animation, sound
-- and tools in hand only; the server (WallRepair_Server.lua) checks
-- everything again, removes the cracks, uses the plaster/concrete and
-- gives the XP.

require "TimedActions/ISBaseTimedAction"
require "WallRepair/WallRepair_Defs"

local DEBUG = false
local function dbg(msg) if DEBUG then print("[WallRepair:Action] " .. tostring(msg)) end end

ISPatchWallCracksAction = ISBaseTimedAction:derive("ISPatchWallCracksAction")

function ISPatchWallCracksAction:isValid()
    local ok, why = WallRepair.canPatch(self.character, self.wall)
    if not ok and not self.loggedInvalid then
        self.loggedInvalid = true
        dbg("cancelled before sending: " .. tostring(why))
    end
    return ok and true or false
end

function ISPatchWallCracksAction:waitToStart()
    self.character:faceLocation(self.square:getX(), self.square:getY())
    return self.character:shouldBeTurning()
end

function ISPatchWallCracksAction:update()
    self.character:faceLocation(self.square:getX(), self.square:getY())
    self.character:setMetabolicTarget(Metabolics.MediumWork)
end

function ISPatchWallCracksAction:start()
    local inv = self.character:getInventory()
    self.trowel = WallRepair.findTrowel(inv)
    self.material = WallRepair.findMaterial(inv, WallRepair.isInterior(self.wall))
    self:setActionAnim(CharacterActionAnims.Paint)
    self:setOverrideHandModels(self.trowel, self.material)
    self.sound = self.character:playSound("Plastering")
end

function ISPatchWallCracksAction:stop()
    if self.sound then self.character:stopOrTriggerSound(self.sound) end
    ISBaseTimedAction.stop(self)
end

function ISPatchWallCracksAction:perform()
    if self.sound then self.character:stopOrTriggerSound(self.sound) end
    local sprite = self.wall:getSprite() and self.wall:getSprite():getName()
    sendClientCommand(self.character, "WallRepair", "patch", {
        x = self.square:getX(), y = self.square:getY(), z = self.square:getZ(),
        index = self.square:getObjects():indexOf(self.wall),
        sprite = sprite,
    })
    dbg("sent patch request for " .. tostring(sprite) .. " at " .. self.square:getX() .. "," .. self.square:getY() .. "," .. self.square:getZ())
    ISBaseTimedAction.perform(self)
end

function ISPatchWallCracksAction:new(character, wall)
    local o = ISBaseTimedAction.new(self, character)
    o.wall = wall
    o.square = wall:getSquare()
    o.maxTime = character:isTimedActionInstant() and 1 or WallRepair.TIME
    return o
end
