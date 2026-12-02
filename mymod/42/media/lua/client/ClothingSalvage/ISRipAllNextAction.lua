-- client/ClothingSalvage/ISRipAllNextAction.lua
--
-- The step between two rips in "Rip All". Client-only, changes nothing.
--
-- Queuing every rip up front made them run back-to-back faster than the
-- server could answer: the next rip started while the server was still
-- finishing the last one, so it felt overlapped, and the game's
-- move-the-scissors-in-and-out-of-the-bag per item could race the
-- server's "scissors lost condition" update (SyncItemFields error).
--
-- So Rip All now does one rip at a time. After each rip, this waits until
-- the server has actually removed the ripped item from your inventory
-- (plus a short pause), and only then starts the next rip, worked out
-- fresh from where everything really is at that moment.

require "TimedActions/ISBaseTimedAction"

ISRipAllNextAction = ISBaseTimedAction:derive("ISRipAllNextAction")

local MIN_WAIT_MS = 400   -- breathing room even when the server is quick
local MAX_WAIT_MS = 4000  -- never hang the queue if an update goes missing

function ISRipAllNextAction:isValid() return true end

function ISRipAllNextAction:update()
    local waited = getTimestampMs() - self.startMs
    local gone = self.doneId == nil
        or self.character:getInventory():getItemWithIDRecursiv(self.doneId) == nil
    if (gone and waited >= MIN_WAIT_MS) or waited >= MAX_WAIT_MS then
        if not gone then ClothingSalvage.ripAllLog("server never confirmed item " .. tostring(self.doneId) .. ", carrying on") end
        self:forceComplete()
    end
end

function ISRipAllNextAction:start()
    self.startMs = getTimestampMs()
end

function ISRipAllNextAction:stop()
    ClothingSalvage.ripAllFinish(self.character, self.state)
    ISBaseTimedAction.stop(self)
end

function ISRipAllNextAction:perform()
    ISBaseTimedAction.perform(self)
    ClothingSalvage.ripAllStep(self.character, self.state)
end

function ISRipAllNextAction:new(character, doneId, state)
    local o = ISBaseTimedAction.new(self, character)
    o.doneId = doneId
    o.state = state
    o.maxTime = -1
    o.stopOnWalk = false
    o.stopOnRun = false
    o.stopOnAim = false
    return o
end
