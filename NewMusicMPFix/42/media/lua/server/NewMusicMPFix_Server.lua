-- NewMusicMPFix_Server.lua
-- Server side of the mood-music fix. New Music's own code lowered boredom / unhappiness /
-- stress on the client only, so in multiplayer the server's values overwrote it within a
-- second. Now the client asks, and the server applies the change to the real stats.
--
-- The client decides *whether* the player hears New Music (that state only exists on the
-- client), so the server can't verify it. What the server does enforce:
--   * mood music must be enabled in New Music's sandbox options
--   * the amounts always come from the server's own sandbox values, never from the client
--   * at most one application per player per MoodInterval in-game minutes, so a modified
--     client can't call it faster than the server owner allowed

if isClient() then return end

require "NewMusicMPFix_Shared"
local SandboxSettings = require "newmusic/config/SandboxSettings"

local DEBUG = false
local function dbg(msg) if DEBUG then print("[NewMusicMPFix:Server] " .. tostring(msg)) end end

-- username -> world age in in-game minutes at the last accepted application
local lastApplied = {}

-- Client and server count the same in-game minutes, but the request travels over the
-- network, so allow half a minute of slack before calling it "too soon".
local SLACK_MINUTES = 0.5

local function worldMinutes()
    return getGameTime():getWorldAgeHours() * 60
end

local function onApplyMood(player)
    local name = player:getUsername() or "?"
    if not SandboxSettings.moodMusicEnabled() then
        dbg("reject " .. name .. ": MoodMusic disabled in sandbox")
        return
    end

    local now = worldMinutes()
    local interval = SandboxSettings.moodInterval()
    local last = lastApplied[name]
    if last and now - last < interval - SLACK_MINUTES then
        dbg(string.format("reject %s: too soon (%.1f of %d in-game minutes)", name, now - last, interval))
        return
    end

    local before = DEBUG and NewMusicMPFix.statLine(player) or nil
    local changed = NewMusicMPFix.applyMood(player)
    if not changed then
        dbg("reject " .. name .. ": player dead, asleep or has no stats")
        return
    end
    lastApplied[name] = now

    dbg("applied " .. name .. " | before " .. tostring(before)
        .. " | after " .. NewMusicMPFix.statLine(player)
        .. " | changed boredom=" .. tostring(changed.boredom)
        .. " unhappiness=" .. tostring(changed.unhappiness)
        .. " stress=" .. tostring(changed.stress))

    sendServerCommand(player, NewMusicMPFix.MODULE, NewMusicMPFix.CMD_APPLIED, changed)
end

local function onClientCommand(module, command, player, args)
    if module ~= NewMusicMPFix.MODULE or not player then return end
    if command == NewMusicMPFix.CMD_APPLY then onApplyMood(player) end
end

Events.OnClientCommand.Add(onClientCommand)

dbg("loaded")
