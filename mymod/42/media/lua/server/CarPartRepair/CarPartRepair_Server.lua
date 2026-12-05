-- media/lua/server/CarPartRepair/CarPartRepair_Server.lua
--
-- This file did not exist before. It's what closes the desync gap:
-- previously ISRepairCarPartAction:perform() called item:setCondition()
-- and consumed the kit/material directly on the client. In dedicated
-- MP that's a client telling itself the state changed — the server
-- (which is authoritative for all persistent item/vehicle state) was
-- never informed, and never asked to agree.
--
-- Now the client only *requests* a repair; this file is what actually
-- performs it, after checking everything again itself.

local DEBUG = false
local function dbg(msg) if DEBUG then print("[CarPartRepair:Server] " .. tostring(msg)) end end

local function OnClientCommand(module, command, player, args)
    if module ~= "CarPartRepair" then return end
    if command ~= "repairPart" then return end

    if not player or not args or not args.itemID or not args.partName then
        dbg("Malformed repairPart request, ignoring")
        return
    end

    local rule = CarPartRepair_Util.Rules[args.partName]
    if not rule then
        dbg("Unknown partName: " .. tostring(args.partName))
        sendServerCommand(player, "CarPartRepair", "repairResult", { success = false, reason = "Unknown part" })
        return
    end

    -- Re-derive the item from the player's OWN server-side inventory by ID,
    -- or from a nearby world container (e.g. a crate) if the client's
    -- containerX/Y/Z hint points at one -- re-validated for distance
    -- inside findItemNearby, never trusted blindly. Tool/material/kit
    -- below are deliberately still looked up from `inv` only -- those
    -- are required to be actually carried, not sitting in a crate too.
    local inv = player:getInventory()
    local item = CarPartRepair_Util.findItemNearby(player, args.itemID, args.containerX, args.containerY, args.containerZ)

    if not item then
        dbg("Item not found on server for id " .. tostring(args.itemID))
        sendServerCommand(player, "CarPartRepair", "repairResult", { success = false, reason = "Item not found" })
        return
    end

    -- Confirm the item actually still matches this rule (defends against a
    -- stale/forged partName being sent for a different item).
    local actualPartName = CarPartRepair_Util.identifyPart(item)
    if actualPartName ~= args.partName then
        dbg("partName mismatch: expected " .. tostring(args.partName) .. " got " .. tostring(actualPartName))
        sendServerCommand(player, "CarPartRepair", "repairResult", { success = false, reason = "Part mismatch" })
        return
    end

    -- Full re-validation server-side. This is the same check the client
    -- ran to decide whether to show the menu option, run again here because
    -- the client's answer can't be trusted (mods, edited clients, or just
    -- a stale state between the menu opening and the action completing).
    local ok, reason = CarPartRepair_Util.canRepairPart(player, item, rule, true)
    if not ok then
        dbg("Server rejected repair: " .. tostring(reason))
        sendServerCommand(player, "CarPartRepair", "repairResult", { success = false, reason = reason })
        return
    end

    -- If the part isn't already in the player's own inventory (e.g. it
    -- came from a nearby crate via findItemNearby's square fallback),
    -- move it there BEFORE mutating anything. A world container's
    -- already-open loot panel was never reliably told to redraw after a
    -- server-side change -- container:setDrawDirty(true) (vanilla's own
    -- idiom for THIS, e.g. ISReadABook.lua) turned out to only cover a
    -- held item's own inventory, not a remote container's panel; it was
    -- tried and confirmed NOT to fix this. Moving the item into `inv`
    -- sidesteps the problem entirely -- the player's own inventory sync
    -- is the one path already proven to update live and survive
    -- reconnect, so every repair now goes through it uniformly.
    if not item:getContainer():isInCharacterInventory(player) then
        local sourceContainer = item:getContainer()
        sourceContainer:Remove(item)
        inv:AddItem(item)
        if sendRemoveItemFromContainer then sendRemoveItemFromContainer(sourceContainer, item) end
        if sendAddItemToContainer then sendAddItemToContainer(inv, item) end
        dbg("Moved part into player's own inventory before repairing")
    end

    -- Apply the mutation. This is the ONLY place condition should change now.
    local maxRepair = CarPartRepair_Util.getMaxRepair(player, item, rule)

    local oldCond = item:getCondition()
    -- One repair application takes the part straight to your skill-level
    -- cap, regardless of starting condition -- same single kit-use either
    -- way. (repairAmount in the rule table is no longer used for this
    -- calculation; kept in Util.lua for now in case you want it back for
    -- some other part group later.)
    local targetCond = maxRepair
    if targetCond < oldCond then targetCond = oldCond end -- never let a repair attempt lower condition
    item:setCondition(targetCond)

    -- Read it straight back from the same object we just set it on.
    -- If this doesn't match targetCond, setCondition isn't sticking at
    -- all (clamped, ignored, or this item type handles condition
    -- differently than a plain InventoryItem) -- a mutation problem,
    -- not a client-sync problem. If it DOES match here but the player
    -- still sees the old value on screen, that isolates it as purely
    -- a client display/sync issue instead.
    local verifyCond = item:getCondition()
    dbg("Repair mutation: old=" .. oldCond .. " target=" .. targetCond .. " verify=" .. verifyCond)
    if verifyCond ~= targetCond then
        dbg("!!! setCondition did not stick on the server object itself !!!")
    end

    -- Push the field change down to the owning client. This is the same
    -- syncItemFields() pattern your other server-authoritative mods already
    -- use successfully -- not a new guess, reusing what's proven to work.
    if item.syncItemFields then
        item:syncItemFields()
        dbg("syncItemFields() called")
    else
        dbg("!!! item:syncItemFields does not exist on this item type !!!")
    end

    -- Tire-specific: also restore air pressure, not just condition.
    if rule.alsoInflatesTire then
        if item.getAirPressureMax and item.setAirPressure then
            local maxAir = item:getAirPressureMax()
            item:setAirPressure(maxAir)
            dbg("Inflated tire to " .. tostring(maxAir))
            if item.syncItemFields then
                item:syncItemFields()
            end
        else
            dbg("!!! rule.alsoInflatesTire is true but item has no getAirPressureMax/setAirPressure !!!")
        end
    end

    -- Consume kit (re-fetched server-side, not the client's reference).
    -- Use() (not a raw setCurrentUses() decrement) is what actually
    -- handles "hit zero -> remove/replace per ReplaceOnDeplete" -- these
    -- kits have ReplaceOnDeplete = None and no KeepOnDeplete, so they're
    -- meant to vanish once used up. A manual field poke skipped that,
    -- which is why an emptied kit used to sit in inventory forever.
    -- sendItemStats() is the same pairing vanilla uses after Use()
    -- (see ISApplyMakeUp.lua) -- it covers both the "still has uses
    -- left" and "just got removed" cases.
    --
    -- If this Use() emptied the kit, the server removes it -- but
    -- sendItemStats() alone never told the CLIENT it was gone, leaving a
    -- "ghost" kit in the player's inventory that passed the client-side
    -- menu check while the server (correctly) said "Missing repair kit".
    -- So capture the container first and send an explicit removal.
    local kit = inv:getFirstTypeRecurse(rule.required.kit)
    if kit then
        local kitContainer = kit:getContainer()
        kit:Use()
        if kit:getContainer() == nil and kitContainer then
            sendRemoveItemFromContainer(kitContainer, kit)
            dbg("Kit used up, removal sent to client")
        else
            sendItemStats(kit)
        end
    end

    -- Drain the tool's uses if this rule opts into it (BlowTorch fuel,
    -- unlike the reusable Wrench which is never consumed). Same Use()
    -- reasoning as the kit above -- called once per use so a tool that
    -- lacks KeepOnDeplete still gets removed/replaced correctly instead
    -- of jumping straight past zero.
    if rule.toolConsumesUses then
        -- Same fuel-aware pick as canRepairPart (a torch with enough uses),
        -- and never drain below zero: KeepOnDeplete torches stay in the
        -- container at 0, so the getContainer() check alone never stopped
        -- the loop and Use() pushed them negative (-0.02 seen in-game).
        local tool = CarPartRepair_Util.findTool(inv, rule)
        if tool then
            -- Checking tool:getContainer() instead of inv:contains(tool) --
            -- the tool can now be recursively found inside a worn backpack
            -- or dolly, and inv:contains() only ever checked the top-level
            -- main inventory. getContainer() asks the item itself where it
            -- currently lives (nil once Use() has fully depleted/removed
            -- it), which is correct regardless of which container it
            -- started in.
            local drainAmount = rule.toolUsesPerRepair or 1
            local toolContainer = tool:getContainer()
            for i = 1, drainAmount do
                if not tool:getContainer() then break end
                if tool.getCurrentUses and tool:getCurrentUses() <= 0 then break end
                tool:Use()
            end
            if tool:getContainer() then
                sendItemStats(tool)
            elseif toolContainer then
                -- Same ghost-item fix as the kit above.
                sendRemoveItemFromContainer(toolContainer, tool)
            end
            dbg("Tool drained: " .. rule.required.tool)
        else
            dbg("!!! rule.toolConsumesUses is true but " .. tostring(rule.required.tool) .. " not found !!!")
        end
    end

    -- Consume material (re-fetched server-side). This item is being
    -- REMOVED from the container entirely, not field-changed, so
    -- syncItemFields() doesn't apply here -- using your established
    -- sendRemoveItemFromContainer pattern instead, same as your other
    -- server-authoritative mods use for this exact situation.
    --
    -- IMPORTANT: capture the material's actual container BEFORE removing
    -- it, and use that captured reference for both the Remove() call and
    -- the sync call. Now that materials can be recursively found inside a
    -- worn backpack or dolly (not just top-level inv), removing via the
    -- top-level `inv` would be the wrong container entirely -- and even
    -- for a top-level item, re-deriving item:getContainer() a second time
    -- AFTER removal reliably comes back nil (it's cleared the instant
    -- Remove() severs the link), which is exactly the bug that crashed
    -- the server outright in Automaker's build-material consumption and
    -- silently desynced it when tried client-side instead. Capturing the
    -- reference first avoids both failure modes.
    local material = inv:getFirstTypeRecurse(rule.required.material)
    if material then
        local materialContainer = material:getContainer() or inv
        materialContainer:Remove(material)
        if sendRemoveItemFromContainer then
            sendRemoveItemFromContainer(materialContainer, material)
        else
            dbg("!!! sendRemoveItemFromContainer not available, material removal may lag until resync !!!")
        end
    end

    -- The part is guaranteed to be in the player's own inventory by this
    -- point (moved there above if it wasn't already), so the engine's
    -- normal periodic sync of a player's own inventory -- already proven
    -- to update live and survive reconnect for the backpack/dolly case --
    -- should cover this too now. Not yet retested against a live crate
    -- repair with this specific change; if the % still doesn't update
    -- immediately, that means even a same-tick AddItem into the player's
    -- own inventory isn't enough and something else is going on.
    sendServerCommand(player, "CarPartRepair", "repairResult", {
        success = true,
        itemID = args.itemID,
        newCondition = targetCond,
    })
end

Events.OnClientCommand.Add(OnClientCommand)