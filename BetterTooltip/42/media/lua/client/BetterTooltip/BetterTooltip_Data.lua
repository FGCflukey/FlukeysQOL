-- Better Tooltip: turns an item into a plain "card model" the renderer draws.
--
-- A model is:
--   { title, icon, chips = {str...}, weight = str,
--     bar = { label, text, frac, color, textColor },
--     sections = { { title, rows = {row...} | tiles = {tile...} | list = {entry...} } },
--     more = {row...}   -- shown only while Shift is held
--     desc = str,
--     mod = str }       -- source mod name, modded items only
--   row   = { label, value, color?, delta?, deltaColor? }
--   tile  = { value, label }
--   entry = { name, count }
--
-- build() returns nil for item types we don't handle yet, and the caller
-- then draws the vanilla tooltip instead -- never a blank or broken card.

require "BetterTooltip/BetterTooltip_Core"

local BT = BetterTooltip
local call, num, T, fmt, signed, pct = BT.call, BT.num, BT.T, BT.fmt, BT.signed, BT.pct
local C = BT.C

BT.Data = {}

---------------------------------------------------------
-- Small builders
---------------------------------------------------------
local function row(label, value, color)
    return { label = label, value = value, color = color }
end

local function addRow(rows, label, value, color)
    if value ~= nil and value ~= "" then table.insert(rows, row(label, value, color)) end
end

-- Numeric row that is skipped when zero/missing.
local function addNonZero(rows, label, v, text, color)
    v = num(v)
    if v and math.abs(v) > 0.0001 then table.insert(rows, row(label, text or fmt(v, 1), color)) end
end

-- Effect where a positive change is bad (hunger, unhappiness...): green if negative.
local function effectColor(v, positiveIsGood)
    if not v or v == 0 then return nil end
    if (v > 0) == (positiveIsGood == true) then return C.good end
    return C.bad
end

local function section(title, rows)
    if rows and #rows > 0 then return { title = title, rows = rows } end
    return nil
end

local function addSection(model, s)
    if s then table.insert(model.sections, s) end
end

local function conditionBar(item)
    local cond, condMax = num(call(item, "getCondition")), num(call(item, "getConditionMax"))
    if not cond or not condMax or condMax <= 0 then return nil end
    local frac = math.max(0, math.min(1, cond / condMax))
    return { label = T("UI_BTT_Condition", "Condition"), text = fmt(cond, 0) .. " / " .. fmt(condMax, 0),
             frac = frac, color = BT.barColor(frac) }
end

-- Display name for an item type. Accepts a fullType ("Base.9mmClip"), a B42
-- registry key ("base:bullets9mm"), or an object with getItemKey() (what
-- HandWeapon:getAmmoType() returns). Uses ScriptManager:FindItem like
-- vanilla's reload menu does (ISInventoryPaneContextMenu.doBulletMenu) --
-- never getItemNameFromFullType, which THROWS on registry keys; even inside
-- pcall PZ logs a full stack trace for that every frame the tooltip draws.
local function itemName(key)
    if key ~= nil and type(key) ~= "string" then
        key = call(key, "getItemKey")
    end
    if type(key) ~= "string" or key == "" then return nil end
    local script = BT.Data.findScript(key)
    local name = script and call(script, "getDisplayName")
    if type(name) == "string" and name ~= "" then return name end
    return BT.pretty((key:gsub("^.*[%.:]", "")))
end

-- Icon for an item type, from its script definition (no throwaway item is
-- spawned). Cached per type; `false` marks "no icon" so it isn't retried.
-- ScriptManager lookups are cached per key here rather than going through
-- BT.call: BT.call's "skip after a failure" memory is keyed by item type,
-- and the ScriptManager has none, so one bad key would block every lookup.
local scriptCache = {}
local function findScript(key)
    local cached = scriptCache[key]
    if cached ~= nil then return cached or nil end
    local ok, script = pcall(function() return getScriptManager():FindItem(key) end)
    scriptCache[key] = (ok and script) or false
    return ok and script or nil
end
BT.Data.findScript = findScript

local iconCache = {}
function BT.Data.iconFor(key)
    key = tostring(key)
    local cached = iconCache[key]
    if cached ~= nil then return cached or nil end
    local script = findScript(key)
    local tex = script and call(script, "getNormalTexture")
    iconCache[key] = tex or false
    return tex
end

local function description(item)
    local tip = call(item, "getTooltip")
    if type(tip) ~= "string" or tip == "" then return nil end
    local s = getText(tip)
    if s == nil or s == "" or s == tip and tip:find("^Tooltip_") then return nil end
    -- vanilla tooltips can carry rich-text tags; strip them for plain drawing
    s = s:gsub("<[^>]*>", " "):gsub("%s+", " ")
    return s
end

local function categoryChip(item)
    local cat = call(item, "getDisplayCategory")
    if type(cat) ~= "string" or cat == "" then return nil end
    local s = getText("IGUI_ItemCat_" .. cat)
    if s == nil or s == "IGUI_ItemCat_" .. cat then s = BT.pretty(cat) end
    return s
end

-- Same rule as vanilla's Java tooltip: modded items only, from
-- isVanilla() / getModName(). Unknown (method missing) -> no line.
local function modName(item)
    if call(item, "isVanilla") ~= false then return nil end
    local n = call(item, "getModName")
    if type(n) ~= "string" or n == "" then n = call(item, "getModID") end
    if type(n) ~= "string" or n == "" then return nil end
    return n
end

local function baseModel(item)
    -- getUnequippedWeight = getActualWeight (empty item) + getContentsWeight
    -- (fluid in a container, loaded ammo) -- the same number vanilla's
    -- inventory pane shows. getActualWeight alone reads a full gas can or
    -- water bottle as empty.
    local w = num(call(item, "getUnequippedWeight")) or num(call(item, "getActualWeight"))
              or num(call(item, "getWeight"))
    local wText = w and fmt(w, 2) or nil
    -- Equipped weight when it differs, like vanilla's "(0.03 equipped)" -- only
    -- for things you actually wear or wield (clothing incl. watches, bags,
    -- weapons). Other items (bottles, pills, glue) report a slightly different
    -- equipped weight too, but it means nothing for them.
    local wearable = instanceof(item, "Clothing") or instanceof(item, "InventoryContainer")
                  or instanceof(item, "HandWeapon")
    local ew = w and wearable and num(call(item, "getEquippedWeight"))
    if ew and math.abs(ew - w) >= 0.005 then
        wText = wText .. " (" .. T("UI_BTT_EquippedWeight", "%1 equipped", fmt(ew, 2)) .. ")"
    end
    return {
        title = call(item, "getDisplayName") or call(item, "getName") or "?",
        icon = call(item, "getTex") or call(item, "getTexture"),
        chips = {},
        weight = wText,
        weightOne = wText, -- weight gets the stack total added at draw time
        sections = {},
        more = {},
        desc = description(item),
        mod = modName(item),
    }
end

-- Blood + dirt, shown always so "Clean" is visible too. Both are 0..100:
-- vanilla's garment panel (ISGarmentUI) divides getBloodlevel() and
-- getDirtiness() by 100. Clothing has getBloodlevel (lowercase L, the
-- 0..100 total); bags only have getBloodLevel. Weapons keep their own
-- blood field (expected 0..1), so they pass bloodScale = 100. No dirt on
-- weapons: getDirtiness is missing there, so that row is just skipped.
-- Logs the raw blood/dirt values once per item type (to confirm the scale).
local DEBUG_SOIL = false
local loggedSoil = {}
local function addSoilRows(item, rows, bloodScale)
    local blood = num(call(item, "getBloodlevel")) or num(call(item, "getBloodLevel"))
    local dirt = num(call(item, "getDirtiness"))
    if DEBUG_SOIL then
        local ft = call(item, "getFullType") or "?"
        if not loggedSoil[ft] then
            loggedSoil[ft] = true
            print("[BetterTooltip] soil " .. tostring(ft) .. " rawBlood=" .. tostring(blood)
                .. " scale=" .. tostring(bloodScale or 1) .. " dirt=" .. tostring(dirt))
        end
    end
    if blood and bloodScale then blood = blood * bloodScale end
    local function soil(key, fb, v)
        if not v then return end
        v = math.max(0, math.min(100, v))
        if v < 0.5 then
            table.insert(rows, row(T(key, fb), T("UI_BTT_Clean", "Clean"), C.good))
        else
            table.insert(rows, row(T(key, fb), fmt(v, 0) .. "%", v >= 50 and C.bad or C.warn))
        end
    end
    soil("UI_BTT_Blood", "Bloodiness", blood)
    soil("UI_BTT_Dirt", "Dirtiness", dirt)
end

---------------------------------------------------------
-- Weapons
---------------------------------------------------------
local SKILLS = {
    { "AXE", "Axe" }, { "BLUNT", "Blunt" }, { "SPEAR", "Spear" },
    { "LONG_BLADE", "LongBlade" }, { "SMALL_BLADE", "SmallBlade" }, { "SMALL_BLUNT", "SmallBlunt" },
}

-- Same check vanilla's XP code uses (server/XpSystem/XpUpdate.lua).
local function weaponPerk(item)
    if call(item, "isRanged") then return Perks.Aiming end
    local script = call(item, "getScriptItem")
    if not script or not WeaponCategory then return nil end
    for _, s in ipairs(SKILLS) do
        local cat = WeaponCategory[s[1]]
        if cat and call(script, "containsWeaponCategory", cat) then return Perks[s[2]] end
    end
    return nil
end

local function perkName(perk)
    local ok, name = pcall(PerkFactory.getPerkName, perk)
    if ok and name then return name end
    return tostring(perk)
end

-- Delta vs. the equipped weapon (same kind: melee vs melee, gun vs gun).
local function compareWith(item, player)
    if not BT.compareOn() or not player then return nil end
    local eq = call(player, "getPrimaryHandItem")
    if not eq or eq == item or not instanceof(eq, "HandWeapon") then return nil end
    if (call(eq, "isRanged") == true) ~= (call(item, "isRanged") == true) then return nil end
    return eq
end

local function withDelta(r, mine, theirs, dec, higherIsBetter)
    mine, theirs = num(mine), num(theirs)
    if not mine or not theirs then return r end
    local d = mine - theirs
    if math.abs(d) < 0.005 then return r end
    r.delta = signed(d, dec)
    if (d > 0) == (higherIsBetter ~= false) then r.deltaColor = C.good else r.deltaColor = C.bad end
    return r
end

-- Attached weapon parts (scope, silencer, sling...). B42: getAllWeaponParts()
-- returns a Java List of WeaponPart; WeaponPart:getPartType() is a plain
-- string. Vanilla's types (Scope/Canon/Sling/Stock/RecoilPad) have vanilla
-- Tooltip_weapon_<type> labels; mod types (Gunworks' Muzzle/Barrel/
-- BayonetKnife) fall back to our UI_BTT_Part_<type>, then the raw type name.
local PART_ORDER = { Scope = 1, Canon = 2, Muzzle = 3, Barrel = 4, BayonetKnife = 5, Stock = 6, RecoilPad = 7, Sling = 8 }

local function partLabel(ptype)
    local s = getText("Tooltip_weapon_" .. ptype)
    if s and s ~= "Tooltip_weapon_" .. ptype then return s end
    return T("UI_BTT_Part_" .. ptype, ptype)
end

local function attachmentRows(item)
    local parts = call(item, "getAllWeaponParts")
    if not parts then return nil end
    local n = num(call(parts, "size")) or 0
    local list = {}
    for i = 0, n - 1 do
        local part = parts:get(i)
        if part then
            local ptype = tostring(call(part, "getPartType") or "")
            local name = call(part, "getDisplayName") or call(part, "getName") or ptype
            table.insert(list, { type = ptype, name = name })
        end
    end
    table.sort(list, function(a, b)
        local oa, ob = PART_ORDER[a.type] or 99, PART_ORDER[b.type] or 99
        if oa ~= ob then return oa < ob end
        return a.type < b.type
    end)
    local rows = {}
    for _, p in ipairs(list) do
        addRow(rows, p.type ~= "" and partLabel(p.type) or T("UI_BTT_Part", "Part"), p.name)
    end
    return rows
end

-- Gunworks (Workshop SWMG) bayonets use MountOn = Base.GenericFakeItem and
-- keep their real gun list in Bayonet.BayonetMountableWeapons
-- (weapon -> { bayonetType = true }). Loaded once; nil without Gunworks.
local gwBayonet
local function gunworksBayonet()
    if gwBayonet == nil then
        local ok, mod = pcall(require, "WeaponSystems/Utils/Bayonet")
        gwBayonet = (ok and type(mod) == "table" and type(mod.BayonetMountableWeapons) == "table") and mod or false
    end
    return gwBayonet or nil
end

local MAX_FITS = 16

-- Weapon attachment items (scopes, silencers, slings...): which guns they fit.
local function buildWeaponPart(item, player, model)
    table.insert(model.chips, T("UI_BTT_Chip_Attachment", "Attachment"))
    local rows = {}
    local ptype = call(item, "getPartType")
    if ptype ~= nil and tostring(ptype) ~= "" then
        addRow(rows, T("UI_BTT_PartType", "Slot"), partLabel(tostring(ptype)))
    end
    addSection(model, section(T("UI_BTT_Sec_Attachment", "ATTACHMENT"), rows))

    -- Collect compatible gun types: vanilla MountOn list + Gunworks bayonet registry.
    local types, seen = {}, {}
    local function add(t)
        t = tostring(t)
        if t ~= "" and not seen[t] and t ~= "Base.GenericFakeItem" then
            seen[t] = true
            table.insert(types, t)
        end
    end
    local mount = call(item, "getMountOn")
    local n = mount and num(call(mount, "size")) or 0
    for i = 0, n - 1 do add(mount:get(i)) end
    local gb = gunworksBayonet()
    if gb then
        local me = item:getFullType()
        for weaponType, bayonets in pairs(gb.BayonetMountableWeapons) do
            if type(bayonets) == "table" and bayonets[me] then add(weaponType) end
        end
    end

    if #types > 0 then
        -- Guns the player is carrying go first, marked "yours".
        local inv = player and call(player, "getInventory")
        local entries = {}
        for _, t in ipairs(types) do
            local owned = inv and call(inv, "containsTypeRecurse", t) == true
            table.insert(entries, { name = itemName(t) or t, owned = owned })
        end
        table.sort(entries, function(a, b)
            if a.owned ~= b.owned then return a.owned end
            return a.name < b.name
        end)
        local list = {}
        for i, e in ipairs(entries) do
            if i > MAX_FITS then break end
            table.insert(list, { name = e.name, count = e.owned and T("UI_BTT_Yours", "yours") or "" })
        end
        if #entries > MAX_FITS then
            table.insert(list, { name = T("UI_BTT_MoreItems", "+%1 more", #entries - MAX_FITS), count = "" })
        end
        table.insert(model.sections, { title = T("UI_BTT_Sec_Fits", "FITS"), list = list })
    end
    return model
end

local function buildWeapon(item, player, model)
    local ranged = call(item, "isRanged") == true
    table.insert(model.chips, ranged and T("UI_BTT_Chip_Firearm", "Firearm") or T("UI_BTT_Chip_Weapon", "Weapon"))
    if call(item, "isTwoHandWeapon") or call(item, "isRequiresEquippedBothHands") then
        table.insert(model.chips, T("UI_BTT_Chip_TwoHanded", "Two-handed"))
    end
    model.bar = conditionBar(item)

    local eq = compareWith(item, player)
    local minD, maxD = num(call(item, "getMinDamage")), num(call(item, "getMaxDamage"))
    local rows = {}

    if minD and maxD then
        local r = row(T("UI_BTT_Damage", "Damage"), fmt(minD, 1) .. " - " .. fmt(maxD, 1))
        if eq then withDelta(r, maxD, call(eq, "getMaxDamage"), 1) end
        table.insert(rows, r)
    end

    if ranged then
        local range = num(call(item, "getMaxRange"))
        if range then
            local r = row(T("UI_BTT_Range", "Range"), fmt(range, 1))
            if eq then withDelta(r, range, call(eq, "getMaxRange"), 1) end
            table.insert(rows, r)
        end
        local hit = num(call(item, "getHitChance"))
        if hit then
            local r = row(T("UI_BTT_HitChance", "Hit chance"), fmt(hit, 0) .. "%")
            if eq then withDelta(r, hit, call(eq, "getHitChance"), 0) end
            table.insert(rows, r)
        end
        local cur, max = num(call(item, "getCurrentAmmoCount")), num(call(item, "getMaxAmmo"))
        if cur and max and max > 0 then
            local loaded = fmt(cur, 0) .. " / " .. fmt(max, 0)
            if call(item, "isRoundChambered") then loaded = loaded .. " +1" end
            addRow(rows, T("UI_BTT_Ammo", "Loaded"), loaded)
        end
        local ammo = call(item, "getAmmoType")
        if ammo ~= nil then addRow(rows, T("UI_BTT_AmmoType", "Ammo"), itemName(ammo)) end
        local mag = call(item, "getMagazineType")
        if mag ~= nil and mag ~= "" then addRow(rows, T("UI_BTT_Magazine", "Magazine"), itemName(mag)) end
        if call(item, "isJammed") then addRow(rows, T("UI_BTT_Jammed", "Jammed"), T("UI_BTT_Yes", "Yes"), C.bad) end
    else
        local crit = num(call(item, "getCriticalChance"))
        if crit then
            local r = row(T("UI_BTT_Crit", "Critical chance"), fmt(crit, 0) .. "%")
            if eq then withDelta(r, crit, call(eq, "getCriticalChance"), 0) end
            table.insert(rows, r)
        end
        local reach = num(call(item, "getMaxRange"))
        if reach then
            local r = row(T("UI_BTT_Reach", "Reach"), fmt(reach, 2))
            if eq then withDelta(r, reach, call(eq, "getMaxRange"), 2) end
            table.insert(rows, r)
        end
        local hits = num(call(item, "getMaxHitCount"))
        if hits and hits > 0 then
            local r = row(T("UI_BTT_MaxTargets", "Max targets"), fmt(hits, 0))
            if eq then withDelta(r, hits, call(eq, "getMaxHitCount"), 0) end
            table.insert(rows, r)
        end
    end
    addSection(model, section(ranged and T("UI_BTT_Sec_Firearm", "FIREARM") or T("UI_BTT_Sec_Combat", "COMBAT"), rows))
    addSection(model, section(T("UI_BTT_Sec_Attachments", "ATTACHMENTS"), attachmentRows(item)))

    local state = {}
    -- B42 split weapons (separate head + handle): like vanilla, the main
    -- condition is the handle's, and the head gets its own line.
    if call(item, "hasHeadCondition") then
        if model.bar then model.bar.label = T("Tooltip_weapon_HandleCondition", "Handle Condition") end
        local hc, hcMax = num(call(item, "getHeadCondition")), num(call(item, "getHeadConditionMax"))
        if hc and hcMax and hcMax > 0 then
            local frac = math.max(0, math.min(1, hc / hcMax))
            table.insert(state, row(T("Tooltip_weapon_HeadCondition", "Head Condition"),
                fmt(hc, 0) .. " / " .. fmt(hcMax, 0), frac < 0.3 and C.bad or frac < 0.6 and C.warn or nil))
        end
    end
    addSoilRows(item, state, 100)
    addSection(model, section(T("UI_BTT_Sec_State", "STATE"), state))

    -- YOU: the player's skill for this weapon type
    local perk = weaponPerk(item)
    if perk and player then
        local lvl = num(call(player, "getPerkLevel", perk))
        if lvl then
            addSection(model, section(T("UI_BTT_Sec_You", "YOU"), {
                row(T("UI_BTT_Skill", "%1 skill", perkName(perk)), T("UI_BTT_Level", "Level %1", fmt(lvl, 0))),
            }))
        end
    end

    -- Shift: the less-used numbers
    local more = model.more
    if ranged then
        addNonZero(more, T("UI_BTT_Crit", "Critical chance"), call(item, "getCriticalChance"), fmt(num(call(item, "getCriticalChance")), 0) .. "%")
        addNonZero(more, T("UI_BTT_AimTime", "Aiming time"), call(item, "getAimingTime"))
        addNonZero(more, T("UI_BTT_ReloadTime", "Reload time"), call(item, "getReloadTime"))
        addNonZero(more, T("UI_BTT_Recoil", "Recoil delay"), call(item, "getRecoilDelay"))
        addNonZero(more, T("UI_BTT_Noise", "Noise radius"), call(item, "getSoundRadius"))
        local fm = call(item, "getFireMode")
        if type(fm) == "string" and fm ~= "" then addRow(more, T("UI_BTT_FireMode", "Fire mode"), fm) end
    else
        addNonZero(more, T("UI_BTT_MinReach", "Minimum reach"), call(item, "getMinRange"), fmt(num(call(item, "getMinRange")), 2))
        if call(item, "hasSharpness") then
            local sh = pct(call(item, "getSharpness"))
            if sh then addRow(more, T("UI_BTT_Sharpness", "Sharpness"), fmt(sh, 0) .. "%") end
        end
    end
    local lower = num(call(item, "getConditionLowerChance"))
    if lower and lower > 0 then addRow(more, T("UI_BTT_LowerChance", "Wear chance per hit"), T("UI_BTT_OneIn", "1 in %1", fmt(lower, 0))) end
    addNonZero(more, T("UI_BTT_Endurance", "Stamina use"), call(item, "getEnduranceMod"), "x" .. fmt(num(call(item, "getEnduranceMod")), 2))
    addNonZero(more, T("UI_BTT_Repaired", "Times repaired"), call(item, "getHaveBeenRepaired"), fmt(num(call(item, "getHaveBeenRepaired")), 0))
    return model
end

---------------------------------------------------------
-- Food
---------------------------------------------------------
local NEVER_ROTS = 100000 -- vanilla non-perishables use huge OffAge values

local function freshnessBar(item)
    if call(item, "isRotten") then
        return { label = T("UI_BTT_Freshness", "Freshness"), text = T("UI_BTT_Rotten", "Rotten"),
                 frac = 0, color = C.barBad, textColor = C.bad }
    end
    local age, offAge, offMax = num(call(item, "getAge")), num(call(item, "getOffAge")), num(call(item, "getOffAgeMax"))
    if not age or not offAge or offAge >= NEVER_ROTS then return nil end
    if call(item, "isFrozen") then
        return { label = T("UI_BTT_Freshness", "Freshness"), text = T("UI_BTT_FrozenPaused", "Frozen (not spoiling)"),
                 frac = math.max(0, 1 - age / math.max(offAge, 0.01)), color = C.barFluid }
    end
    local function left(days)
        if days < 1 then return T("UI_BTT_HoursLeft", "%1 hours left", fmt(math.max(1, days * 24), 0)) end
        return T("UI_BTT_DaysLeft", "%1 days left", fmt(days, days < 10 and 1 or 0))
    end
    if age < offAge then
        local frac = math.max(0, 1 - age / math.max(offAge, 0.01))
        return { label = T("UI_BTT_Freshness", "Freshness"), text = T("UI_BTT_Fresh", "Fresh") .. " - " .. left(offAge - age),
                 frac = frac, color = C.barGood, textColor = C.good }
    end
    local text = T("UI_BTT_Stale", "Stale")
    local frac = 0.15
    if offMax and offMax > offAge and offMax < NEVER_ROTS then
        text = text .. " - " .. T("UI_BTT_UntilRotten", "rots in %1 days", fmt(math.max(0, offMax - age), 1))
        frac = math.max(0.02, 0.3 * (1 - (age - offAge) / (offMax - offAge)))
    end
    return { label = T("UI_BTT_Freshness", "Freshness"), text = text, frac = frac, color = C.barWarn, textColor = C.warn }
end

-- Cooking progress, same rule and numbers as the inventory window's bar:
-- only while the food is cookable, not frozen and actually hot (heat > 1.6).
-- Fills green up to cooked, then red from cooked to burnt.
local function cookingBar(item)
    if not call(item, "isIsCookable") or call(item, "isFrozen") then return nil end
    local heat = num(call(item, "getHeat"))
    if not heat or heat <= 1.6 then return nil end
    local ct, mtc, mtb = num(call(item, "getCookingTime")), num(call(item, "getMinutesToCook")), num(call(item, "getMinutesToBurn"))
    if not ct or not mtc or mtc <= 0 then return nil end
    if call(item, "isBurnt") or (mtb and ct > mtb) then
        return { label = T("IGUI_invpanel_Burnt", "Burnt"), text = T("UI_BTT_Chip_Burnt", "Burnt"),
                 frac = 1, color = C.barBad, textColor = C.bad }
    end
    if ct > mtc and mtb and mtb > mtc then
        local f = math.min(1, (ct - mtc) / (mtb - mtc))
        return { label = T("IGUI_invpanel_Burning", "Burning"), text = fmt(f * 100, 0) .. "%",
                 frac = f, color = C.barBad, textColor = C.bad }
    end
    local f = math.min(1, ct / mtc)
    return { label = T("IGUI_invpanel_Cooking", "Cooking"), text = fmt(f * 100, 0) .. "%",
             frac = f, color = C.barGood }
end

-- How frozen the food is (0-100), same value as the inventory window's
-- "Freezing" bar. Shown while it's changing: partly frozen, or fully
-- frozen but sitting in heat (thawing in a stove before cooking starts).
-- A fully frozen item in a freezer keeps the freshness bar instead.
local function freezeBar(item)
    local ft = num(call(item, "getFreezingTime"))
    if not ft or ft <= 0 then return nil end
    local heat = num(call(item, "getHeat")) or 1
    if ft >= 100 and heat <= 1 then return nil end
    local f = math.min(1, ft / 100)
    local label = heat > 1 and T("UI_BTT_Thawing", "Thawing") or T("IGUI_invpanel_FreezingTime", "Freezing")
    -- "%" is appended here, not in the translation: getText mangles "%1%".
    return { label = label, text = fmt(f * 100, 0) .. "% " .. T("UI_BTT_PctFrozen", "frozen"),
             frac = f, color = C.barFluid }
end

-- Food stat changes are stored as fractions for some stats (hunger -0.2 = -20)
local function scaled(v)
    v = num(v)
    if not v then return nil end
    if math.abs(v) <= 1 then v = v * 100 end
    return v
end

local function buildFood(item, player, model)
    table.insert(model.chips, T("UI_BTT_Chip_Food", "Food"))
    if call(item, "isBurnt") then table.insert(model.chips, T("UI_BTT_Chip_Burnt", "Burnt"))
    elseif call(item, "isCooked") then table.insert(model.chips, T("UI_BTT_Chip_Cooked", "Cooked")) end
    if call(item, "isFrozen") then table.insert(model.chips, T("UI_BTT_Chip_Frozen", "Frozen")) end
    -- While it's on the heat, cooking progress is what matters, so it takes
    -- the single bar slot; freshness comes back once it's off the heat.
    model.bar = cookingBar(item) or freezeBar(item) or freshnessBar(item)

    local rows = {}
    local hunger = scaled(num(call(item, "getHungerChange")) or num(call(item, "getHungChange")))
    if hunger and math.abs(hunger) >= 0.5 then
        table.insert(rows, row(T("UI_BTT_Hunger", "Hunger"), signed(hunger, 0), effectColor(hunger, false)))
    end
    local function eff(key, fb, v, positiveIsGood)
        v = num(v)
        if v and math.abs(v) >= 0.5 then table.insert(rows, row(T(key, fb), signed(v, 0), effectColor(v, positiveIsGood))) end
    end
    eff("UI_BTT_Thirst", "Thirst", scaled(call(item, "getThirstChange")), false)
    eff("UI_BTT_Unhappiness", "Unhappiness", call(item, "getUnhappyChange"), false)
    eff("UI_BTT_Boredom", "Boredom", call(item, "getBoredomChange"), false)
    eff("UI_BTT_Stress", "Stress", scaled(call(item, "getStressChange")), false)
    eff("UI_BTT_Energy", "Endurance", scaled(call(item, "getEnduranceChange")), true)
    eff("UI_BTT_Fatigue", "Fatigue", scaled(call(item, "getFatigueChange")), false)
    if call(item, "isbDangerousUncooked") and not call(item, "isCooked") then
        table.insert(rows, row(T("UI_BTT_DangerRaw", "Dangerous to eat raw"), "!", C.bad))
    end
    addSection(model, section(T("UI_BTT_Sec_WhenEaten", "WHEN EATEN"), rows))

    local cal, carb, prot, fat = num(call(item, "getCalories")), num(call(item, "getCarbohydrates")),
                                 num(call(item, "getProteins")), num(call(item, "getLipids"))
    if (cal or 0) > 0 or (carb or 0) > 0 or (prot or 0) > 0 or (fat or 0) > 0 then
        table.insert(model.sections, {
            title = T("UI_BTT_Sec_Nutrition", "NUTRITION"),
            tiles = {
                { value = fmt(cal or 0, 0), label = T("UI_BTT_Calories", "Calories") },
                { value = fmt(carb or 0, 0) .. "g", label = T("UI_BTT_Carbs", "Carbs") },
                { value = fmt(prot or 0, 0) .. "g", label = T("UI_BTT_Protein", "Protein") },
                { value = fmt(fat or 0, 0) .. "g", label = T("UI_BTT_Fat", "Fat") },
            },
        })
    end

    -- Dish ingredients (salads, soups, stews, sandwiches...) as icons, like
    -- vanilla. getExtraItems()/getSpices() hold item-type names.
    local icons, byKey = {}, {}
    local function addIcons(list)
        local n = list and num(call(list, "size")) or 0
        for i = 0, n - 1 do
            local ft = list:get(i)
            local key = ft and tostring(ft)
            local tex = key and BT.Data.iconFor(key)
            if tex then
                if byKey[key] then
                    byKey[key].count = byKey[key].count + 1
                else
                    byKey[key] = { tex = tex, count = 1 }
                    table.insert(icons, byKey[key])
                end
            end
        end
    end
    addIcons(call(item, "getExtraItems"))
    addIcons(call(item, "getSpices"))
    if #icons > 0 then
        table.insert(model.sections, { title = T("UI_BTT_Sec_Ingredients", "INGREDIENTS"), icons = icons })
    end

    local cook = num(call(item, "getMinutesToCook"))
    if cook and cook > 0 and call(item, "isIsCookable") then
        addRow(model.more, T("UI_BTT_CookTime", "Cooking time"), T("UI_BTT_Minutes", "%1 min", fmt(cook, 0)))
    end
    local age, offAge, offMax = num(call(item, "getAge")), num(call(item, "getOffAge")), num(call(item, "getOffAgeMax"))
    if age and offAge and offAge < NEVER_ROTS then
        addRow(model.more, T("UI_BTT_Fresh", "Fresh"), fmt(offAge, 1) .. "d")
        if offMax and offMax < NEVER_ROTS then addRow(model.more, T("UI_BTT_Rotten", "Rotten"), fmt(offMax, 1) .. "d") end
    end
    return model
end

---------------------------------------------------------
-- Clothing
---------------------------------------------------------
local function speedMod(v)
    v = num(v)
    if not v or math.abs(v - 1) < 0.005 then return nil end
    local d = (v - 1) * 100
    return signed(d, 0) .. "%", (d >= 0) and C.good or C.bad
end

local function buildClothing(item, player, model)
    table.insert(model.chips, T("UI_BTT_Chip_Clothing", "Clothing"))
    local loc = call(item, "getBodyLocation")
    if loc ~= nil then
        local s = BT.pretty(loc)
        if s and s ~= "" then table.insert(model.chips, s) end
    end
    model.bar = conditionBar(item)

    local prot = {}
    local function defense(key, fb, v)
        v = pct(v)
        if v and v > 0.05 then table.insert(prot, row(T(key, fb), fmt(v, 0) .. "%")) end
    end
    defense("UI_BTT_Bite", "Bite", call(item, "getBiteDefense"))
    defense("UI_BTT_Scratch", "Scratch", call(item, "getScratchDefense"))
    defense("UI_BTT_Bullet", "Bullet", call(item, "getBulletDefense"))
    addSection(model, section(T("UI_BTT_Sec_Protection", "PROTECTION"), prot))

    local comfort = {}
    local function stat(key, fb, v)
        v = pct(v)
        if v and v > 0.05 then table.insert(comfort, row(T(key, fb), fmt(v, 0) .. "%")) end
    end
    stat("UI_BTT_Insulation", "Insulation", call(item, "getInsulation"))
    stat("UI_BTT_Wind", "Wind resistance", call(item, "getWindresistance") or call(item, "getWindresist"))
    stat("UI_BTT_Water", "Water resistance", call(item, "getWaterResistance") or call(item, "getWaterresist"))
    local run, runC = speedMod(call(item, "getRunSpeedModifier"))
    if run then table.insert(comfort, row(T("UI_BTT_RunSpeed", "Running speed"), run, runC)) end
    local cmb, cmbC = speedMod(call(item, "getCombatSpeedModifier"))
    if cmb then table.insert(comfort, row(T("UI_BTT_CombatSpeed", "Combat speed"), cmb, cmbC)) end
    addSection(model, section(T("UI_BTT_Sec_Comfort", "COMFORT"), comfort))

    local state = {}
    local holes = num(call(item, "getHolesNumber"))
    if holes and holes > 0 then table.insert(state, row(T("UI_BTT_Holes", "Holes"), fmt(holes, 0), C.bad)) end
    local patches = num(call(item, "getPatchesNumber"))
    if patches and patches > 0 then table.insert(state, row(T("UI_BTT_Patches", "Patches"), fmt(patches, 0))) end
    local function level(key, fb, v)
        v = pct(v)
        if v and v >= 1 then table.insert(state, row(T(key, fb), fmt(v, 0) .. "%", C.warn)) end
    end
    addSoilRows(item, state)
    level("UI_BTT_Wetness", "Wetness", call(item, "getWetness"))
    addSection(model, section(T("UI_BTT_Sec_State", "STATE"), state))
    return model
end

---------------------------------------------------------
-- Bags / containers
---------------------------------------------------------
local MAX_LIST = 10
local MAX_ICONS = 24 -- 3 rows on a normal-width tooltip; the rest show as "+N"

local function buildContainer(item, player, model)
    table.insert(model.chips, T("UI_BTT_Chip_Container", "Container"))
    if call(item, "isEquipped") then table.insert(model.chips, T("UI_BTT_Chip_Equipped", "Equipped")) end

    local inv = call(item, "getInventory") or call(item, "getItemContainer")
    local cap = inv and player and num(call(inv, "getEffectiveCapacity", player))
    cap = cap or num(call(item, "getCapacity")) or (inv and num(call(inv, "getCapacity")))
    local used = inv and (num(call(inv, "getCapacityWeight")) or num(call(inv, "getContentsWeight")))
    if cap and cap > 0 and used then
        local frac = math.max(0, math.min(1, used / cap))
        model.bar = { label = T("UI_BTT_Contents", "Contents"), text = fmt(used, 1) .. " / " .. fmt(cap, 1),
                      frac = frac, color = frac > 0.9 and C.barWarn or C.barFluid }
    end

    local stats = {}
    if cap then table.insert(stats, row(T("UI_BTT_Capacity", "Capacity"), fmt(cap, 1))) end
    local wr = num(call(item, "getWeightReduction"))
    if wr and wr > 0 then table.insert(stats, row(T("UI_BTT_WeightReduction", "Weight reduction"), fmt(wr, 0) .. "%", C.good)) end
    local run, runC = speedMod(call(item, "getRunSpeedModifier"))
    if run then table.insert(stats, row(T("UI_BTT_RunSpeed", "Running speed"), run, runC)) end
    addSection(model, section(T("UI_BTT_Sec_Stats", "STATS"), stats))

    local state = {}
    addSoilRows(item, state)
    addSection(model, section(T("UI_BTT_Sec_State", "STATE"), state))

    -- Contents as an icon grid (like vanilla), one icon per kind of item
    -- with an "x3" count, biggest stacks first. Items are grouped by type
    -- and name, and each uses its own icon (getTex), so colour variants
    -- and renamed items still look right. Falls back to the text list
    -- only if no icon could be found at all.
    local items = inv and call(inv, "getItems")
    local n = items and num(call(items, "size")) or 0
    if n > 0 then
        local groups, order = {}, {}
        for i = 0, n - 1 do
            local it = items:get(i)
            local name = it and (call(it, "getDisplayName") or call(it, "getName"))
            if name then
                local key = tostring(call(it, "getFullType")) .. "|" .. name
                local g = groups[key]
                if not g then
                    g = { name = name, count = 0,
                          tex = call(it, "getTex") or BT.Data.iconFor(call(it, "getFullType")) }
                    groups[key] = g
                    table.insert(order, g)
                end
                g.count = g.count + 1
            end
        end
        table.sort(order, function(a, b)
            if a.count ~= b.count then return a.count > b.count end
            return a.name < b.name
        end)

        local icons, missing = {}, false
        for i, g in ipairs(order) do
            if i > MAX_ICONS then break end
            if not g.tex then missing = true; break end
            table.insert(icons, { tex = g.tex, count = g.count })
        end
        if not missing then
            if #order > MAX_ICONS then
                table.insert(icons, { label = "+" .. (#order - MAX_ICONS), count = 1 })
            end
            table.insert(model.sections, { title = T("UI_BTT_Sec_Inside", "INSIDE"), icons = icons })
        else
            local list = {}
            for i, g in ipairs(order) do
                if i > MAX_LIST then break end
                table.insert(list, { name = g.name, count = "x" .. g.count })
            end
            if #order > MAX_LIST then
                table.insert(list, { name = T("UI_BTT_MoreItems", "+%1 more", #order - MAX_LIST), count = "" })
            end
            table.insert(model.sections, { title = T("UI_BTT_Sec_Inside", "INSIDE"), list = list })
        end
    end
    return model
end

---------------------------------------------------------
-- Fluid containers (bottles, pots, jerry cans...)
---------------------------------------------------------
local function volume(liters, capLiters)
    if (capLiters or liters) < 10 then return fmt(liters * 1000, 0) .. " mL" end
    return fmt(liters, 1) .. " L"
end

-- The liquid's real colour, same as vanilla's ISFluidBar
-- (container:getColor() is the mixed colour of everything inside).
-- Very dark liquids get lifted a little so they still show on the dark
-- tooltip background. Falls back to our standard blue.
local function fluidColor(fc)
    local c = call(fc, "getColor")
    local r, g, b = num(call(c, "getRedFloat")), num(call(c, "getGreenFloat")), num(call(c, "getBlueFloat"))
    if not (r and g and b) then return C.barFluid end
    local top = math.max(r, g, b)
    if top < 0.35 then
        local lift = 0.35 - top
        r, g, b = r + lift, g + lift, b + lift
    end
    return { r, g, b }
end

local function buildFluid(item, player, model, fc)
    table.insert(model.chips, categoryChip(item) or T("UI_BTT_Chip_FluidContainer", "Fluid container"))
    local amount, cap = num(call(fc, "getAmount")) or 0, num(call(fc, "getCapacity")) or 0
    local fluidName
    if amount > 0 then
        local fluid = call(fc, "getPrimaryFluid")
        fluidName = fluid and (call(fluid, "getDisplayName") or call(fluid, "getFluidTypeString"))
    end
    if cap > 0 then
        local frac = math.max(0, math.min(1, amount / cap))
        model.bar = { label = fluidName or T("UI_BTT_Fluid", "Fluid"),
                      text = amount > 0 and (volume(amount, cap) .. " / " .. volume(cap, cap)) or T("UI_BTT_Empty", "Empty"),
                      frac = frac, color = amount > 0 and fluidColor(fc) or C.barFluid }
    end
    -- condition matters for e.g. cooking pots that can break
    local cb = conditionBar(item)
    if cb and cb.frac < 1 then
        addSection(model, section(T("UI_BTT_Sec_State", "STATE"), { row(cb.label, cb.text, cb.frac < 0.3 and C.bad or nil) }))
    end
    return model
end

---------------------------------------------------------
-- Books, magazines, newspapers
-- Read-status rules follow vanilla's ISInventoryPane:isLiteratureRead.
---------------------------------------------------------
local MAX_RECIPES = 8

local function readingEffects(item, rows)
    local function eff(key, fb, v)
        v = num(v)
        if v and math.abs(v) >= 0.5 then table.insert(rows, row(T(key, fb), signed(v, 0), effectColor(v, false))) end
    end
    eff("UI_BTT_Boredom", "Boredom", call(item, "getBoredomChange"))
    eff("UI_BTT_Unhappiness", "Unhappiness", call(item, "getUnhappyChange"))
    eff("UI_BTT_Stress", "Stress", scaled(call(item, "getStressChange")))
end

-- Cached: looked up once per recipe id, so even a lookup that errors can
-- never repeat every frame.
local recipeNames = {}
local function recipeName(id)
    id = tostring(id)
    if recipeNames[id] then return recipeNames[id] end
    local ok, name = pcall(function() return Translator.getRecipeName(id) end)
    if not (ok and type(name) == "string" and name ~= "") then name = BT.pretty(id) end
    recipeNames[id] = name
    return name
end

local function knowsRecipe(player, id)
    local known = player and call(player, "getKnownRecipes")
    return known and call(known, "contains", id) == true
end

local function buildLiterature(item, player, model)
    local skill = call(item, "getSkillTrained")
    local book = SkillBook and skill and SkillBook[skill]
    local modData = call(item, "hasModData") and call(item, "getModData") or nil

    -- Pages (skill books and long reads)
    local pages = num(call(item, "getNumberOfPages")) or 0
    if pages > 0 then
        local read = player and num(call(player, "getAlreadyReadPages", call(item, "getFullType"))) or 0
        read = math.max(0, math.min(pages, read))
        local frac = read / pages
        model.bar = { label = T("UI_BTT_Pages", "Pages read"),
                      text = (read >= pages) and T("UI_BTT_Finished", "Finished") or (fmt(read, 0) .. " / " .. fmt(pages, 0)),
                      frac = frac, color = (read >= pages) and C.barGood or C.barFluid,
                      textColor = (read >= pages) and C.good or nil }
    end

    if book and book.perk then
        table.insert(model.chips, T("UI_BTT_Chip_SkillBook", "Skill book"))
        local perkLabel = perkName(book.perk)
        table.insert(model.chips, perkLabel)
        local from, to = num(call(item, "getLvlSkillTrained")), num(call(item, "getMaxLevelTrained"))
        local mine = player and num(call(player, "getPerkLevel", book.perk)) or nil
        local rows = {}
        if from and to and from > 0 then
            addRow(rows, T("UI_BTT_Teaches", "Teaches levels"), fmt(from, 0) .. " - " .. fmt(to, 0))
            -- vanilla volumes cover two levels each: 1-2 = vol 1 ... 9-10 = vol 5
            local mult = book["maxMultiplier" .. tostring(math.floor((from - 1) / 2) + 1)]
            if mult then addRow(rows, T("UI_BTT_XpBoost", "XP boost"), "x" .. fmt(mult, 1), C.good) end
        end
        if mine then
            addRow(rows, T("UI_BTT_Skill", "%1 skill", perkLabel), T("UI_BTT_Level", "Level %1", fmt(mine, 0)))
            if from and to and from > 0 then
                if from > mine + 1 then
                    addRow(rows, T("UI_BTT_Status", "Status"), T("UI_BTT_TooAdvanced", "Too advanced (need level %1)", fmt(from - 1, 0)), C.bad)
                elseif to < mine + 1 then
                    addRow(rows, T("UI_BTT_Status", "Status"), T("UI_BTT_AlreadyPast", "You're past this book"), C.label)
                else
                    addRow(rows, T("UI_BTT_Status", "Status"), T("UI_BTT_UsefulNow", "Useful now"), C.good)
                end
            end
        end
        addSection(model, section(T("UI_BTT_Sec_Skill", "SKILL"), rows))
        return model
    end

    -- Recipe magazines (list) or a single learned recipe in mod data
    local recipes = {}
    local list = call(item, "getLearnedRecipes")
    local n = list and num(call(list, "size")) or 0
    for i = 0, n - 1 do table.insert(recipes, list:get(i)) end
    if #recipes == 0 and modData and modData.learnedRecipe then table.insert(recipes, modData.learnedRecipe) end
    if #recipes > 0 then
        table.insert(model.chips, T("UI_BTT_Chip_Recipes", "Recipes"))
        local rows, newCount = {}, 0
        for i, id in ipairs(recipes) do
            local known = knowsRecipe(player, id)
            if not known then newCount = newCount + 1 end
            if i <= MAX_RECIPES then
                table.insert(rows, row(recipeName(id), known and T("UI_BTT_Known", "Known") or T("UI_BTT_New", "New"),
                                       known and C.label or C.good))
            end
        end
        if #recipes > MAX_RECIPES then
            table.insert(rows, row(T("UI_BTT_MoreItems", "+%1 more", #recipes - MAX_RECIPES), ""))
        end
        local title = T("UI_BTT_Sec_Teaches", "TEACHES")
        if newCount == 0 then title = title .. "  -  " .. T("UI_BTT_AllKnown", "ALL KNOWN") end
        addSection(model, section(title, rows))
        return model
    end

    -- Everything else readable: books, comics, newspapers, flyers
    table.insert(model.chips, categoryChip(item) or T("UI_BTT_Chip_Reading", "Reading"))
    local rows = {}
    readingEffects(item, rows)
    local readAlready = nil
    if modData and player then
        if modData.literatureTitle then readAlready = call(player, "isLiteratureRead", modData.literatureTitle) == true end
        if modData.printMedia and modData.printMedia.title then readAlready = call(player, "isPrintMediaRead", modData.printMedia.title) == true end
    end
    if readAlready ~= nil then
        table.insert(rows, row(T("UI_BTT_ReadIt", "Already read"), readAlready and T("UI_BTT_Yes", "Yes") or T("UI_BTT_No", "No"),
                               readAlready and C.label or C.good))
    end
    addSection(model, section(T("UI_BTT_Sec_WhenRead", "WHEN READ"), rows))
    return model
end

---------------------------------------------------------
-- Gun magazines (loose, not in a gun)
---------------------------------------------------------
local function buildMagazine(item, player, model, cur, max)
    table.insert(model.chips, T("UI_BTT_Chip_Magazine", "Magazine"))
    local frac = math.max(0, math.min(1, cur / max))
    model.bar = { label = T("UI_BTT_Ammo", "Loaded"), text = fmt(cur, 0) .. " / " .. fmt(max, 0),
                  frac = frac, color = frac > 0 and C.barFluid or C.barBad }
    local rows = {}
    local ammo = call(item, "getAmmoType")
    if ammo ~= nil then addRow(rows, T("UI_BTT_AmmoType", "Ammo"), itemName(ammo)) end
    addSection(model, section(T("UI_BTT_Sec_Stats", "STATS"), rows))
    return model
end

---------------------------------------------------------
-- Vehicle parts
---------------------------------------------------------
local function buildVehiclePart(item, player, model, mechType)
    table.insert(model.chips, T("UI_BTT_Chip_VehiclePart", "Vehicle part"))
    model.bar = conditionBar(item)
    local rows = {}
    -- Drainable parts (car batteries): charge is what you need to know, so it
    -- takes the bar and condition moves to a row. Same 0..1 value vanilla's
    -- vehicle code reads for battery charge.
    if instanceof(item, "DrainableComboItem") then
        local charge = num(call(item, "getCurrentUsesFloat"))
        if charge then
            charge = math.max(0, math.min(1, charge))
            local cond, condMax = num(call(item, "getCondition")), num(call(item, "getConditionMax"))
            if cond and condMax and condMax > 0 then
                addRow(rows, T("UI_BTT_Condition", "Condition"), fmt(cond, 0) .. " / " .. fmt(condMax, 0),
                       cond <= 0 and C.bad or nil)
            end
            model.bar = { label = T("UI_BTT_Charge", "Charge"), text = fmt(charge * 100, 0) .. "%",
                          frac = charge, color = BT.barColor(charge) }
        end
    end
    local fits = getText("IGUI_VehicleType_" .. tostring(mechType))
    if fits and fits ~= "IGUI_VehicleType_" .. tostring(mechType) then
        addRow(rows, T("UI_BTT_Fits", "Fits"), fits)
    end
    local cap = num(call(item, "getMaxCapacity"))
    if cap and cap > 0 then addRow(rows, T("UI_BTT_Capacity", "Capacity"), fmt(cap, 0)) end
    addSection(model, section(T("UI_BTT_Sec_Stats", "STATS"), rows))
    return model
end

---------------------------------------------------------
-- Everything else ordinary: tools, materials, medical, batteries...
---------------------------------------------------------
-- Still drawn by vanilla: live animals carried as items (their tooltip
-- is a whole animal info panel).
local VANILLA_ONLY = { "AnimalInventoryItem" }

local function keepVanilla(item)
    for _, cls in ipairs(VANILLA_ONLY) do
        if instanceof(item, cls) then return true end
    end
    return false
end

local function buildGeneric(item, player, model)
    table.insert(model.chips, categoryChip(item) or T("UI_BTT_Chip_Item", "Item"))

    -- Uses (batteries, lighters, tape, thread, glue, propane...)
    if instanceof(item, "DrainableComboItem") then
        local cur, max = num(call(item, "getCurrentUses")), num(call(item, "getMaxUses"))
        local frac
        if cur and max and max > 0 then
            frac = cur / max
            model.bar = { label = T("UI_BTT_Uses", "Uses left"), text = fmt(cur, 0) .. " / " .. fmt(max, 0) }
        else
            local f = num(call(item, "getCurrentUsesFloat"))
            if f and f <= 1 then
                frac = f
                model.bar = { label = T("UI_BTT_Uses", "Uses left"), text = fmt(f * 100, 0) .. "%" }
            end
        end
        if model.bar then
            frac = math.max(0, math.min(1, frac))
            model.bar.frac, model.bar.color = frac, BT.barColor(frac)
        end
    end

    -- Condition: when damaged, or always for items tagged ShowCondition
    -- (light bulbs, whetstones, tools...) -- same tag vanilla checks.
    if not model.bar then
        local cb = conditionBar(item)
        local always = ItemTag and ItemTag.SHOW_CONDITION and call(item, "hasTag", ItemTag.SHOW_CONDITION)
        if cb and (always or cb.frac < 0.999) then model.bar = cb end
    end

    -- Medical
    local med = {}
    local bandage = num(call(item, "getBandagePower"))
    if bandage and bandage > 0 then addRow(med, T("UI_BTT_Bandage", "Bandage strength"), fmt(bandage, 1)) end
    local alcohol = num(call(item, "getAlcoholPower"))
    if alcohol and alcohol > 0 then addRow(med, T("UI_BTT_Disinfect", "Disinfectant strength"), fmt(alcohol, 1)) end
    addSection(model, section(T("UI_BTT_Sec_Medical", "MEDICAL"), med))
    return model
end

---------------------------------------------------------
-- Clocks / watches: current time (what vanilla shows) plus the alarm.
---------------------------------------------------------
local function hhmm(h, m)
    return string.format("%d:%02d", h, m)
end

local function addClockRows(item, rows)
    local gt = getGameTime and getGameTime()
    local tod = gt and num(call(gt, "getTimeOfDay"))
    if tod then
        local h = math.floor(tod)
        addRow(rows, T("UI_BTT_CurrentTime", "Current time"), hhmm(h, math.floor((tod - h) * 60)))
    end
    if call(item, "isAlarmSet") then
        local ah, am = num(call(item, "getHour")), num(call(item, "getMinute"))
        if ah and am then addRow(rows, T("UI_BTT_Alarm", "Alarm"), hhmm(ah, am), C.warn) end
    else
        addRow(rows, T("UI_BTT_Alarm", "Alarm"), T("UI_BTT_Off", "Off"), C.hint)
    end
end

-- Wristwatches are clothing (AlarmClockClothing); desk clocks are plain items.
local function buildClock(item, player, model)
    if instanceof(item, "Clothing") then
        model = buildClothing(item, player, model)
    else
        model = buildGeneric(item, player, model)
    end
    local rows = {}
    addClockRows(item, rows)
    local s = section(T("UI_BTT_Sec_Clock", "CLOCK"), rows)
    if s then table.insert(model.sections, 1, s) end
    return model
end

---------------------------------------------------------
-- Recorded media (VHS, CDs): title, type, and whether you've seen all of
-- it -- same "listened to all" check vanilla's media list uses.
---------------------------------------------------------
local function buildMedia(item, player, model)
    local md = call(item, "getMediaData")
    local cat = md and call(md, "getCategory")
    local chip = T("UI_BTT_Chip_Media", "Media")
    if cat == "Home-VHS" then chip = T("UI_BTT_Chip_HomeVHS", "Home VHS")
    elseif cat == "Retail-VHS" then chip = T("UI_BTT_Chip_RetailVHS", "Retail VHS")
    elseif cat == "CDs" then chip = T("UI_BTT_Chip_CD", "CD") end
    table.insert(model.chips, chip)

    local rows = {}
    if md then
        local title = call(md, "hasTitle") and call(md, "getTranslatedTitle")
        if title and title ~= "" then
            local sub = call(md, "hasSubTitle") and call(md, "getTranslatedSubTitle")
            if sub and sub ~= "" then title = title .. " " .. sub end
            addRow(rows, T("UI_BTT_Title", "Title"), title)
        end
        local rm = getZomboidRadio and getZomboidRadio() and call(getZomboidRadio(), "getRecordedMedia")
        if rm and player then
            local ok, seen = pcall(function() return rm:hasListenedToAll(player, md) end)
            if ok and seen ~= nil then
                local isCD = cat == "CDs"
                if seen then
                    addRow(rows, T("UI_BTT_Status", "Status"),
                        isCD and T("UI_BTT_Listened", "Listened to") or T("UI_BTT_Watched", "Watched"), C.good)
                else
                    addRow(rows, T("UI_BTT_Status", "Status"),
                        isCD and T("UI_BTT_NotListened", "Not listened to") or T("UI_BTT_NotWatched", "Not watched"), C.warn)
                end
            end
        end
    end
    addSection(model, section(T("UI_BTT_Sec_Media", "MEDIA"), rows))
    return model
end

---------------------------------------------------------
-- Radios / walkie-talkies / portable TVs: battery and what kind of device.
---------------------------------------------------------
local function buildRadio(item, player, model)
    local dd = call(item, "getDeviceData")
    local isTV = dd and call(dd, "getIsTelevision")
    local twoWay = dd and call(dd, "getIsTwoWay")
    table.insert(model.chips, isTV and T("UI_BTT_Chip_TV", "TV")
        or twoWay and T("UI_BTT_Chip_TwoWay", "Two-way radio")
        or T("UI_BTT_Chip_Radio", "Radio"))

    if dd and call(dd, "getIsBatteryPowered") then
        if call(dd, "getHasBattery") then
            local p = num(call(dd, "getPower"))
            if p then
                p = math.max(0, math.min(1, p))
                model.bar = { label = T("UI_BTT_Battery", "Battery"), text = fmt(p * 100, 0) .. "%",
                              frac = p, color = BT.barColor(p) }
            end
        else
            model.bar = { label = T("UI_BTT_Battery", "Battery"), text = T("UI_BTT_NoBattery", "No battery"),
                          frac = 0, color = C.barBad, textColor = C.bad }
        end
    end

    local rows = {}
    if dd then
        if twoWay then
            local range = num(call(dd, "getTransmitRange"))
            if range and range > 0 then addRow(rows, T("UI_BTT_TransmitRange", "Transmit range"), fmt(range, 0)) end
        end
        if call(dd, "getIsTurnedOn") then addRow(rows, T("UI_BTT_Power", "Power"), T("UI_BTT_On", "On"), C.good) end
    end
    -- vanilla's hint, for handheld devices that aren't in hand yet
    if dd and call(dd, "getIsPortable") and call(item, "isEquipped") ~= true then
        table.insert(rows, row(T("Tooltip_item_Radio", "Equip to operate radio."), "", C.hint))
    end
    addSection(model, section(T("UI_BTT_Sec_Device", "DEVICE"), rows))

    if not model.bar then
        local cb = conditionBar(item)
        if cb and cb.frac < 0.999 then model.bar = cb end
    end
    return model
end

---------------------------------------------------------
-- Entry point
---------------------------------------------------------
function BT.Data.build(item, player)
    if not item then return nil end
    -- ISToolTipInv isn't only used for items: ISFluidBar passes a bare
    -- FluidContainer and ISEnergyBar passes a power Resource. Those have
    -- their own vanilla DoTooltip (e.g. the fluid amount) -- leave them be.
    if not instanceof(item, "InventoryItem") then return nil end
    if keepVanilla(item) then return nil end
    local model = baseModel(item)

    -- Device-style items first: their class decides the card, not their
    -- display category. (Picked-up furniture and lamps -- Moveable -- just
    -- use the generic card below, which is all vanilla shows for them.)
    if call(item, "isRecordedMedia") then return buildMedia(item, player, model) end
    if instanceof(item, "Radio") then return buildRadio(item, player, model) end
    if instanceof(item, "AlarmClock") or instanceof(item, "AlarmClockClothing") then
        return buildClock(item, player, model)
    end

    -- A placed item (floor, table, shelf) keeps its fluid on the world
    -- object, not the item -- same two-step lookup vanilla uses
    -- (ISInventoryPane / ISInventoryItem / ISFluidContainerMenu).
    local fc = call(item, "getFluidContainer")
    if not fc then
        local wi = call(item, "getWorldItem")
        fc = wi and call(wi, "getFluidContainer")
    end

    if instanceof(item, "HandWeapon") then return buildWeapon(item, player, model) end
    if instanceof(item, "Food") then return buildFood(item, player, model) end
    -- Wearable drink holders (canteens on the belt) are Clothing with a
    -- fluid container; what's in them matters more than their comfort stats.
    if instanceof(item, "Clothing") then
        if fc then return buildFluid(item, player, model, fc) end
        return buildClothing(item, player, model)
    end
    if instanceof(item, "InventoryContainer") then return buildContainer(item, player, model) end
    if instanceof(item, "Literature") then return buildLiterature(item, player, model) end
    if fc then return buildFluid(item, player, model, fc) end

    -- Magazines before weapon parts: MarzVanillaGuns redefines every
    -- magazine as ItemType = base:weaponpart (PartType = Clip) so it can
    -- mount on guns, and the round count is what matters on those.
    local maxAmmo = num(call(item, "getMaxAmmo"))
    if maxAmmo and maxAmmo > 0 then
        return buildMagazine(item, player, model, num(call(item, "getCurrentAmmoCount")) or 0, maxAmmo)
    end
    if instanceof(item, "WeaponPart") then return buildWeaponPart(item, player, model) end
    local mech = num(call(item, "getMechanicType"))
    if mech and mech > 0 then return buildVehiclePart(item, player, model, mech) end

    return buildGeneric(item, player, model)
end
