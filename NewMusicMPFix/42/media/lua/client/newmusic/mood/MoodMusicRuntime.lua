-- OVERRIDE of New Music's client/newmusic/mood/MoodMusicRuntime.lua  (NewMusicMPFix)
-- Written against Tali's New Music as updated on Steam 2026-12-24.
--
-- Same path on purpose: this file replaces his while NewMusicMPFix is enabled. Remove the
-- mod (or this file) once New Music fixes mood music in multiplayer itself.
--
-- What's different from the original:
--   * Original: every MoodInterval minutes while music is audible it lowered boredom /
--     unhappiness / stress on the CLIENT's copy of the stats. In multiplayer the server
--     owns those values and overwrote them about a second later, so nothing stuck; the
--     halo still showed because the client checked its own short-lived change.
--   * Here: multiplayer clients send a request and the server applies it
--     (NewMusicMPFix_Server.lua). The halo only shows for what the server actually lowered.
--     Single player applies it locally, which was already correct there.
-- Audibility tracking, timer, cleanup and the public interface (install / cleanup /
-- onPlayerDeath / debugSnapshot) behave the same as the original, so New Music's own
-- ClientBootstrap and PlayerDeathCleanup keep working unchanged.

local AudibilityState = require "newmusic/audio/AudibilityState"
local ClientOptions = require "newmusic/options/ClientOptions"
local SandboxSettings = require "newmusic/config/SandboxSettings"
require "NewMusicMPFix_Shared"

local DEBUG = false
local function dbg(msg) if DEBUG then print("[NewMusicMPFix:Client] " .. tostring(msg)) end end

local MoodMusicRuntime = {}

local installed = false
local audible = false
local elapsedMinutes = 0
local ticking = false

-- Debug only: re-read the stats a few seconds after the server's reply, to prove they
-- don't snap back any more.
local VERIFY_DELAY_MS = 3000
local verifyAt = nil

local HALO_KEYS = {
    { field = "boredom",     key = "IGUI_HaloNote_Boredom" },
    { field = "unhappiness", key = "IGUI_HaloNote_Unhappiness" },
    { field = "stress",      key = "IGUI_HaloNote_Stress" },
}

local function localPlayer()
    return getSpecificPlayer(0) or getPlayer()
end

local function canApply(player)
    return player ~= nil and not player:isDead() and not player:isAsleep()
        and player:getStats() ~= nil
end

local function showHalo(player, changed)
    if not changed or not ClientOptions.moodHaloEnabled() or not HaloTextHelper then return end
    local color = HaloTextHelper.getGoodColor()
    for _, entry in ipairs(HALO_KEYS) do
        if changed[entry.field] == true then
            HaloTextHelper.addTextWithArrow(player, getText(entry.key), "[br/]", false, color)
        end
    end
end

local function onVerifyTick()
    if not verifyAt or getTimestampMs() < verifyAt then return end
    verifyAt = nil
    Events.OnTick.Remove(onVerifyTick)
    dbg("3s after server reply: " .. NewMusicMPFix.statLine(localPlayer()))
end

local function requestMood(player)
    if isClient() then
        dbg("interval elapsed, asking server | client sees " .. NewMusicMPFix.statLine(player))
        sendClientCommand(player, NewMusicMPFix.MODULE, NewMusicMPFix.CMD_APPLY, {})
    else
        local changed = NewMusicMPFix.applyMood(player)
        dbg("single player, applied locally | now " .. NewMusicMPFix.statLine(player))
        showHalo(player, changed)
    end
end

local onMinute

local function attach()
    if ticking then return end
    Events.EveryOneMinute.Add(onMinute)
    ticking = true
end

local function detach()
    if not ticking then return end
    Events.EveryOneMinute.Remove(onMinute)
    ticking = false
end

local function reconcile()
    local enabled = SandboxSettings.moodMusicEnabled()
    if not enabled then elapsedMinutes = 0 end
    if audible and enabled then attach() else detach() end
end

onMinute = function()
    if not audible or not SandboxSettings.moodMusicEnabled() then
        reconcile()
        return
    end
    local player = localPlayer()
    if not canApply(player) then return end
    elapsedMinutes = elapsedMinutes + 1
    local interval = SandboxSettings.moodInterval()
    if elapsedMinutes < interval then return end
    elapsedMinutes = elapsedMinutes - interval
    requestMood(player)
end

local function onServerCommand(module, command, args)
    if module ~= NewMusicMPFix.MODULE or command ~= NewMusicMPFix.CMD_APPLIED then return end
    local player = localPlayer()
    if not player then return end
    dbg("server applied boredom=" .. tostring(args and args.boredom)
        .. " unhappiness=" .. tostring(args and args.unhappiness)
        .. " stress=" .. tostring(args and args.stress)
        .. " | client now sees " .. NewMusicMPFix.statLine(player))
    showHalo(player, args)
    if DEBUG and not verifyAt then
        verifyAt = getTimestampMs() + VERIFY_DELAY_MS
        Events.OnTick.Add(onVerifyTick)
    end
end

local function onAudibilityChanged(value)
    audible = value == true
    dbg("audible=" .. tostring(audible))
    reconcile()
end

function MoodMusicRuntime.cleanup()
    audible = false
    elapsedMinutes = 0
    detach()
end

function MoodMusicRuntime.onPlayerDeath()
    audible = false
    elapsedMinutes = 0
    detach()
end

function MoodMusicRuntime.install()
    if installed then return false end
    Events.OnCreatePlayer.Add(function()
        onAudibilityChanged(AudibilityState.get())
    end)
    Events.OnDisconnect.Add(MoodMusicRuntime.cleanup)
    Events.OnMainMenuEnter.Add(MoodMusicRuntime.cleanup)
    Events.OnServerCommand.Add(onServerCommand)
    AudibilityState.subscribe("mood", onAudibilityChanged)
    installed = true
    dbg("installed (NewMusicMPFix override)")
    return true
end

function MoodMusicRuntime.debugSnapshot()
    return {
        audible = audible,
        elapsedMinutes = elapsedMinutes,
        ticking = ticking,
    }
end

return MoodMusicRuntime
