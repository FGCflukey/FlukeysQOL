require "TimedActions/ISBaseTimedAction"

local DEBUG = false
local function dbg(msg) if DEBUG then print("[CarKeyCraft:Client] " .. tostring(msg)) end end

---------------------------------------------------------
-- Timed action. Two modes:
--   inside  -- driver's seat, engine off (the original way)
--   outside -- standing next to the vehicle (cars, trailers, campers)
---------------------------------------------------------
ISCarKeyCraftCutAction = ISBaseTimedAction:derive("ISCarKeyCraftCutAction")

function ISCarKeyCraftCutAction:isValid()
    if self.outside then
        return self.character:getVehicle() == nil and CarKeyCraft.isNear(self.character, self.vehicle)
    end
    return self.character:getVehicle() == self.vehicle
end

function ISCarKeyCraftCutAction:update()
    if self.outside then self.character:faceThisObject(self.vehicle) end
end

function ISCarKeyCraftCutAction:start()
    if self.outside then
        self.character:faceThisObject(self.vehicle)
        self:setActionAnim(CharacterActionAnims.Craft)
    end
end

function ISCarKeyCraftCutAction:stop()
    ISBaseTimedAction.stop(self)
end

function ISCarKeyCraftCutAction:perform()
    dbg("perform: outside=" .. tostring(self.outside) .. " vehicle=" .. tostring(self.vehicle:getId()))
    sendClientCommand(self.character, "CarKeyCraft", "cutKey", { vehicle = self.vehicle:getId() })
    ISBaseTimedAction.perform(self)
end

function ISCarKeyCraftCutAction:new(character, vehicle, outside)
    local o = ISBaseTimedAction.new(self, character)
    o.vehicle = vehicle
    o.outside = outside == true
    o.maxTime = 300
    o.stopOnWalk = true
    o.stopOnRun = true
    return o
end

local function canCut(playerObj, vehicle)
    return CarKeyCraft.getKeyBlank(playerObj) and CarKeyCraft.getCutTool(playerObj)
       and CarKeyCraft.meetsCutSkill(playerObj) and CarKeyCraft.claimAllows(playerObj, vehicle)
end

---------------------------------------------------------
-- Inside: driver's seat radial
---------------------------------------------------------
local original_showRadialMenu = ISVehicleMenu.showRadialMenu

ISVehicleMenu.showRadialMenu = function(playerObj)
    original_showRadialMenu(playerObj)

    local vehicle = playerObj:getVehicle()
    if not vehicle then return end -- outside: handled by the hook below
    if not vehicle:isDriver(playerObj) then return end
    if vehicle:isEngineStarted() or vehicle:isEngineRunning() then return end

    if canCut(playerObj, vehicle) then
        local menu = getPlayerRadialMenu(playerObj:getPlayerNum())
        menu:addSlice("Cut Key Blank", getTexture("media/ui/vehicles/vehicle_ignitionON.png"),
            function() ISTimedActionQueue.add(ISCarKeyCraftCutAction:new(playerObj, vehicle, false)) end, nil)
    end
end

---------------------------------------------------------
-- Outside: the V radial while standing next to a car / trailer / camper.
-- Vanilla toggles this menu, so check visibility BEFORE calling it: if it
-- was open, this keypress is closing it and we must not add anything.
---------------------------------------------------------
local original_showRadialMenuOutside = ISVehicleMenu.showRadialMenuOutside

ISVehicleMenu.showRadialMenuOutside = function(playerObj, ...)
    local menu = getPlayerRadialMenu(playerObj:getPlayerNum())
    local wasVisible = menu:isReallyVisible()
    original_showRadialMenuOutside(playerObj, ...)
    if wasVisible or playerObj:getVehicle() then return end

    local vehicle = ISVehicleMenu.getVehicleToInteractWith(playerObj)
    if not vehicle or not CarKeyCraft.isNear(playerObj, vehicle) then return end
    if not canCut(playerObj, vehicle) then
        dbg("outside: no slice for vehicle " .. tostring(vehicle:getId()) .. " (requirements or claim)")
        return
    end

    menu:addSlice("Cut Key Blank", getTexture("media/ui/vehicles/vehicle_ignitionON.png"),
        function() ISTimedActionQueue.add(ISCarKeyCraftCutAction:new(playerObj, vehicle, true)) end, nil)
end
