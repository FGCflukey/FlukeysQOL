-- OVERRIDE of New Music's server/newmusic/zombies/MusicZombieRuntime.lua  (NewMusicMPFix)
-- Copied unchanged from Tali's New Music as updated on Steam 2026-12-24; the ONLY change is
-- the MP-client guard in MusicZombieRuntime.install() at the bottom (marked NewMusicMPFix).
--
-- Why: B42 also loads media/lua/server on multiplayer clients, and New Music's
-- ServerBootstrap installs this runtime without an isClient() check. So every client also
-- rolled each zombie and created REAL items on its own copy of the zombie (AddItem,
-- setAttachedItem, addItemToSpawnAtDeath, zombie modData), separately from the server.
-- New Music already has a client-only MusicZombieVisualRuntime that attaches marked,
-- visual-only items in MP; the client copy of this runtime ran first and pre-empted it.
-- With the guard, the server alone creates the real loot and the visual runtime does what
-- it was designed to do on clients.
--
-- Remove the mod (or this file) once New Music guards this itself. If New Music changes
-- this file in an update, this copy hides that change, so re-check after New Music updates.

local DEBUG = false -- NewMusicMPFix
local function dbg(msg) if DEBUG then print("[NewMusicMPFix:Client] " .. tostring(msg)) end end

local MusicZombieMaterializer = require "newmusic/zombies/MusicZombieMaterializer"
local MusicZombieOutcome = require "newmusic/zombies/MusicZombieOutcome"
local MusicZombieSettings = require "newmusic/zombies/MusicZombieSettings"
local ZombieIdentity = require "newmusic/zombies/ZombieIdentity"
local ZombieIdentitySettlement = require "newmusic/zombies/ZombieIdentitySettlement"

local MusicZombieRuntime = {}
MusicZombieRuntime.__index = MusicZombieRuntime

local installed

local function valid(zombie)
    if not zombie then return false end
    if zombie.isReanimatedPlayer and zombie:isReanimatedPlayer() then return false end
    if zombie.isDead and zombie:isDead() then return false end
    return true
end

local function modData(zombie)
    local value = zombie and zombie.getModData and zombie:getModData() or nil
    return type(value) == "table" and value or nil
end

function MusicZombieRuntime.new(dependencies)
    local deps = dependencies or {}
    local runtime = setmetatable({
        events = deps.events or rawget(_G, "Events"),
        loot = deps.loot,
        materializer = deps.materializer or MusicZombieMaterializer.new(deps),
        outcome = deps.outcome or MusicZombieOutcome.resolveQualified,
        prepareOutcome = deps.prepareOutcome or MusicZombieOutcome.prepare,
        qualificationProbability = nil,
        qualificationRate = deps.qualificationRate or MusicZombieSettings.rate,
        resolveSeed = deps.resolveSeed or ZombieIdentity.resolve,
        settings = deps.settings,
        preparedSettings = nil,
    }, MusicZombieRuntime)
    local qualify = deps.qualify or function(zombie, identity)
        local data = modData(zombie)
        local record = data and data.newMusicZombieLoot or nil
        if type(record) == "table" and record.realized == true
            and tostring(record.seed or "") == identity then
            return false
        end
        if runtime.qualificationProbability == nil then
            runtime.qualificationProbability = MusicZombieOutcome.probability(
                runtime.qualificationRate()
            )
        end
        return MusicZombieOutcome.qualifiesProbability(
            identity, runtime.qualificationProbability
        )
    end
    runtime.settlement = ZombieIdentitySettlement.new({
        events = runtime.events,
        identityChecksPerTick = deps.identityChecksPerTick,
        identityLifetimeTicks = deps.identityLifetimeTicks,
        maximumIdentityPending = deps.maximumIdentityPending,
        maximumPerTick = deps.maximumPerTick,
        resolveIdentity = runtime.resolveSeed,
        qualify = qualify,
        settle = function(zombie, identity) runtime:_settle(zombie, identity) end,
        valid = valid,
    })
    return runtime
end

function MusicZombieRuntime:_settings()
    if self.preparedSettings then return self.preparedSettings end
    local settings = self.settings and self.settings()
        or MusicZombieSettings.resolve(self.loot)
    local prepared = self.prepareOutcome(settings)
    if self.settings or not self.loot or self.loot.state then
        self.preparedSettings = prepared
    end
    return prepared
end

function MusicZombieRuntime:_settle(zombie, identity)
    if not valid(zombie) then return true end
    local data = modData(zombie)
    local record = data and data.newMusicZombieLoot or nil
    if type(record) == "table" and record.realized == true
        and tostring(record.seed or "") == identity then
        return true
    end

    local settings = self:_settings()
    local outcome = self.outcome(identity, settings)
    local result, reason = self.materializer:realize(zombie, outcome, settings)
    if not result then return nil, reason end
    if data then
        data.newMusicZombieLoot = {
            realized = true,
            seed = identity,
            deviceFullType = outcome.deviceFullType,
            directFullType = outcome.directFullType,
        }
    end
    return true
end

function MusicZombieRuntime:onZombieCreate(zombie)
    self.settlement:submit(zombie)
end

function MusicZombieRuntime:start()
    return self.settlement:start() and self or nil
end

function MusicZombieRuntime.install(dependencies)
    -- NewMusicMPFix: multiplayer clients must not create zombie loot (see top of file).
    -- Nothing reads the return value except ServerBootstrap storing it, so nil is safe.
    if isClient() then
        dbg("MusicZombieRuntime skipped on MP client (server owns zombie loot)")
        return nil
    end
    if installed then return installed end
    installed = MusicZombieRuntime.new(dependencies)
    return installed:start()
end

return MusicZombieRuntime
