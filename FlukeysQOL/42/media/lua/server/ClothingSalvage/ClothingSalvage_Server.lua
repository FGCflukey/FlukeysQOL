-- server/ClothingSalvage/ClothingSalvage_Server.lua
--
-- Salvage for clothing the game won't rip. The client only plays the
-- animation and asks; the server re-checks everything, then makes every
-- change itself and syncs it to the client:
--   * the item is removed (sendRemoveItemFromContainer)
--   * the strips / ripped sheets are added (sendAddItemToContainer)
--   * Tailoring XP (addXp)
-- Nothing here trusts the client beyond the item's ID.

require "ClothingSalvage/ClothingSalvage_Defs"

local DEBUG = false
local function dbg(msg) if DEBUG then print("[ClothingSalvage:Server] " .. tostring(msg)) end end

local function salvage(player, args)
    local who = tostring(player:getUsername())
    local id = args and tonumber(args.id)
    if not id then dbg("Rejected: no item id from " .. who); return end

    local inv = player:getInventory()
    local item = inv:getItemWithIDRecursiv(id)
    if not item then dbg("Rejected: item " .. id .. " not in " .. who .. "'s inventory"); return end

    local ok, reason = ClothingSalvage.canSalvage(player, item)
    if not ok then dbg("Rejected " .. item:getFullType() .. " for " .. who .. ": " .. reason); return end

    local info = ClothingSalvage.salvageInfo(item)
    local outType = ClothingSalvage.Output[info.material]

    -- Remove the clothing (container captured before Remove clears it)
    local container = item:getContainer() or inv
    container:Remove(item)
    sendRemoveItemFromContainer(container, item)

    -- Give the material
    for _ = 1, info.count do
        local out = instanceItem(outType)
        if out then
            inv:AddItem(out)
            sendAddItemToContainer(inv, out)
        end
    end

    local xp = ClothingSalvage.XP[info.material] or 0
    if xp > 0 then addXp(player, Perks.Tailoring, xp) end

    dbg(who .. " salvaged " .. item:getFullType() .. " -> " .. info.count .. "x " .. outType .. ", +" .. xp .. " Tailoring XP")
end

local function OnClientCommand(module, command, player, args)
    if module ~= "ClothingSalvage" or command ~= "salvage" or not player then return end
    salvage(player, args)
end

Events.OnClientCommand.Add(OnClientCommand)
dbg("loaded, listening for salvage requests")
