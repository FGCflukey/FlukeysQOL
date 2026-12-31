-- ServerRules_Banner.lua
-- The banner picture the server owner put on the server. The first time, it's fetched piece by
-- piece and saved in this player's own Zomboid folder; after that the saved copy is used. The
-- file name contains the picture's size and checksum, so a new picture is fetched again.

require "ServerRules_Shared"

local DEBUG = false
local function dbg(msg) if DEBUG then print("[ServerRules:Banner] " .. tostring(msg)) end end

local MAX_SIZE = 300 * 1024
local RETRY_MS = 5000
local MAX_TRIES = 5

local textures = {}        -- id -> texture
local failed = {}          -- id -> true: gave up, don't try again this session
local fetch = nil          -- { file, parts = { ... }, tries, askedAt }

local function fileName(file) return "ServerRules_Banner_" .. file.id .. ".png" end

-- 42.23+ has a storage folder per mod, older versions use Zomboid/Lua/ (same as the server side)
local function openFile(name, forWriting)
    local ok, stream = pcall(function()
        if getModStorage then
            local storage = getModStorage()
            if forWriting then return storage:dataOutput(name) end
            return storage:dataInput(name)
        end
        if forWriting then return getFileOutput(name) end
        return getFileInput(name)
    end)
    return ok and stream or nil
end

local function savedCorrectly(file)
    local input = openFile(fileName(file), false)
    if not input then return false end
    local ok, size = pcall(function() return input:available() end)
    pcall(function() input:close() end)
    return ok and size == file.size
end

local function loadTexture(file)
    local folder = getModStorage and "/mod_storage/serverrules/" or "/Lua/"
    local path = getMyDocumentFolder() .. folder .. fileName(file)
    local ok, tex = pcall(getTexture, path)
    dbg("texture " .. path .. ": " .. tostring(ok and tex))
    return ok and tex or nil
end

local function askNextPart()
    fetch.askedAt = getTimestampMs()
    sendClientCommand(getPlayer(), ServerRules.MODULE, ServerRules.CMD_BANNER, { id = fetch.file.id, part = #fetch.parts + 1 })
end

-- Only the kind of thing our own server code sends: the id becomes part of a file name
local function isValid(file)
    return type(file) == "table" and type(file.id) == "string" and file.id:match("^%d+_%d+$") ~= nil
        and type(file.size) == "number" and file.size > 0 and file.size <= MAX_SIZE
        and type(file.parts) == "number" and file.parts >= 1
end

-- The texture, or nil while it isn't here (yet). Called every frame while the window is open.
function ServerRules.getBannerTexture(file)
    if not isValid(file) or failed[file.id] then return nil end
    if textures[file.id] then return textures[file.id] end

    if fetch and fetch.file.id == file.id then
        if getTimestampMs() - fetch.askedAt > RETRY_MS then
            fetch.tries = fetch.tries + 1
            if fetch.tries > MAX_TRIES then
                failed[file.id] = true
                fetch = nil
                return nil
            end
            askNextPart()
        end
        return nil
    end

    if savedCorrectly(file) then
        textures[file.id] = loadTexture(file)
        if not textures[file.id] then failed[file.id] = true end
        return textures[file.id]
    end
    fetch = { file = file, parts = {}, tries = 0 }
    askNextPart()
    return nil
end

function ServerRules.onBannerPart(args)
    if not fetch or args.id ~= fetch.file.id or args.part ~= #fetch.parts + 1 or type(args.data) ~= "string" then return end
    table.insert(fetch.parts, args.data)
    fetch.tries = 0
    if #fetch.parts < fetch.file.parts then
        askNextPart()
        return
    end

    local file, data = fetch.file, table.concat(fetch.parts)
    fetch = nil
    local output = #data == file.size and openFile(fileName(file), true) or nil
    if output then
        pcall(function() output:writeBytes(data) end)
        pcall(function() output:close() end)
    end
    -- Saved: getBannerTexture picks it up on the next frame. Otherwise go without a banner.
    if not savedCorrectly(file) then failed[file.id] = true end
    dbg("received " .. #data .. " bytes, saved: " .. tostring(not failed[file.id]))
end
