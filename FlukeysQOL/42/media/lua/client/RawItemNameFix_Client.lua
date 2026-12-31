-- RawItemNameFix_Client.lua
-- Mod compatibility fix (display only, client-side).
--
-- Problem: on a dedicated server, the server doesn't have some mods' item-name translations
-- loaded. When the server changes a food item while it cooks (oven, stove, etc.), the item's
-- name gets set to its raw ID, e.g. "VFX.PattyLamb" instead of "Lamb Patty", and that name is
-- synced to every player and stays on the item after cooking. Seen with Vanilla Foods Expanded
-- (Workshop 3577903007); vanilla items aren't affected because the server has vanilla's names.
--
-- Fix: just before an inventory or loot panel builds its list, any item whose name is exactly
-- its own full type gets its translated name back. Vanilla's own ISInventoryPane:refreshContainer
-- renames items the same way for display (unknown berries/mushrooms). Nothing is sent to the
-- server; if the server writes the raw ID again, the next refresh puts the proper name back.
-- Works for any mod with the same problem, not just VFX.
--
-- Remove this file if VFX (or the game) fixes it.

require "ISUI/ISInventoryPane"

local DEBUG = false
local function dbg(msg) if DEBUG then print("[RawItemNameFix] " .. tostring(msg)) end end

-- Full types already logged, so debug output shows each broken item type once.
local logged = {}

local function repairItem(item)
    local fullType = item:getFullType()
    -- getDisplayName() is the plain stored name (vanilla's refreshContainer compares against it
    -- before its own setName); getName() as a fallback in case one of them adds extra text.
    if item:getDisplayName() ~= fullType and item:getName() ~= fullType then return end
    local script = item:getScriptItem()
    local properName = script and script:getDisplayName()
    if not properName or properName == "" or properName == fullType then return end
    item:setName(properName)
    if DEBUG and not logged[fullType] then
        logged[fullType] = true
        dbg("restored name of " .. fullType .. " -> " .. properName)
    end
end

local function repairContainer(container)
    local items = container and container:getItems()
    if not items then return end
    for i = 0, items:size() - 1 do
        repairItem(items:get(i))
    end
end

local originalRefreshContainer = ISInventoryPane.refreshContainer
function ISInventoryPane:refreshContainer()
    repairContainer(self.inventory)
    return originalRefreshContainer(self)
end

dbg("loaded")
