-- shared/ClothingSalvage/ClothingSalvage_RipXP.lua
--
-- The game's own clothing rip (RipClothing / RipDenimClothing) gives no
-- Tailoring XP. This adds it, by material, on the SERVER only.
--
-- How: the game's craft action finishes the recipe in performRecipe(),
-- which only ever runs where the item changes are authoritative (the
-- server in MP, the game itself in single player; never an MP client).
-- We wrap it, let the game rip as normal, then look at what was
-- consumed. The rip recipe itself is not touched, so the game's own yield
-- rules (bigger clothing = more rags, holes = fewer) stay exactly as they
-- are.

require "ClothingSalvage/ClothingSalvage_Defs"
require "Entity/TimedActions/ISHandcraftAction"

local DEBUG = false
local function dbg(msg) if DEBUG then print("[ClothingSalvage:RipXP] " .. tostring(msg)) end end

local RIP_RECIPES = { RipClothing = true, RipDenimClothing = true }

if ISHandcraftAction and not ISHandcraftAction.__clothingSalvageWrapped then
    ISHandcraftAction.__clothingSalvageWrapped = true
    local original = ISHandcraftAction.performRecipe

    function ISHandcraftAction:performRecipe()
        local recipeName = self.craftRecipe and tostring(self.craftRecipe:getName()) or ""
        recipeName = recipeName:gsub("^.*%.", "") -- "Base.RipClothing" -> "RipClothing"
        original(self)
        if isClient() or not RIP_RECIPES[recipeName] then return end

        local ok, err = pcall(function()
            local data = self.logic and self.logic:getRecipeData()
            local used = data and data:getAllConsumedItems()
            if not used then return end
            local best = 0
            for i = 0, used:size() - 1 do
                local mat = ClothingSalvage.gameRipMaterial(used:get(i))
                local xp = mat and ClothingSalvage.XP[mat] or 0
                if xp > best then best = xp end
            end
            if best > 0 then
                addXp(self.character, Perks.Tailoring, best)
                dbg(recipeName .. ": +" .. best .. " Tailoring XP for " .. tostring(self.character:getUsername()))
            end
        end)
        if not ok then dbg("XP error: " .. tostring(err)) end
    end
    dbg("loaded, rip XP hook installed (" .. (isServer() and "server" or isClient() and "client" or "single player") .. ")")
else
    dbg("NOT installed: ISHandcraftAction " .. (ISHandcraftAction and "already wrapped" or "missing"))
end
