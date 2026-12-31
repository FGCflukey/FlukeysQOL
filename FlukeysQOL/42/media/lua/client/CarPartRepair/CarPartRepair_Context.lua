-- media/lua/client/CarPartRepair/CarPartRepair_Context.lua

-- require "CarPartRepair.CarPartRepair_Util"
-- require "CarPartRepair.CarPartRepair_Action"

local Util = CarPartRepair_Util
local Action = CarPartRepair_Action

local DEBUG = false
local function dbg(msg) if DEBUG then print("[CarPartRepair:Context] " .. tostring(msg)) end end

local function OnFillInventoryObjectContextMenu(playerIndex, context, items)
    local player = getSpecificPlayer(playerIndex)
    if not player then return end

    dbg("context triggered itemsCount=" .. #items)

    -- Identify the item clicked
    local item = nil
    for _, v in ipairs(items) do
        if v.items then
            item = v.items[1]
        else
            item = v
        end
        if item then break end
    end

    if not item then return end

    -- Identify part type
    local partName, rule = CarPartRepair_Util.identifyPart(item)
    if not partName then return end

    dbg("found part=" .. partName)

    -- Check repair eligibility
    local ok, reason = CarPartRepair_Util.canRepairPart(player, item, rule)
    dbg("canRepairPart ok=" .. tostring(ok) .. " reason=" .. tostring(reason))
    if DEBUG then
        local inv = player:getInventory()
        for _, key in ipairs({ "tool", "material", "kit" }) do
            local ft = rule.required[key]
            local found = ft and inv:getFirstTypeRecurse(ft)
            if found then
                local c = found:getContainer()
                dbg(key .. " " .. ft .. " FOUND id=" .. tostring(found:getID())
                    .. " in " .. tostring(c and c:getType())
                    .. " uses=" .. tostring(found.getCurrentUses and found:getCurrentUses()))
            else
                dbg(key .. " " .. tostring(ft) .. " not found")
            end
        end
    end

    ---------------------------------------------------------
    -- OPTION A: Disabled repair option + tooltip
    ---------------------------------------------------------
    if not ok then
        -- Skill cap message
        if reason == "Part condition cannot be improved further" then
            player:Say("I can't repair this part any further.")
            return
        end

        -- Create disabled option
        local opt = context:addOption("Repair " .. (rule.label or partName) .. " (Unavailable)", nil, nil)
        opt.notAvailable = true

        -- Tooltip
        local tip = ISToolTip:new()
        tip:initialise()
        tip:setVisible(true)

        tip.description = "Requirements:\n"

        -- All four checks below are recursive (getFirstTypeRecurse) so the
        -- tooltip agrees with canRepairPart() above about what counts as
        -- "present" -- a worn backpack or dolly, not just main inventory.
        local inv = player:getInventory()

        -- Tool
        local haveTool, anyTool = CarPartRepair_Util.findTool(inv, rule)
        if not haveTool and anyTool then
            tip.description = tip.description .. " - " .. rule.required.tool .. " (Not enough fuel, needs "
                .. tostring(rule.toolUsesPerRepair or 1) .. " uses)\n"
        elseif not haveTool then
            tip.description = tip.description .. " - " .. rule.required.tool .. " (Missing)\n"
        else
            tip.description = tip.description .. " - " .. rule.required.tool .. "\n"
        end

        -- Second tool (e.g. TirePump) -- optional, only some rules use it
        if rule.required.tool2 then
            local haveTool2 = inv:getFirstTypeRecurse(rule.required.tool2)
            if not haveTool2 then
                tip.description = tip.description .. " - " .. rule.required.tool2 .. " (Missing)\n"
            else
                tip.description = tip.description .. " - " .. rule.required.tool2 .. "\n"
            end
        end

        -- Welder's mask (torch repairs only; put on automatically)
        if CarPartRepair_Util.usesTorch(rule) then
            if not TorchMask.find(player) then
                tip.description = tip.description .. " - Welder's Mask (Missing)\n"
            else
                tip.description = tip.description .. " - Welder's Mask\n"
            end
        end

        -- Material
        local haveMaterial = inv:getFirstTypeRecurse(rule.required.material)
        if not haveMaterial then
            tip.description = tip.description .. " - " .. rule.required.material .. " (Missing)\n"
        else
            tip.description = tip.description .. " - " .. rule.required.material .. "\n"
        end

        -- Kit
        local haveKit = inv:getFirstTypeRecurse(rule.required.kit)
        if not haveKit then
            tip.description = tip.description .. " - " .. rule.required.kit .. " (Missing)\n"
        else
            tip.description = tip.description .. " - " .. rule.required.kit .. "\n"
        end

        opt.toolTip = tip
        return
    end

    ---------------------------------------------------------
    -- If everything is OK, add the real repair option
    ---------------------------------------------------------
    context:addOption("Repair " .. (rule.label or partName), player, CarPartRepair_Action.startRepair, item, rule, partName)
end

Events.OnFillInventoryObjectContextMenu.Add(OnFillInventoryObjectContextMenu)