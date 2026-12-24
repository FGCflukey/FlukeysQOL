-- NewMusicMPFix_Shared.lua
-- Shared pieces of the New Music multiplayer hotfix (see README.md in the mod folder).
--
-- Applies New Music's own "mood music" sandbox amounts to a player. Runs on whichever side
-- owns the player's stats: the server in multiplayer, the local game in single player.
-- Amounts come straight from New Music's own SandboxSettings module, so the sandbox options
-- the server owner set in New Music still control everything.

local SandboxSettings = require "newmusic/config/SandboxSettings"

NewMusicMPFix = NewMusicMPFix or {}

NewMusicMPFix.MODULE        = "NewMusicMPFix"   -- sendClientCommand / sendServerCommand module
NewMusicMPFix.CMD_APPLY     = "ApplyMood"       -- client -> server: "my interval elapsed while hearing music"
NewMusicMPFix.CMD_APPLIED   = "MoodApplied"     -- server -> client: which stats actually went down

-- Lowers one stat by amount; true only if the value really went down
-- (already at 0 = nothing to reduce = no halo for it).
local function lower(stats, stat, amount)
    if stat == nil or amount <= 0 then return false end
    local before = tonumber(stats:get(stat)) or 0
    if before <= 0 then return false end
    stats:add(stat, -amount)
    local after = tonumber(stats:get(stat)) or before
    return after < before
end

-- Returns a table { boredom = bool, unhappiness = bool, stress = bool } of what changed,
-- or nil if the player/stats aren't usable.
function NewMusicMPFix.applyMood(player)
    if not player or player:isDead() or player:isAsleep() then return nil end
    local stats = player:getStats()
    if not stats or CharacterStat == nil then return nil end

    local changed = {
        boredom     = lower(stats, CharacterStat.BOREDOM, SandboxSettings.moodBoredomReduction()),
        unhappiness = lower(stats, CharacterStat.UNHAPPINESS, SandboxSettings.moodUnhappinessReduction()),
        -- Stress is a 0-1 stat; New Music's sandbox value is a percentage (same /100 as the original).
        stress      = lower(stats, CharacterStat.STRESS, SandboxSettings.moodStressReduction() / 100),
    }
    return changed
end

function NewMusicMPFix.statLine(player)
    local stats = player and player:getStats()
    if not stats then return "no stats" end
    return string.format("boredom=%.2f unhappiness=%.2f stress=%.3f",
        tonumber(stats:get(CharacterStat.BOREDOM)) or -1,
        tonumber(stats:get(CharacterStat.UNHAPPINESS)) or -1,
        tonumber(stats:get(CharacterStat.STRESS)) or -1)
end

return NewMusicMPFix
