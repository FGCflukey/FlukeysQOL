-- client/ClothingSalvage/ISSalvageClothingAction.lua
--
-- Salvage one piece of clothing the game won't rip. Client side is the
-- animation, sound and tool in hand only; the server
-- (ClothingSalvage_Server.lua) removes the item, gives the material and
-- the XP. Queue one per item for "Salvage All".

require "TimedActions/ISBaseTimedAction"
require "ClothingSalvage/ClothingSalvage_Defs"

local DEBUG = false
local function dbg(msg) if DEBUG then print("[ClothingSalvage:Action] " .. tostring(msg)) end end

ISSalvageClothingAction = ISBaseTimedAction:derive("ISSalvageClothingAction")

function ISSalvageClothingAction:isValid()
    -- Re-checked at the start of each item in a queue: skips anything that
    -- got worn, filled or lost its tool in the meantime.
    local ok, why = false, "item has no container"
    if self.item:getContainer() ~= nil then ok, why = ClothingSalvage.canSalvage(self.character, self.item) end
    if not ok and not self.loggedInvalid then
        self.loggedInvalid = true
        dbg("cancelled " .. tostring(self.item:getFullType()) .. " before sending: " .. tostring(why))
    end
    return ok and true or false
end

function ISSalvageClothingAction:update()
    self.item:setJobDelta(self:getJobDelta())
    self.character:setMetabolicTarget(Metabolics.LightWork)
end

function ISSalvageClothingAction:start()
    self.item:setJobType(getText("ContextMenu_ClothingSalvage_Salvage"))
    self.item:setJobDelta(0.0)
    self.tool = ClothingSalvage.findTool(self.character:getInventory())
    self:setActionAnim("RipSheets")
    -- Clothing has no hand model, so passing self.item left the off hand
    -- empty. Vanilla's RipClothing timedAction props a burlap piece in the
    -- off hand (prop2 = Base.BurlapPiece); do the same, as a static model
    -- name like ISMultiStageBuild does.
    self:setOverrideHandModels(self.tool, getItemStaticModel("Base.BurlapPiece") or "BurlapPiece")
    self.sound = self.character:playSound("ClothesRipping")
end

function ISSalvageClothingAction:stop()
    if self.sound then self.character:stopOrTriggerSound(self.sound) end
    self.item:setJobDelta(0.0)
    ISBaseTimedAction.stop(self)
end

function ISSalvageClothingAction:perform()
    if self.sound then self.character:stopOrTriggerSound(self.sound) end
    self.item:setJobDelta(0.0)
    sendClientCommand(self.character, "ClothingSalvage", "salvage", { id = self.item:getID() })
    dbg("sent salvage request for " .. tostring(self.item:getFullType()) .. " id=" .. tostring(self.item:getID()))
    ISInventoryPage.dirtyUI()
    ISBaseTimedAction.perform(self)
end

function ISSalvageClothingAction:new(character, item)
    local o = ISBaseTimedAction.new(self, character)
    o.item = item
    local info = ClothingSalvage.salvageInfo(item)
    o.maxTime = (info and info.count >= 2) and ClothingSalvage.Time.large or ClothingSalvage.Time.small
    o.stopOnWalk = false
    o.stopOnRun = true
    return o
end
