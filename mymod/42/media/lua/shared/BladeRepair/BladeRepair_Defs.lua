-- media/lua/shared/BladeRepair/BladeRepair_Defs.lua
--
-- Full restore for bladed weapons: weld + regrind with a whetstone.
-- Takes condition and sharpness to max and wipes the "times repaired"
-- count back to a brand-new item's value.
--
-- Shared so the client menu and the server handler run the exact same
-- checks. The server always re-runs them itself; the client's answer is
-- only used to decide what the menu shows.
--
-- ADDING MORE WEAPONS: add the fullType to BladeRepair.Weapons below, or
-- from any other file call BladeRepair.addWeapon("Module.ItemType").
-- Types that aren't loaded (mod removed) are simply never matched.

BladeRepair = BladeRepair or {}

local DEBUG = false
local function dbg(msg) if DEBUG then print("[BladeRepair:Defs] " .. tostring(msg)) end end

BladeRepair.Weapons = {
    -- Ours. These no longer have an OnBreak handler, so they stay as a
    -- broken (0%) item and can be restored from broken.
    ["Base.BastardSword"]   = true,
    ["Base.cfcombataxe"]    = true,
    ["Base.cflongreachaxe"] = true,
    -- Short Blade weapon with sharpness and no OnBreak, so it can also be
    -- restored from broken.
    ["Base.SurvivorMultitool"] = true,

    -- Vanilla Long Blades. Their vanilla break-down chain is left alone
    -- (e.g. Katana -> Katana_Broken + shard -> blade/handle), so these are
    -- restorable while intact, never from broken. The _Broken variants are
    -- weapons in their own right and restore to their own (lower) max.
    ["Base.Katana"]             = true,
    ["Base.Katana_Broken"]      = true,
    ["Base.Sword"]              = true,
    ["Base.Sword_Broken"]       = true,
    ["Base.ShortSword"]         = true,
    ["Base.Machete"]            = true,
    ["Base.MacheteForged"]      = true,
    ["Base.Machete_Crude"]      = true,
    ["Base.CrudeSword"]         = true,
    ["Base.CrudeSword_Broken"]  = true,
    ["Base.CrudeShortSword"]    = true,
    ["Base.Sword_Scrap"]        = true,
    ["Base.Sword_Scrap_Broken"] = true,
    ["Base.ShortSword_Scrap"]   = true,
}

function BladeRepair.addWeapon(fullType)
    if type(fullType) == "string" and fullType ~= "" then
        BladeRepair.Weapons[fullType] = true
    end
end

BladeRepair.Req = {
    scrapType    = "Base.ScrapMetal",
    scrapCount   = 3,
    torchType    = "Base.BlowTorch",
    torchUses    = 2,
    -- Skill gates. The weapon's own skill comes from item:getPerk()
    -- (Long Blade for the sword, Axe for the CF axes), so any weapon
    -- added later is gated by its correct skill automatically.
    weaponSkillLevel = 8,
    skills = {
        { perk = "Maintenance", level = 8 },
        { perk = "MetalWelding", level = 8 }, -- shown in-game as "Welding"
    },
    xpPerk  = "Maintenance",
    xpAward = 15,
}

function BladeRepair.isRepairable(item)
    return item ~= nil and instanceof(item, "HandWeapon")
        and BladeRepair.Weapons[item:getFullType()] == true
end

---------------------------------------------------------
-- "Times repaired" a never-repaired copy of this weapon reports.
-- Read from a freshly spawned item instead of assuming 0 so the reset
-- always lands on whatever the engine considers "new". Cached per type.
---------------------------------------------------------
local freshRepairCount = {}
function BladeRepair.getFreshRepairCount(fullType)
    if freshRepairCount[fullType] == nil then
        local fresh = instanceItem(fullType)
        freshRepairCount[fullType] = (fresh and fresh:getHaveBeenRepaired()) or 0
        dbg("fresh haveBeenRepaired for " .. fullType .. " = " .. tostring(freshRepairCount[fullType]))
    end
    return freshRepairCount[fullType]
end

-- True if anything is below a new item: condition, sharpness, head
-- condition (B42 split-head weapons) or the repair count.
function BladeRepair.needsRepair(item)
    if item:getCondition() < item:getConditionMax() then return true end
    if item:hasSharpness() and item:getSharpness() < item:getMaxSharpness() then return true end
    if item:hasHeadCondition() and item:getHeadCondition() < item:getHeadConditionMax() then return true end
    if item:getHaveBeenRepaired() > BladeRepair.getFreshRepairCount(item:getFullType()) then return true end
    return false
end

---------------------------------------------------------
-- Tool lookups. All recursive, so a worn backpack / dolly counts.
---------------------------------------------------------
local function notBroken(it) return not it:isBroken() end

function BladeRepair.findWhetstone(inv)
    return inv:getFirstTagEvalRecurse(ItemTag.WHETSTONE, notBroken)
end

function BladeRepair.findMask(inv)
    return inv:getFirstTagEvalRecurse(ItemTag.WELDING_MASK, notBroken)
end

-- Emptiest torch that still has enough fuel, so fuller ones are saved.
-- Second return: true if a torch exists but none has enough fuel.
function BladeRepair.findTorch(inv)
    local need = BladeRepair.Req.torchUses
    local all = inv:getAllTypeRecurse(BladeRepair.Req.torchType)
    local best = nil
    for i = 0, all:size() - 1 do
        local t = all:get(i)
        local uses = t:getCurrentUses()
        if uses >= need and (not best or uses < best:getCurrentUses()) then
            best = t
        end
    end
    return best, all:size() > 0
end

function BladeRepair.countScrap(inv)
    return inv:getAllTypeRecurse(BladeRepair.Req.scrapType):size()
end

---------------------------------------------------------
-- Full requirement check. Returns ok, plus a per-line status table the
-- client turns into the tooltip: { {label=..., ok=bool}, ... }
---------------------------------------------------------
function BladeRepair.check(player, item)
    local inv = player:getInventory()
    local R = BladeRepair.Req
    local lines = {}
    local allOk = true
    local function add(label, ok)
        lines[#lines + 1] = { label = label, ok = ok }
        if not ok then allOk = false end
    end
    local function addSkill(perk, need)
        local lvl = player:getPerkLevel(perk)
        add(tostring(perk:getName()) .. " " .. need .. " (have " .. lvl .. ")", lvl >= need)
    end

    local weaponPerk = item:getPerk()
    if weaponPerk then addSkill(weaponPerk, R.weaponSkillLevel) end
    for _, s in ipairs(R.skills) do
        if Perks[s.perk] then addSkill(Perks[s.perk], s.level) end
    end

    add("Whetstone", BladeRepair.findWhetstone(inv) ~= nil)

    local scrap = BladeRepair.countScrap(inv)
    add("Scrap Metal x" .. R.scrapCount .. " (have " .. scrap .. ")", scrap >= R.scrapCount)

    local torch, anyTorch = BladeRepair.findTorch(inv)
    local torchLabel = "Welding Torch (" .. R.torchUses .. " uses)"
    if not torch and anyTorch then torchLabel = torchLabel .. " - not enough fuel" end
    add(torchLabel, torch ~= nil)

    add("Welder's Mask", BladeRepair.findMask(inv) ~= nil)

    return allOk, lines
end

---------------------------------------------------------
-- Find an item by ID in a container tree (recursive into bags).
---------------------------------------------------------
function BladeRepair.findItemByID(container, id)
    if not container or not id then return nil end
    local items = container:getItems()
    for i = 0, items:size() - 1 do
        local it = items:get(i)
        if it:getID() == id then return it end
        if instanceof(it, "InventoryContainer") then
            local nested = BladeRepair.findItemByID(it:getInventory(), id)
            if nested then return nested end
        end
    end
    return nil
end
