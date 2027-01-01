-- NewMusicMPFix_ZombieLoot.lua
-- Stops New Music's zombie-loot code from running on multiplayer clients.
--
-- Multiplayer clients load media/lua/server too, and New Music's ServerBootstrap installs
-- MusicZombieRuntime without an isClient() check. Each client then creates its own real
-- music items on zombies, which blocks New Music's own visual-only items for clients.
--
-- ServerBootstrap only calls install() later, on OnInitGlobalModData, so swapping it here
-- works whichever file loads first. None of New Music's files are replaced.

if not isClient() then return end

local DEBUG = false
local function dbg(msg) if DEBUG then print("[NewMusicMPFix:Client] " .. tostring(msg)) end end

local MusicZombieRuntime = require "newmusic/zombies/MusicZombieRuntime"

if type(MusicZombieRuntime) == "table" and MusicZombieRuntime.install then
    MusicZombieRuntime.install = function()
        dbg("zombie loot skipped on this client (the server creates it)")
        return nil
    end
    dbg("loaded")
else
    print("[NewMusicMPFix:Client] MusicZombieRuntime not found, New Music has changed; the fix is not active")
end
