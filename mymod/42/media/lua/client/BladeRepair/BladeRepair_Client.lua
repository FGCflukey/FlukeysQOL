-- media/lua/client/BladeRepair/BladeRepair_Client.lua
--
-- Right-click a listed bladed weapon -> "Fully Restore". Client only runs
-- the timed action and asks the server; BladeRepair_Server.lua re-checks
-- everything and does all the real changes.

require "TimedActions/ISBaseTimedAction"

local DEBUG = false
local function dbg(msg) if DEBUG then print("[BladeRepair:Client] " .. tostring(msg)) end end

---------------------------------------------------------
-- Timed action
---------------------------------------------------------
ISBladeRepairAction = ISBaseTimedAction:derive("ISBladeRepairAction")

function ISBladeRepairAction:isValid()
    return self.item ~= nil and self.item:getContainer() ~= nil
end

function ISBladeRepairAction:update()
    local emitter = self.character:getEmitter()
    if emitter and self.sound and not emitter:isPlaying(self.sound) then
        self.sound = emitter:playSound("BlowTorch")
    end
end

function ISBladeRepairAction:start()
    -- Same crouched welding pose + visual-only hand models as CarPartRepair.
    self:setActionAnim("BlowTorchFloor")
    self:setOverrideHandModels(self.torch, self.item)
    self.character:reportEvent("EventBlowTorch")
    local emitter = self.character:getEmitter()
    if emitter then self.sound = emitter:playSound("BlowTorch") end
end

local function stopSound(self)
    local emitter = self.character:getEmitter()
    if emitter and self.sound then emitter:stopSound(self.sound) end
end

function ISBladeRepairAction:stop()
    stopSound(self)
    ISBaseTimedAction.stop(self)
end

function ISBladeRepairAction:perform()
    stopSound(self)
    dbg("perform: requesting repair of " .. self.item:getFullType() .. " id=" .. tostring(self.item:getID()))
    sendClientCommand(self.character, "BladeRepair", "repair", { itemID = self.item:getID() })
    ISBaseTimedAction.perform(self)
end

function ISBladeRepairAction:new(character, item, torch)
    local o = ISBaseTimedAction.new(self, character)
    o.item  = item
    o.torch = torch
    local lvl = character:getPerkLevel(Perks.Maintenance)
    o.maxTime = math.max(400, 900 - lvl * 50)
    o.stopOnWalk = true
    o.stopOnRun  = true
    o.stopOnAim  = true
    o.forceProgressBar = true
    if character:isTimedActionInstant() then o.maxTime = 1 end
    return o
end

local function startRepair(player, item)
    -- Weapon in a bag / crate / on the floor: vanilla moves it into main
    -- inventory first (walking to it if needed), so the server only ever
    -- has to look in the player's own inventory. Tools can stay in bags.
    ISInventoryPaneContextMenu.transferIfNeeded(player, item)
    local torch = BladeRepair.findTorch(player:getInventory())
    -- Welder's mask goes on before welding and comes off after.
    TorchMask.queueWithMask(player, ISBladeRepairAction:new(player, item, torch))
end

---------------------------------------------------------
-- Context menu
---------------------------------------------------------
local function OnFillInventoryObjectContextMenu(playerIndex, context, items)
    local player = getSpecificPlayer(playerIndex)
    if not player then return end

    local item
    for _, v in ipairs(items) do
        item = v.items and v.items[1] or v
        if item then break end
    end
    if not BladeRepair.isRepairable(item) then return end
    if not BladeRepair.needsRepair(item) then return end

    local ok, lines = BladeRepair.check(player, item)
    local label = "Fully Restore " .. item:getDisplayName()

    local opt
    if ok then
        opt = context:addOption(label, player, startRepair, item)
    else
        opt = context:addOption(label, nil, nil)
        opt.notAvailable = true
    end

    local tip = ISToolTip:new()
    tip:initialise()
    tip:setVisible(false)
    local desc = "Restores condition and sharpness to 100% <LINE> and resets times repaired. <LINE> "
    for _, l in ipairs(lines) do
        desc = desc .. " <LINE> " .. (l.ok and "<RGB:0,1,0> " or "<RGB:1,0,0> ") .. l.label
    end
    tip.description = desc
    opt.toolTip = tip
end
Events.OnFillInventoryObjectContextMenu.Add(OnFillInventoryObjectContextMenu)

---------------------------------------------------------
-- Server result
---------------------------------------------------------
local function OnServerCommand(module, command, args)
    if module ~= "BladeRepair" or command ~= "result" then return end
    local player = getSpecificPlayer(0)
    if not player then return end
    if args.success then
        player:Say("Good as new.")
    else
        player:Say("Couldn't finish the repair: " .. tostring(args.reason))
        dbg("server rejected: " .. tostring(args.reason))
    end
end
Events.OnServerCommand.Add(OnServerCommand)
