-- shared/SecurityGate_Util.lua
--
-- One list of security-gate sprites (the roll-down/bar gates in front of
-- mall shop doors), shared by:
--   - Cut Down Gate (BlowtorchGateRemoval): which tiles can be cut away
--   - Lockpicking: no "Pick Lock" on a door while a gate still covers it
--
-- ADDING GATES: add the sprite name below. Both features pick it up.

SecurityGate = SecurityGate or {}

local DEBUG = false
local function dbg(msg) if DEBUG then print("[SecurityGate] " .. tostring(msg)) end end

SecurityGate.Sprites = {
    ["location_shop_mall_01_18"] = true,
    ["location_shop_mall_01_19"] = true,
}

---------------------------------------------------------
-- Cut Down Gate requirements, shared so the menu and the server agree.
-- All lookups are recursive (backpacks, dolly) and skip broken/empty items.
---------------------------------------------------------
SecurityGate.CutReq = {
    torchType   = "Base.BlowTorch",
    torchUses   = 1,
    weldLevel   = 2,
    xp          = 5,
    time        = 150,
}

-- Emptiest torch that still has enough fuel, so fuller ones are saved.
function SecurityGate.findTorch(inv)
    local need = SecurityGate.CutReq.torchUses
    local all = inv:getAllTypeRecurse(SecurityGate.CutReq.torchType)
    local best
    for i = 0, all:size() - 1 do
        local t = all:get(i)
        local uses = t:getCurrentUses()
        if uses >= need and (not best or uses < best:getCurrentUses()) then best = t end
    end
    return best
end

function SecurityGate.findMask(inv)
    return inv:getFirstTagEvalRecurse(ItemTag.WELDING_MASK, function(it) return not it:isBroken() end)
end

function SecurityGate.canCut(player)
    local inv = player:getInventory()
    return SecurityGate.findTorch(inv) ~= nil
       and SecurityGate.findMask(inv) ~= nil
       and player:getPerkLevel(Perks.MetalWelding) >= SecurityGate.CutReq.weldLevel
end

function SecurityGate.isGate(obj)
    local spr = obj and obj.getSprite and obj:getSprite()
    local name = spr and spr:getName()
    return name ~= nil and SecurityGate.Sprites[name] == true
end

function SecurityGate.getGateOnSquare(square)
    if not square then return nil end
    local objs = square:getObjects()
    for i = 0, objs:size() - 1 do
        local obj = objs:get(i)
        if SecurityGate.isGate(obj) then return obj end
    end
    return nil
end

-- A door sits on a square's edge, so the gate in front of it can be on the
-- door's own square or on the square across that edge. Checks every
-- segment of a double/garage door (pass the list from getRelatedDoors).
function SecurityGate.isDoorBlocked(doors)
    for _, door in ipairs(doors) do
        local sq = door and door:getSquare()
        if SecurityGate.getGateOnSquare(sq) then
            dbg("gate on door square " .. sq:getX() .. "," .. sq:getY())
            return true
        end
        local ok, opp = pcall(function() return door:getOppositeSquare() end)
        if ok and opp and SecurityGate.getGateOnSquare(opp) then
            dbg("gate on opposite square " .. opp:getX() .. "," .. opp:getY())
            return true
        end
        if DEBUG and sq then
            -- Unknown gate type? This lists every sprite near the door so
            -- its name can be added to SecurityGate.Sprites.
            for _, s in ipairs({ sq, ok and opp or nil }) do
                local objs = s:getObjects()
                for i = 0, objs:size() - 1 do
                    local spr = objs:get(i):getSprite()
                    dbg("near door " .. s:getX() .. "," .. s:getY() .. ": " .. tostring(spr and spr:getName()))
                end
            end
        end
    end
    return false
end
