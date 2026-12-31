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
--   * lets admins edit the rules, info page and settings in-game (F9 > Edit). Saving writes the
--     override copies described above, so the mod's own files are never changed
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

-- Opens a file in the same place the override copies are read from
local function openWriter(fileName, append)
    local storage = modStorage()
    local ok, writer
    if storage then
        ok, writer = pcall(function()
            if append then return storage:appender(fileName) end
            return storage:writer(fileName)
        end)
    else
        ok, writer = pcall(getFileWriter, fileName, true, append)
    end
    if ok and writer then return writer end
    print("[ServerRules] WARNING: could not open " .. fileName .. " for writing")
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

-- Text typed in the in-game editor can start with a character the file format treats specially
-- ("#" comment, "[" section). Those lines are saved with a "\\" in front, dropped again here.
local function unescapeLine(t)
    if t:sub(1, 1) == "\\" then return t:sub(2) end
    return t
end

-- Shown through ISRichTextPanel, which would treat <...> as a formatting command
local function escapeRichText(t)
    t = t:gsub("<", "&lt;")
    t = t:gsub(">", "&gt;")
    return t
end

local function loadConfig()
    local reader, source = openConfigReader()
    if not reader then
        print("[ServerRules] WARNING: no " .. CONFIG_NAME .. " found, nothing will be shown to players")
        return nil
    end

    local keys, welcome, rules, exempt, exemptList = {}, {}, {}, {}, {}
    local section = nil
    local line = reader:readLine()
    while line ~= nil do
        local t = trim(line)
        if t:sub(1, 1) == "#" then
            -- comment
        elseif t:match("^%[(%w+)%]$") then
            section = string.lower(t:match("^%[(%w+)%]$"))
        elseif section == "welcome" then
            table.insert(welcome, unescapeLine(t))
        elseif section == "rules" then
            if t ~= "" then
                table.insert(rules, trim((t:gsub("^[-*]%s*", ""))))
            end
        elseif section == "exempt" then
            -- Steam ID or username, matched case-insensitively
            local entry = trim((t:gsub("^[-*]%s*", "")))
            if entry ~= "" then
                exempt[string.lower(entry)] = true
                table.insert(exemptList, entry)
            end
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

    local welcomeText = {}
    for i, t in ipairs(welcome) do welcomeText[i] = escapeRichText(t) end

    local cfg = {
        version   = tonumber(keys.version) or 1,
        title     = keys.title,
        banner    = keys.banner,
        timeLimit = math.max(0, math.floor(tonumber(keys.timelimitseconds) or 300)),
        protect   = toBool(keys.protectwhilereading, true),
        welcome   = table.concat(welcomeText, " <LINE> "),   -- ISRichTextPanel line-break tag
        welcomeLines = welcome,
        rules     = rules,
        exempt    = exempt,
        exemptList = exemptList,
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
            table.insert(current.lines, unescapeLine(t))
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
-- Banner picture
---------------------------------------------------------
-- A ServerRules_Banner.png next to the override copies is sent to the players by the server, so
-- nobody has to install it. Each player's game asks for it piece by piece the first time and
-- keeps it (see ServerRules_Banner.lua). It wins over the config's "banner" path.
local BANNER_NAME = "ServerRules_Banner.png"
local BANNER_MAX  = 300 * 1024
local BANNER_PART = 16000        -- bytes per message; a string can take twice that on the wire, limit 32767
local PNG_START   = { 137, 80, 78, 71, 13, 10, 26, 10 }

local bannerCache = nil          -- { size, file = { id, size, parts, w, h }, parts = { ... }, status }

local function readBanner(input, size)
    if size > BANNER_MAX then return { size = size, status = "toobig" } end
    local parts, chars, head, sum = {}, {}, {}, 0
    for i = 1, size do
        local b = input:readUnsignedByte()
        if i <= 24 then head[i] = b end
        if i <= #PNG_START and b ~= PNG_START[i] then return { size = size, status = "notpng" } end
        sum = (sum * 31 + b) % 16777213
        chars[#chars + 1] = string.char(b)
        if #chars == BANNER_PART or i == size then
            parts[#parts + 1] = table.concat(chars)
            chars = {}
        end
    end
    if size < 24 then return { size = size, status = "notpng" } end
    -- Width and height are always bytes 17-24 of a PNG
    local w = ((head[17] * 256 + head[18]) * 256 + head[19]) * 256 + head[20]
    local h = ((head[21] * 256 + head[22]) * 256 + head[23]) * 256 + head[24]
    if w < 1 or h < 1 then return { size = size, status = "notpng" } end
    local id = string.format("%d_%d", size, sum)
    return { size = size, status = "ok", parts = parts, file = { id = id, size = size, parts = #parts, w = w, h = h } }
end

-- Checked on every use, but only read again when the file's size has changed
local function loadBanner()
    local storage = modStorage()
    local ok, input = pcall(function()
        if storage then return storage:dataInput(BANNER_NAME) end
        return getFileInput(BANNER_NAME)
    end)
    if not ok or not input then
        bannerCache = nil
        return { status = "none" }
    end
    local read, result = pcall(function()
        local size = input:available()
        if bannerCache and bannerCache.size == size then return bannerCache end
        return readBanner(input, size)
    end)
    pcall(function() input:close() end)
    if not read then
        print("[ServerRules] WARNING: could not read " .. BANNER_NAME .. ": " .. tostring(result))
        return { status = "none" }
    end
    if result ~= bannerCache and result.status ~= "ok" then
        print("[ServerRules] WARNING: " .. BANNER_NAME .. " not used, it must be a PNG of at most 300 KB (" .. result.status .. ")")
    end
    bannerCache = result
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
    local writer = openWriter(LOG_NAME, true)
    if not writer then return end
    writer:write(nowString() .. "  " .. text .. "\r\n")
    writer:close()
end

local function describe(player, args)
    local steamText = args and type(args.steamId) == "string" and args.steamId ~= "" and args.steamId or "?"
    return tostring(player:getUsername()) .. " (steam " .. steamText .. ")"
end

---------------------------------------------------------
-- In-game editor
---------------------------------------------------------
-- Same permission vanilla asks for to change the server's options. Always checked here on the
-- server's own player object; the client only hides the button.
local function canEdit(player)
    local ok, allowed = pcall(function()
        local role = player:getRole()
        return role ~= nil and role:hasCapability(Capability.ChangeAndReloadServerOptions)
    end)
    return ok and allowed == true
end

local MAX_LINES     = 1000
local MAX_LINE_LEN  = 4000
local MIN_TIMELIMIT = 30     -- seconds; anything shorter (except 0 = off) would kick people before they can read

local function cleanLine(v)
    if type(v) ~= "string" then return nil end
    v = trim((v:gsub("[\r\n]", " ")))
    if #v > MAX_LINE_LEN then return nil end
    return v
end

-- A list of lines from the client -> cleaned list, or nil if it isn't one / is too long.
-- dropBlank: one entry per line (rules, exempt list), so blank lines and a leading "-" go
local function cleanLines(list, dropBlank)
    if type(list) ~= "table" then return nil end
    local result = {}
    local i = 1
    while list[i] ~= nil do
        local t = cleanLine(list[i])
        if not t or i > MAX_LINES then return nil end
        if dropBlank then t = trim((t:gsub("^[-*]%s*", ""))) end
        if not dropBlank or t ~= "" then table.insert(result, t) end
        i = i + 1
    end
    return result
end

local function escapeLine(t, pattern)
    if t:match(pattern) then return "\\" .. t end
    return t
end

local function rulesFileLines(d)
    local out = {
        "# Server Rules config, written by the in-game editor (F9 > Edit).",
        "# You can also edit it by hand: lines starting with # are ignored, and raising the",
        "# version asks every player to accept the rules again on their next join.",
        "",
        "version = " .. tostring(d.version),
        "title = " .. d.title,
        "banner = " .. d.banner,
        "timeLimitSeconds = " .. tostring(d.timeLimit),
        "protectWhileReading = " .. tostring(d.protect),
        "",
        "[exempt]",
    }
    for _, t in ipairs(d.exempt) do table.insert(out, "- " .. t) end
    table.insert(out, "")
    table.insert(out, "[welcome]")
    for _, t in ipairs(d.welcome) do table.insert(out, escapeLine(t, "^[#%[\\]")) end
    table.insert(out, "")
    table.insert(out, "[rules]")
    for _, t in ipairs(d.rules) do table.insert(out, "- " .. t) end
    return out
end

local function infoFileLines(info)
    local out = {
        "# Server Info & News, written by the in-game editor (F9 > Edit).",
        "# [Heading] = yellow heading, [!Heading] = red heading, > text = highlighted line.",
        "",
    }
    for _, t in ipairs(info) do table.insert(out, escapeLine(t, "^[#\\]")) end
    return out
end

local function writeLines(fileName, lines)
    local writer = openWriter(fileName, false)
    if not writer then return false end
    local ok = pcall(function() writer:write(table.concat(lines, "\r\n") .. "\r\n") end)
    writer:close()
    return ok
end

-- Every line of the override copy exactly as it is in the file, nil if there is none
local function readOverrideLines(fileName)
    local reader = openOverrideReader(fileName)
    if not reader then return nil end
    local lines = {}
    local line = reader:readLine()
    while line ~= nil do
        table.insert(lines, line)
        line = reader:readLine()
    end
    reader:close()
    return lines
end

-- Replaces an override copy, keeping the previous one as <name>_backup.txt, and reads it back
-- to be sure it's really on disk.
local function replaceFile(fileName, lines)
    local old = readOverrideLines(fileName)
    if old and not writeLines((fileName:gsub("%.txt$", "_backup.txt")), old) then return false end
    if not writeLines(fileName, lines) then return false end
    local now = readOverrideLines(fileName)
    if not now or #now ~= #lines then return false end
    for i = 1, #lines do
        if now[i] ~= lines[i] then return false end
    end
    return true
end

-- The info page as editable lines: comments left out, blank lines trimmed off both ends
local function loadInfoLines()
    local reader = openConfigReader(INFO_NAME)
    if not reader then return {} end
    local lines = {}
    local line = reader:readLine()
    while line ~= nil do
        local t = trim(line)
        if t:sub(1, 1) ~= "#" then table.insert(lines, unescapeLine(t)) end
        line = reader:readLine()
    end
    reader:close()
    while #lines > 0 and lines[1] == "" do table.remove(lines, 1) end
    while #lines > 0 and lines[#lines] == "" do table.remove(lines) end
    return lines
end

local function sendEditData(player, cfg)
    cfg = cfg or {}
    sendServerCommand(player, ServerRules.MODULE, ServerRules.CMD_EDITDATA, {
        title     = cfg.title or "",
        banner    = cfg.banner or "",
        timeLimit = cfg.timeLimit or 300,
        protect   = cfg.protect ~= false,
        welcome   = cfg.welcomeLines or {},
        rules     = cfg.rules or {},
        exempt    = cfg.exemptList or {},
        info      = loadInfoLines(),
        bannerStatus = loadBanner().status,
    })
end

-- Next version up, in steps of 0.01 (1.32 -> 1.33)
local function nextVersion(version)
    return (math.floor(version * 100 + 0.5) + 1) / 100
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
        bannerFile = loadBanner().file,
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
        -- canSetup: tells an admin on a fresh server how to write the rules
        sendServerCommand(player, ServerRules.MODULE, ServerRules.CMD_NONE, { canSetup = canEdit(player) })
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
    if (not cfg or #cfg.rules == 0) and canEdit(player) then   -- nothing set up yet: straight to the editor
        sendEditData(player, cfg)
        return
    end
    local accepted = cfg ~= nil and rec ~= nil and tonumber(rec.version) == cfg.version
    if cfg and #cfg.rules > 0 and (accepted or isExempt(player, cfg)) then
        sendServerCommand(player, ServerRules.MODULE, ServerRules.CMD_SHOW, {
            version  = cfg.version,
            title    = cfg.title,
            banner   = cfg.banner,
            bannerFile = loadBanner().file,
            welcome  = cfg.welcome,
            rules    = cfg.rules,
            readOnly = true,
            canEdit  = canEdit(player),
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

Commands[ServerRules.CMD_BANNER] = function(player, args)
    local banner = loadBanner()
    local part = tonumber(args and args.part)
    if not banner.file or not part or args.id ~= banner.file.id or not banner.parts[part] then return end
    sendServerCommand(player, ServerRules.MODULE, ServerRules.CMD_BANNERPART,
        { id = banner.file.id, part = part, data = banner.parts[part] })
end

-- Edit button (admins only)
Commands[ServerRules.CMD_EDIT] = function(player, args)
    if not canEdit(player) then return end
    sendEditData(player, loadConfig())
end

Commands[ServerRules.CMD_SAVE] = function(player, args)
    local function answer(reason)
        sendServerCommand(player, ServerRules.MODULE, ServerRules.CMD_SAVED, { ok = reason == nil, reason = reason })
    end
    if not canEdit(player) then
        writeLog("REFUSED   edit by " .. describe(player, args) .. " (not an admin)")
        return answer("permission")
    end

    args = args or {}
    local timeLimit = math.floor(tonumber(args.timeLimit) or 0)
    if timeLimit <= 0 then timeLimit = 0 else timeLimit = math.max(MIN_TIMELIMIT, timeLimit) end
    local d = {
        title     = cleanLine(args.title),
        banner    = cleanLine(args.banner),
        timeLimit = timeLimit,
        protect   = args.protect == true,
        welcome   = cleanLines(args.welcome),
        rules     = cleanLines(args.rules, true),
        exempt    = cleanLines(args.exempt, true),
    }
    local info = cleanLines(args.info)
    if not (d.title and d.banner and d.welcome and d.rules and d.exempt and info) then return answer("toolong") end

    local old = loadConfig()
    d.version = old and old.version or 1
    if args.askAgain == true then d.version = nextVersion(d.version) end

    if not replaceFile(CONFIG_NAME, rulesFileLines(d)) or not replaceFile(INFO_NAME, infoFileLines(info)) then
        writeLog("FAILED    saving an edit by " .. describe(player, args))
        return answer("write")
    end
    writeLog("EDITED    v" .. d.version .. "  " .. describe(player, args))
    answer(nil)

    if #d.rules > 0 then
        -- Whoever wrote the rules has read them, so they aren't asked to accept their own change
        getData().players[getPlayerKey(player)] = {
            version  = d.version,
            username = tostring(player:getUsername()),
            accepted = nowString(),
        }
        Commands[ServerRules.CMD_VIEW](player, args)   -- show the result
    end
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
