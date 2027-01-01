# New Music MP Fix

A temporary multiplayer hotfix for **Tali's New Music** (Workshop 3739256725).
Last checked against New Music **v2026.12.31.1**.

**To remove it:** take `NewMusicMPFix` off the `Mods=` line. Nothing in the save depends on it.

## What it fixes

**Players' games created their own zombie music loot.** Multiplayer clients load `media/lua/server`
too, and New Music starts its zombie-loot code there without an `isClient()` check. So every player's
game put its own real music items on zombies, separately from the server. That also blocked New Music's
own visual-only items, which are meant for clients and get cleaned up when the zombie dies.

With this mod, that code doesn't start on clients. The server creates the real loot, and New Music's
visual code handles what players see.

The fix is one small file, `42/media/lua/server/NewMusicMPFix_ZombieLoot.lua`. It doesn't replace any
of New Music's files.

## After a New Music update

Check `MusicZombieRuntime.install()` and `ServerBootstrap.lua` in New Music. If either one now checks
`isClient()`, this mod isn't needed any more.

If New Music moves or renames that code, the fix turns itself off and says so in the client's log.

## Debug logging

Set `DEBUG = true` in the Lua file. Log lines start with `[NewMusicMPFix:Client]`.

## Removed

The mood music fix (boredom, unhappiness and stress) was removed on 2026-12-31, because New Music
v2026.12.31.1 now does this on the server itself.
