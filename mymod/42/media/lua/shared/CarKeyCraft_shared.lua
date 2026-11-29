CarKeyCraft = CarKeyCraft or {}

CarKeyCraft.BlankType = "Base.Key_Blank"
CarKeyCraft.CutToolTypes = { "Base.Multitool", "Base.SurvivorMultitool", "Base.SmallFileSet" }

CarKeyCraft.CutSkill = { MetalWelding = 4, Mechanics = 2 }

-- Cutting from outside: how far (tiles) the player may be from the
-- vehicle's centre. Generous so a long trailer / camper still counts when
-- standing at its door; the radial itself only offers the vehicle vanilla
-- says you're interacting with.
CarKeyCraft.OutsideMaxDist = 8

function CarKeyCraft.getKeyBlank(playerObj)
    return playerObj:getInventory():getFirstTypeRecurse(CarKeyCraft.BlankType)
end

function CarKeyCraft.getCutTool(playerObj)
    local inv = playerObj:getInventory()
    for i = 1, #CarKeyCraft.CutToolTypes do
        local item = inv:getFirstTypeRecurse(CarKeyCraft.CutToolTypes[i])
        if item then return item end
    end
    return nil
end

function CarKeyCraft.meetsCutSkill(playerObj)
    return playerObj:getPerkLevel(Perks.MetalWelding) >= CarKeyCraft.CutSkill.MetalWelding
       and playerObj:getPerkLevel(Perks.Mechanics) >= CarKeyCraft.CutSkill.Mechanics
end

function CarKeyCraft.isNear(playerObj, vehicle)
    local dx = playerObj:getX() - vehicle:getX()
    local dy = playerObj:getY() - vehicle:getY()
    local max = CarKeyCraft.OutsideMaxDist
    return dx * dx + dy * dy <= max * max
end

-- Vehicle claims (Minidoracat Vehicle Manager, Workshop 3813972279), if
-- installed. A key is full access, so this asks for MANAGE: the mod makes
-- that owner-only and never shareable. Unclaimed -> allowed; claimed ->
-- only the owner (or an admin). Without the mod, always allowed.
-- Server: the mod's authoritative check. Client: its local cache (menu only).
-- If the API call itself errors, refuse -- never hand out a key to a
-- vehicle whose claim we couldn't check.
function CarKeyCraft.claimAllows(playerObj, vehicle)
    local api = MinidoracatVehicleManagerAPI
    if not api or type(api.canUse) ~= "function" then return true end
    local ok, allowed = pcall(api.canUse, playerObj, vehicle, "MANAGE", { query = true })
    return ok and allowed == true
end
