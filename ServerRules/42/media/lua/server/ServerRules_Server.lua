-- ServerRules_Server.lua
-- Server-authoritative side of Server Rules:
--   * reads the rules config (server owner's override copy, else the mod's own copy),
--     fresh on every check so edits apply to the next joining player without a restart
--   * keeps who accepted which rules version in global ModData (saved with the world)
--   * appends every accept / decline / timeout to ServerRules_log.txt
--
-- Where those files live depends on the game version:
--   * 42.22 and older: Zomboid/Lua/
--   * 42.23+ (ModStorage): Zomboid/mod_storage/serverrules/. Reads still fall back to
--     Zomboid/Lua/ when the file isn't in mod_storage yet, so an existing override copy keeps
--     working; the log is always written to mod_storage.
--   * tells the client whether to protect the player while the rules window is open
--     (the protection itself runs on the client, see ServerRules_UI.lua)
--
-- The player identity always comes from the server's own player object, never from the
-- client's args. The client-reported Steam ID string is only written to the log for display.

if isClient() then return end

require "ServerRules_Shared"

local DEBUG = false
local function dbg(msg) if DEBUG then print("[ServerRules:Server] " .. tostring(msg)) end end

local MOD_ID      = "ServerRules"
local CONFIG_NAME = "ServerRules.txt"
local LOG_NAME    = "ServerRules_log.txt"
local RECORD_KEY  = "ServerRules_Accepted"

---------------------------------------------------------
-- Config
---------------------------------------------------------
local function trim(s)
    s = s:gsub("^%s+", "")
    s = s:gsub("%s+$", "")
    return s
end

local INFO_NAME = "ServerInfo.txt"

-- 42.23+ gives each mod its own storage folder (getModStorage). On 42.22 that function
-- doesn't exist and the old global file functions are used instead.
local function modStorage()
    if not getModStorage then return nil end
    local ok, storage = pcall(getModStorage)
    if ok then return storage end
    print("[ServerRules] WARNING: getModStorage() failed (" .. tostring(storage) .. "), using the old file functions")
    return nil
end

local function openOverrideReader(fileName)
    local storage = modStorage()
    if storage then
        local ok, reader = pcall(function() return storage:reader(fileName) end)
        if ok and reader then return reader, "mod_storage/serverrules/" .. fileName .. " (or Zomboid/Lua/ fallback)" end
        return nil, nil
    end
    local ok, reader = pcall(getFileReader, fileName, false)
    if ok and reader then return reader, "Zomboid/Lua/" .. fileName end
    return nil, nil
end

local function openConfigReader(fileName)
    fileName = fileName or CONFIG_NAME
    -- Server owner's override copy wins
    local reader, source = openOverrideReader(fileName)
    if reader then return reader, source end
    local ok
    -- Otherwise the copy shipped in the mod. The path is resolved against the mod folder,
    -- which differs between layouts, so try each.
    for _, path in ipairs({ "media/" .. fileName, "42/media/" .. fileName, "common/media/" .. fileName }) do
        ok, reader = pcall(getModFileReader, MOD_ID, path, false)
        if ok and reader then return reader, path end
    end
    return nil, nil
end

local function toBool(v, default)
    if v == nil then return default end
    v = string.lower(v)
    if v == "true" or v == "yes" or v == "1" then return true end
    if v == "false" or v == "no" or v == "0" then return false end
    return default
end

local function loadConfig()
    local reader, source = openConfigReader()
    if not reader then
        print("[ServerRules] WARNING: no " .. CONFIG_NAME .. " found, nothing will be shown to players")
        return nil
    end

    local keys, welcome, rules, exempt = {}, {}, {}, {}
    local section = nil
    local line = reader:readLine()
    while line ~= nil do
        local t = trim(line)
        if t:sub(1, 1) == "#" then
            -- comment
        elseif t:match("^%[(%w+)%]$") then
            section = string.lower(t:match("^%[(%w+)%]$"))
        elseif section == "welcome" then
            table.insert(welcome, t)
        elseif section == "rules" then
            if t ~= "" then
                table.insert(rules, trim((t:gsub("^[-*]%s*", ""))))
            end
        elseif section == "exempt" then
            -- Steam ID or username, matched case-insensitively
            local entry = trim((t:gsub("^[-*]%s*", "")))
            if entry ~= "" then exempt[string.lower(entry)] = true end
        elseif t ~= "" then
            local k, v = t:match("^([%w_]+)%s*=%s*(.-)$")
            if k then keys[string.lower(k)] = v end
        end
        line = reader:readLine()
    end
    reader:close()

    -- Trim blank lines off both ends of the welcome text, keep blank lines inside as paragraph breaks
    while #welcome > 0 and welcome[1] == "" do table.remove(welcome, 1) end
    while #welcome > 0 and welcome[#welcome] == "" do table.remove(welcome) end

    local cfg = {
        version   = tonumber(keys.version) or 1,
        title     = keys.title,
        banner    = keys.banner,
        timeLimit = math.max(0, math.floor(tonumber(keys.timelimitseconds) or 300)),
        protect   = toBool(keys.protectwhilereading, true),
        welcome   = table.concat(welcome, " <LINE> "),   -- ISRichTextPanel line-break tag
        rules     = rules,
        exempt    = exempt,
    }
    dbg("config from " .. tostring(source) .. ": version=" .. cfg.version .. " rules=" .. #rules)
    return cfg
end

-- ServerInfo.txt -> list of sections for the Info-News view:
--   [Title]      starts a section with a yellow heading
--   [!Title]     starts an alert section with a red heading
--   anything else is that section's text (blank lines kept as paragraph breaks);
--   text before the first [heading] becomes an untitled intro section
-- Re-read on every request, so edits show up the next time someone opens it.
local function loadInfo()
    local reader, source = openConfigReader(INFO_NAME)
    if not reader then return {} end

    local sections, current = {}, nil
    local line = reader:readLine()
    while line ~= nil do
        local t = trim(line)
        if t:sub(1, 1) == "#" then
            -- comment
        elseif t:match("^%[.+%]$") then
            local title = trim(t:sub(2, -2))
            local alert = title:sub(1, 1) == "!"
            if alert then title = trim(title:sub(2)) end
            current = { title = title, alert = alert, lines = {} }
            table.insert(sections, current)
        else
            if not current then
                current = { title = "", alert = false, lines = {} }
                table.insert(sections, current)
            end
            table.insert(current.lines, t)
        end
        line = reader:readLine()
    end
    reader:close()

    -- Trim blank lines off both ends of each section; drop sections left completely empty
    local result = {}
    for _, s in ipairs(sections) do
        while #s.lines > 0 and s.lines[1] == "" do table.remove(s.lines, 1) end
        while #s.lines > 0 and s.lines[#s.lines] == "" do table.remove(s.lines) end
        if s.title ~= "" or #s.lines > 0 then table.insert(result, s) end
    end
    dbg("info from " .. tostring(source) .. ": " .. #result .. " sections")
    return result
end

---------------------------------------------------------
-- Records
---------------------------------------------------------
local function getData()
    local data = ModData.getOrCreate(RECORD_KEY)
    data.players   = data.players or {}
    data.protected = data.protected or {}
    return data
end

-- Steam ID when the server has one, username otherwise (non-Steam servers report 0)
local function getPlayerKey(player)
    local ok, id = pcall(function() return player:getSteamID() end)
    local s = ok and id ~= nil and tostring(id) or ""
    if s ~= "" and s ~= "0" and s ~= "nil" then
        return "steam:" .. s
    end
    return "user:" .. tostring(player:getUsername())
end

-- On the [exempt] list? Checked against the server's own Steam ID and username for this
-- player, never anything the client sends.
local function isExempt(player, cfg)
    if not cfg or not cfg.exempt then return false end
    local ok, id = pcall(function() return player:getSteamID() end)
    local steam = ok and id ~= nil and tostring(id) or ""
    if steam ~= "" and steam ~= "0" and cfg.exempt[steam] then return true end
    local name = string.lower(tostring(player:getUsername() or ""))
    return name ~= "" and cfg.exempt[name] == true
end

local function nowString()
    local ok, s = pcall(function() return os.date("%Y-%m-%d %H:%M:%S") end)
    if ok and type(s) == "string" then return s end
    return "ts:" .. tostring(getTimestamp())
end

local function writeLog(text)
    local ok, writer
    local storage = modStorage()
    if storage then
        ok, writer = pcall(function() return storage:appender(LOG_NAME) end)
    else
        ok, writer = pcall(getFileWriter, LOG_NAME, true, true)
    end
    if not ok or not writer then
        print("[ServerRules] WARNING: could not open " .. LOG_NAME)
        return
    end
    writer:write(nowString() .. "  " .. text .. "\r\n")
    writer:close()
end

local function describe(player, args)
    local steamText = args and type(args.steamId) == "string" and args.steamId ~= "" and args.steamId or "?"
    return tostring(player:getUsername()) .. " (steam " .. steamText .. ")"
end

---------------------------------------------------------
-- Protection while reading
---------------------------------------------------------
-- Protection is entirely client-side now (see ServerRules_UI.lua); the server only tells the
-- client whether it's switched on. An earlier version set god mode + invisible on the server's
-- player object, which was wrong in both directions: the plain setters are permission-gated
-- (a no-op for regular players), and for admins, server-side invisibility stops their movement
-- reaching other players and is saved into the character file.
--
-- This only undoes flags that earlier version set (tracked in data.protected), so nobody is left
-- stuck invisible from it. An admin's own god mode / invisibility is never touched.
local function unprotect(player, key, data)
    if not data.protected[key] then return end
    data.protected[key] = nil
    player:setGodMod(false)
    player:setInvisible(false)
    dbg("cleared old server-side protection for " .. key)
end

---------------------------------------------------------
-- Commands
---------------------------------------------------------
-- previousVersion: the version this player accepted before, when they're being asked again
-- because the rules changed (nil for a brand new player)
local function sendShow(player, cfg, previousVersion)
    sendServerCommand(player, ServerRules.MODULE, ServerRules.CMD_SHOW, {
        version   = cfg.version,
        previousVersion = previousVersion,
        title     = cfg.title,
        banner    = cfg.banner,
        welcome   = cfg.welcome,
        rules     = cfg.rules,
        timeLimit = cfg.timeLimit,
        protect   = cfg.protect,
    })
end

local Commands = {}

Commands[ServerRules.CMD_CHECK] = function(player, args)
    local data = getData()
    local key = getPlayerKey(player)
    local cfg = loadConfig()

    if not cfg or #cfg.rules == 0 then
        unprotect(player, key, data)
        sendServerCommand(player, ServerRules.MODULE, ServerRules.CMD_NONE, {})
        return
    end

    if isExempt(player, cfg) then
        unprotect(player, key, data)
        dbg("check: " .. key .. " is on the exempt list")
        writeLog("EXEMPT    v" .. cfg.version .. "  " .. describe(player, args) .. "  key=" .. key)
        sendServerCommand(player, ServerRules.MODULE, ServerRules.CMD_ACCEPTED, {})
        return
    end

    local rec = data.players[key]
    if rec and tonumber(rec.version) == cfg.version then
        unprotect(player, key, data)   -- clears a leftover from a crash mid-read
        dbg("check: " .. key .. " already accepted v" .. cfg.version)
        sendServerCommand(player, ServerRules.MODULE, ServerRules.CMD_ACCEPTED, {})
        return
    end

    unprotect(player, key, data)
    dbg("check: " .. key .. " must accept v" .. cfg.version)
    sendShow(player, cfg, rec and rec.version or nil)
end

-- Keybind: show the rules again. Already accepted the current version -> a read-only copy (no
-- checkboxes, timer or protection). Not accepted yet -> exactly the same as joining (Check).
Commands[ServerRules.CMD_VIEW] = function(player, args)
    local data = getData()
    local key = getPlayerKey(player)
    local cfg = loadConfig()
    local rec = data.players[key]
    local accepted = cfg ~= nil and rec ~= nil and tonumber(rec.version) == cfg.version
    if cfg and #cfg.rules > 0 and (accepted or isExempt(player, cfg)) then
        sendServerCommand(player, ServerRules.MODULE, ServerRules.CMD_SHOW, {
            version  = cfg.version,
            title    = cfg.title,
            banner   = cfg.banner,
            welcome  = cfg.welcome,
            rules    = cfg.rules,
            readOnly = true,
            hasInfo  = #loadInfo() > 0,   -- only offer the Info-News button when there's something to show
        })
        return
    end
    Commands[ServerRules.CMD_CHECK](player, args)
end

-- Info-News button (only shown in the read-only view)
Commands[ServerRules.CMD_INFO] = function(player, args)
    sendServerCommand(player, ServerRules.MODULE, ServerRules.CMD_INFOSHOW, { sections = loadInfo() })
end

Commands[ServerRules.CMD_ACCEPT] = function(player, args)
    local data = getData()
    local key = getPlayerKey(player)
    local cfg = loadConfig()
    if not cfg or #cfg.rules == 0 then
        unprotect(player, key, data)
        sendServerCommand(player, ServerRules.MODULE, ServerRules.CMD_RECORDED, {})
        return
    end

    -- Rules were edited while they were reading: show them the new ones instead
    if tonumber(args and args.version) ~= cfg.version then
        dbg("accept: " .. key .. " accepted old version " .. tostring(args and args.version) .. ", resending")
        local rec = data.players[key]
        sendShow(player, cfg, rec and rec.version or nil)
        return
    end

    data.players[key] = {
        version  = cfg.version,
        username = tostring(player:getUsername()),
        accepted = nowString(),
    }
    unprotect(player, key, data)
    writeLog("ACCEPTED  v" .. cfg.version .. "  " .. describe(player, args) .. "  key=" .. key)
    sendServerCommand(player, ServerRules.MODULE, ServerRules.CMD_RECORDED, {})
end

Commands[ServerRules.CMD_DECLINE] = function(player, args)
    local data = getData()
    local key = getPlayerKey(player)
    unprotect(player, key, data)
    local reason = (args and args.reason == "timeout") and "TIMED OUT" or "DECLINED "
    writeLog(reason .. "      " .. describe(player, args) .. "  key=" .. key)
end

local function onClientCommand(module, command, player, args)
    if module ~= ServerRules.MODULE then return end
    local fn = Commands[command]
    if fn and player then fn(player, args) end
end

Events.OnClientCommand.Add(onClientCommand)
