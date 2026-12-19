CCLabelRegistry = CCLabelRegistry or {}

CCLabelRegistry.FACTION_LABELS_KEY = "CCContainerFactionLabels"

local MODULE = "CCLabelRegistry"
local DEFAULT_LABEL_COLOR_HEX = "#FFFFFF"
local DEFAULT_LABEL_BORDER_COLOR_HEX = "#000000"
local DEFAULT_LABEL_BACKGROUND_COLOR_HEX = "#000000"
local DEFAULT_LABEL_ALPHA = 1
local MINIMUM_LABEL_ALPHA = 0.01
local DEFAULT_LABEL_FONT_SCALE = 1
local MINIMUM_LABEL_FONT_SCALE = 0.5
local MAXIMUM_LABEL_FONT_SCALE = 3
local DEFAULT_LABEL_OUTLINE_THICKNESS = 0
local MAXIMUM_LABEL_OUTLINE_THICKNESS = 10
local DEFAULT_LABEL_OUTLINE_ALPHA = 0
local DEFAULT_LABEL_SHADOW_OFFSET = 0
local MAXIMUM_LABEL_SHADOW_OFFSET = 8
local DEFAULT_LABEL_SHADOW_ALPHA = 0
local MINIMUM_LABEL_VERTICAL_OFFSET = -100
local DEFAULT_LABEL_VERTICAL_OFFSET = 0
local MAXIMUM_LABEL_VERTICAL_OFFSET = 100
local MINIMUM_LABEL_HORIZONTAL_OFFSET = -50
local DEFAULT_LABEL_HORIZONTAL_OFFSET = 0
local MAXIMUM_LABEL_HORIZONTAL_OFFSET = 50
local DEFAULT_LABEL_BACKGROUND_ALPHA = 0
local DEFAULT_LABEL_BACKGROUND_PADDING = 0
local MAXIMUM_LABEL_BACKGROUND_PADDING = 16
local DEFAULT_LABEL_BACKGROUND_CORNER_RADIUS = 0
local MAXIMUM_LABEL_BACKGROUND_CORNER_RADIUS = 20
local DEFAULT_LABEL_BACKGROUND_CORNER_STYLE = "round"

local function trimTagText(text)
    return text:gsub("^%s+", ""):gsub("%s+$", "")
end

local function limitValue(value, minValue, maxValue)
    if value < minValue then
        return minValue
    end

    if value > maxValue then
        return maxValue
    end

    return value
end

local function limitUnit(value)
    return limitValue(value, 0, 1)
end

local function limitAlpha(value)
    if value < MINIMUM_LABEL_ALPHA then
        return MINIMUM_LABEL_ALPHA
    end

    if value > 1 then
        return 1
    end

    return value
end

local function limitFontScale(value)
    return limitValue(value, MINIMUM_LABEL_FONT_SCALE, MAXIMUM_LABEL_FONT_SCALE)
end

local function limitOutline(value)
    return limitValue(value, 0, MAXIMUM_LABEL_OUTLINE_THICKNESS)
end

local function limitShadowOffset(value)
    return limitValue(value, 0, MAXIMUM_LABEL_SHADOW_OFFSET)
end

local function limitVerticalOffset(value)
    return limitValue(value, MINIMUM_LABEL_VERTICAL_OFFSET, MAXIMUM_LABEL_VERTICAL_OFFSET)
end

local function limitHorizontalOffset(value)
    return limitValue(value, MINIMUM_LABEL_HORIZONTAL_OFFSET, MAXIMUM_LABEL_HORIZONTAL_OFFSET)
end

local function limitPadding(value)
    return limitValue(value, 0, MAXIMUM_LABEL_BACKGROUND_PADDING)
end

local function limitCornerRadius(value)
    return limitValue(value, 0, MAXIMUM_LABEL_BACKGROUND_CORNER_RADIUS)
end

local function cornerStyle(style)
    if style == "bevel" then
        return "bevel"
    end

    return DEFAULT_LABEL_BACKGROUND_CORNER_STYLE
end

local function parseHexColor(text)
    if type(text) ~= "string" then
        return nil
    end

    local text = trimTagText(text):upper():gsub("^#", "")
    if text:match("^[0-9A-F][0-9A-F][0-9A-F]$") then
        text = text:gsub(".", "%1%1")
    end

    if not text:match("^[0-9A-F][0-9A-F][0-9A-F][0-9A-F][0-9A-F][0-9A-F]$") then
        return nil
    end

    return "#" .. text
end

local function ensureFactionStore(storeData)
    if type(storeData.tags) ~= "table" then
        storeData.tags = {}
    end

    return storeData
end

local function getFactionStore()
    return ensureFactionStore(ModData.getOrCreate(CCLabelRegistry.FACTION_LABELS_KEY))
end

local function getWorldObjectByPosition(x, y, z, index)
    local square = getCell() and getCell():getGridSquare(x, y, z)
    if not square then
        return nil
    end

    local objects = square:getObjects()
    if not objects or index < 0 or index >= objects:size() then
        return nil
    end

    return objects:get(index)
end

local function isPlayerNear(player, worldObject)
    local square = worldObject and worldObject:getSquare()
    if not player or not square then
        return false
    end

    local deltaX = player:getX() - square:getX()
    if deltaX < 0 then
        deltaX = -deltaX
    end

    if deltaX > 2 then
        return false
    end

    local deltaY = player:getY() - square:getY()
    if deltaY < 0 then
        deltaY = -deltaY
    end

    if deltaY > 2 then
        return false
    end

    local deltaZ = player:getZ() - square:getZ()
    if deltaZ < 0 then
        deltaZ = -deltaZ
    end

    return deltaZ <= 1
end

function CCLabelRegistry.getFactionName(playerObj)
    local faction = playerObj and Faction.getPlayerFaction(playerObj) or nil
    return faction and faction:getName() or nil
end

function CCLabelRegistry.getWorldObjectKey(worldObject)
    if not worldObject then
        return nil
    end

    local square = worldObject:getSquare()
    local sprite = worldObject:getSprite()
    local spriteName = sprite and sprite:getName() or nil
    if not square or not spriteName or spriteName == "" then
        return nil
    end

    local renderOffset = tonumber(worldObject:getRenderYOffset()) or 0
    local renderOffsetKey = string.format("%.2f", renderOffset)
    return table.concat({
        tostring(square:getX()),
        tostring(square:getY()),
        tostring(square:getZ()),
        renderOffsetKey,
        spriteName
    }, ".")
end

function CCLabelRegistry.appearance(appearance)
    if type(appearance) ~= "table" then
        return {
            hex = DEFAULT_LABEL_COLOR_HEX,
            borderHex = DEFAULT_LABEL_BORDER_COLOR_HEX,
            backgroundHex = DEFAULT_LABEL_BACKGROUND_COLOR_HEX,
            alpha = DEFAULT_LABEL_ALPHA,
            fontScale = DEFAULT_LABEL_FONT_SCALE,
            outlineThickness = DEFAULT_LABEL_OUTLINE_THICKNESS,
            outlineAlpha = DEFAULT_LABEL_OUTLINE_ALPHA,
            shadowOffset = DEFAULT_LABEL_SHADOW_OFFSET,
            shadowAlpha = DEFAULT_LABEL_SHADOW_ALPHA,
            verticalOffset = DEFAULT_LABEL_VERTICAL_OFFSET,
            horizontalOffset = DEFAULT_LABEL_HORIZONTAL_OFFSET,
            backgroundAlpha = DEFAULT_LABEL_BACKGROUND_ALPHA,
            backgroundPadding = DEFAULT_LABEL_BACKGROUND_PADDING,
            backgroundCornerRadius = DEFAULT_LABEL_BACKGROUND_CORNER_RADIUS,
            backgroundCornerStyle = DEFAULT_LABEL_BACKGROUND_CORNER_STYLE
        }
    end

    return {
        hex = parseHexColor(appearance.hex) or DEFAULT_LABEL_COLOR_HEX,
        borderHex = parseHexColor(appearance.borderHex) or DEFAULT_LABEL_BORDER_COLOR_HEX,
        backgroundHex = parseHexColor(appearance.backgroundHex) or DEFAULT_LABEL_BACKGROUND_COLOR_HEX,
        alpha = limitAlpha(tonumber(appearance.alpha) or DEFAULT_LABEL_ALPHA),
        fontScale = limitFontScale(tonumber(appearance.fontScale) or DEFAULT_LABEL_FONT_SCALE),
        outlineThickness = limitOutline(tonumber(appearance.outlineThickness) or DEFAULT_LABEL_OUTLINE_THICKNESS),
        outlineAlpha = limitUnit(tonumber(appearance.outlineAlpha) or DEFAULT_LABEL_OUTLINE_ALPHA),
        shadowOffset = limitShadowOffset(tonumber(appearance.shadowOffset) or DEFAULT_LABEL_SHADOW_OFFSET),
        shadowAlpha = limitUnit(tonumber(appearance.shadowAlpha) or DEFAULT_LABEL_SHADOW_ALPHA),
        verticalOffset = limitVerticalOffset(tonumber(appearance.verticalOffset) or DEFAULT_LABEL_VERTICAL_OFFSET),
        horizontalOffset = limitHorizontalOffset(tonumber(appearance.horizontalOffset) or DEFAULT_LABEL_HORIZONTAL_OFFSET),
        backgroundAlpha = limitUnit(tonumber(appearance.backgroundAlpha) or DEFAULT_LABEL_BACKGROUND_ALPHA),
        backgroundPadding = limitPadding(tonumber(appearance.backgroundPadding) or DEFAULT_LABEL_BACKGROUND_PADDING),
        backgroundCornerRadius = limitCornerRadius(tonumber(appearance.backgroundCornerRadius) or DEFAULT_LABEL_BACKGROUND_CORNER_RADIUS),
        backgroundCornerStyle = cornerStyle(appearance.backgroundCornerStyle)
    }
end

local function storedEntry(entry)
    if type(entry) ~= "table" then
        return nil
    end

    local tagText = type(entry.tagText) == "string" and trimTagText(entry.tagText) or nil
    if tagText == "" then
        tagText = nil
    end

    return {
        tagText = tagText,
        appearance = CCLabelRegistry.appearance(entry.appearance)
    }
end

local function changePacket(changes)
    if type(changes) ~= "table" then
        return nil
    end

    return {
        setTag = changes.setTag == true,
        tagText = changes.setTag and changes.tagText or nil,
        setAppearance = changes.setAppearance == true,
        appearance = changes.setAppearance and CCLabelRegistry.appearance(changes.appearance) or nil
    }
end

function CCLabelRegistry.applyFactionChangesToStore(storeData, factionName, worldObject, changes)
    if type(storeData) ~= "table" or type(changes) ~= "table" or not factionName or not worldObject then
        return false
    end

    local objectKey = CCLabelRegistry.getWorldObjectKey(worldObject)
    if not objectKey then
        return false
    end

    ensureFactionStore(storeData)
    if type(storeData.tags[factionName]) ~= "table" then
        storeData.tags[factionName] = {}
    end

    local entry = storedEntry(storeData.tags[factionName][objectKey]) or {
        tagText = nil,
        appearance = CCLabelRegistry.appearance(nil)
    }

    if changes.setTag then
        local tagText = type(changes.tagText) == "string" and trimTagText(changes.tagText) or nil
        if tagText and #tagText > 28 then
            tagText = trimTagText(tagText:sub(1, 28))
        end
        if tagText == "" then
            tagText = nil
        end
        entry.tagText = tagText
    end

    if changes.setAppearance then
        entry.appearance = CCLabelRegistry.appearance(changes.appearance)
    end

    if not entry.tagText then
        storeData.tags[factionName][objectKey] = nil
    else
        storeData.tags[factionName][objectKey] = {
            tagText = entry.tagText,
            appearance = entry.appearance
        }
    end

    return true
end

function CCLabelRegistry.applyFactionChangesLocal(playerObj, worldObject, changes)
    local factionName = CCLabelRegistry.getFactionName(playerObj)
    if not factionName then
        return false
    end

    local storeData = getFactionStore()
    if not CCLabelRegistry.applyFactionChangesToStore(storeData, factionName, worldObject, changes) then
        return false
    end

    ModData.add(CCLabelRegistry.FACTION_LABELS_KEY, storeData)
    ModData.transmit(CCLabelRegistry.FACTION_LABELS_KEY)
    return true
end

function CCLabelRegistry.requestFactionApply(playerObj, worldObject, changes)
    if not isClient() or not playerObj or not worldObject then
        return false
    end

    local square = worldObject:getSquare()
    local objectIndex = worldObject:getObjectIndex()
    local serializedChanges = changePacket(changes)
    if not square or objectIndex < 0 or not serializedChanges then
        return false
    end

    sendClientCommand(playerObj, MODULE, "UpdateFactionLabel", {
        x = square:getX(),
        y = square:getY(),
        z = square:getZ(),
        index = objectIndex,
        changes = serializedChanges
    })
    return true
end

if isServer() then
    Events.OnInitGlobalModData.Add(function()
        local storeData = getFactionStore()
        ModData.add(CCLabelRegistry.FACTION_LABELS_KEY, storeData)
        ModData.transmit(CCLabelRegistry.FACTION_LABELS_KEY)
    end)

    Events.OnClientCommand.Add(function(module, command, player, args)
        if module ~= MODULE or command ~= "UpdateFactionLabel" or type(args) ~= "table" or type(args.changes) ~= "table" then
            return
        end

        local worldObject = getWorldObjectByPosition(args.x, args.y, args.z, args.index)
        local factionName = CCLabelRegistry.getFactionName(player)
        if not worldObject or not factionName or not isPlayerNear(player, worldObject) then
            return
        end

        local storeData = getFactionStore()
        if CCLabelRegistry.applyFactionChangesToStore(storeData, factionName, worldObject, args.changes) then
            ModData.add(CCLabelRegistry.FACTION_LABELS_KEY, storeData)
            ModData.transmit(CCLabelRegistry.FACTION_LABELS_KEY)
        end
    end)
end
