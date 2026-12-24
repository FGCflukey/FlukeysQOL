# New Music MP Fix

A temporary hotfix for **Tali's New Music** (Workshop 3739256725) in multiplayer.
Written against the New Music update that Steam installed on **2026-12-24**.

**To remove it:** take `NewMusicMPFix` off the `Mods=` line. Nothing in the save depends on it.

## What it fixes

### 1. Mood music did nothing in multiplayer
While New Music is playing nearby, the mod is meant to lower boredom, unhappiness and stress every
`MoodInterval` in-game minutes. The original code changed only the client's copy of the stats, so the
server's real values overwrote it about a second later. The halo text ("Boredom ↓") still showed,
because the client checked its own short-lived change.

Now the client asks the server, and the server applies the change.
- The amounts and interval come from New Music's own sandbox options, read on the server.
- The server accepts at most one request per player per `MoodInterval`.
- The halo only shows for the stats the server actually lowered.
- Single player behaves the same as before.

### 2. Clients created their own zombie music loot
B42 also loads `media/lua/server` on multiplayer clients, and New Music installs its zombie-loot
runtime there without an `isClient()` check. So every client also rolled each zombie and created
real items on its own copy of it (device in inventory and attached, death drops, zombie modData),
separately from the server. New Music already has a client-only visual runtime for this, which uses
marked, visual-only items and removes them when the zombie dies. The client copy of the server
runtime ran first, so its unmarked items blocked the visual runtime and were never cleaned up on
death.

Now the runtime does nothing on multiplayer clients. The server alone creates the real loot, and
New Music's visual runtime handles what players see.

## Files

| File | What it is |
|---|---|
| `42/media/lua/shared/NewMusicMPFix_Shared.lua` | Our code: applies the mood amounts, command names |
| `42/media/lua/server/NewMusicMPFix_Server.lua` | Our code: server command handler, rate limit |
| `42/media/lua/client/newmusic/mood/MoodMusicRuntime.lua` | **Replaces** New Music's file at the same path |
| `42/media/lua/server/newmusic/zombies/MusicZombieRuntime.lua` | **Replaces** New Music's file at the same path: his code unchanged, plus a guard in `install()` |

The two replacement files hide New Music's own versions while this mod is enabled. **After every
New Music update**, check whether he changed either file or fixed these issues himself:

- If he fixed them, remove this mod.
- If he changed the files but didn't fix the issues, update our copies.

## Debug logging

`DEBUG` is on in the three Lua files that have the flag (shared has none). Log lines start with
`[NewMusicMPFix:Server]` / `[NewMusicMPFix:Client]`. The client also re-reads your stats 3 seconds
after each server reply, to show they stayed down. Set `DEBUG = false` once it's confirmed working.
