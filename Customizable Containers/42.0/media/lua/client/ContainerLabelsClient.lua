require "ISUI/ISTextEntryBox"
require "ISUI/ISButton"
require "ISUI/ISComboBox"
require "ISUI/ISScrollingListBox"
require "ISUI/ISModalDialog"
require "ISUI/UserPanel/ISUserPanelUI"

ContainerLabelsOverlay = ISPanel:derive("ContainerLabelsOverlay")
ContainerLabelEditorDialog = ISPanel:derive("ContainerLabelEditorDialog")
ContainerLabelPresetDialog = ISPanel:derive("ContainerLabelPresetDialog")
ContainerLabelPresetSaveDialog = ISPanel:derive("ContainerLabelPresetSaveDialog")
ContainerLabelPresetRenameDialog = ISPanel:derive("ContainerLabelPresetRenameDialog")
local labelRegistry = {}
local trackedLabelKeys = {}
local trackedLabelSquareKeys = {}
local copiedLabelData = nil
local DEFAULT_LABEL_COLOR_HEX = "#FFFFFF"
local DEFAULT_LABEL_BORDER_COLOR_HEX = "#000000"
local DEFAULT_LABEL_BACKGROUND_COLOR_HEX = "#000000"
local DEFAULT_LABEL_ALPHA = 1
local DEFAULT_LABEL_FONT_SCALE = 1
local DEFAULT_LABEL_OUTLINE_THICKNESS = 0
local DEFAULT_LABEL_OUTLINE_ALPHA = 0
local DEFAULT_LABEL_SHADOW_OFFSET = 0
local DEFAULT_LABEL_SHADOW_ALPHA = 0
local DEFAULT_LABEL_VERTICAL_OFFSET = 0
local DEFAULT_LABEL_HORIZONTAL_OFFSET = 0
local DEFAULT_LABEL_BACKGROUND_ALPHA = 0
local DEFAULT_LABEL_BACKGROUND_PADDING = 0
local DEFAULT_LABEL_BACKGROUND_CORNER_RADIUS = 0
local DEFAULT_LABEL_BACKGROUND_CORNER_STYLE = "round"
local COLOR_PICKER_PADDING = 12
local MAX_FADE_SPEED = 20
local LabelStyle = {}
local LabelPresets = {}
local getCurrentFactionName
local FONT_HGT_SMALL = getTextManager():getFontHeight(UIFont.Small)
local UI_BORDER_SPACING = 10
local BUTTON_HGT = FONT_HGT_SMALL + 6

local function trimText(text)
    return text:gsub("^%s+", ""):gsub("%s+$", "")
end

local function presetKey(presetName)
    if type(presetName) ~= "string" then
        return nil
    end

    local text = trimText(presetName)

    if text == "" then
        return nil
    end

    return string.lower(text), text
end

local function limitUnit(value)
    if value < 0 then
        return 0
    end

    if value > 1 then
        return 1
    end

    return value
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

local function limitAlpha(value)
    if value < 0.01 then
        return 0.01
    end

    if value > 1 then
        return 1
    end

    return value
end

local function limitFontScale(value)
    return limitValue(value, 0.5, 3)
end

local function limitOutline(value)
    return limitValue(value, 0, 10)
end

local function limitShadowOffset(value)
    return limitValue(value, 0, 8)
end

local function limitVerticalOffset(value)
    return limitValue(value, -100, 100)
end

local function limitHorizontalOffset(value)
    return limitValue(value, -50, 50)
end

local function limitPadding(value)
    return limitValue(value, 0, 16)
end

local function limitCornerRadius(value)
    return limitValue(value, 0, 20)
end

local function cornerStyle(style)
    if style == "round" then
        return "round"
    end

    if style == "bevel" then
        return "bevel"
    end

    return DEFAULT_LABEL_BACKGROUND_CORNER_STYLE
end

local function roundToStep(value, minValue, step)
    if not step or step <= 0 then
        return value
    end

    return minValue + math.floor(((value - minValue) / step) + 0.5) * step
end

local function rgbToHexComponent(value)
    return string.format("%02X", math.floor(limitUnit(value) * 255 + 0.5))
end

local function rgbToHex(r, g, b)
    return "#" .. rgbToHexComponent(r) .. rgbToHexComponent(g) .. rgbToHexComponent(b)
end

local function parseHexColor(text)
    if type(text) ~= "string" then
        return nil
    end

    local text = trimText(text):upper():gsub("^#", "")

    if text:match("^[0-9A-F][0-9A-F][0-9A-F]$") then
        text = text:gsub(".", "%1%1")
    end

    if not text:match("^[0-9A-F][0-9A-F][0-9A-F][0-9A-F][0-9A-F][0-9A-F]$") then
        return nil
    end

    local r = tonumber(text:sub(1, 2), 16) / 255
    local g = tonumber(text:sub(3, 4), 16) / 255
    local b = tonumber(text:sub(5, 6), 16) / 255
    return "#" .. text, { r = r, g = g, b = b }
end

function LabelStyle.clone(style)
    if not style then
        return nil
    end

    local copy = {}
    for _, key in ipairs({
        "hex",
        "borderHex",
        "backgroundHex",
        "alpha",
        "fontScale",
        "outlineThickness",
        "outlineAlpha",
        "shadowOffset",
        "shadowAlpha",
        "verticalOffset",
        "horizontalOffset",
        "backgroundAlpha",
        "backgroundPadding",
        "backgroundCornerRadius",
        "backgroundCornerStyle"
    }) do
        copy[key] = style[key]
    end

    if style.color then
        copy.color = { r = style.color.r, g = style.color.g, b = style.color.b }
    end

    if style.borderColor then
        copy.borderColor = { r = style.borderColor.r, g = style.borderColor.g, b = style.borderColor.b }
    end

    if style.backgroundColor then
        copy.backgroundColor = { r = style.backgroundColor.r, g = style.backgroundColor.g, b = style.backgroundColor.b }
    end

    return copy
end

function LabelStyle.normalize(style)
    local normalized = LabelStyle.clone(style) or {}
    local textHex, textColor = parseHexColor(normalized.hex)
    local borderHex, borderColor = parseHexColor(normalized.borderHex)
    local backgroundHex, backgroundColor = parseHexColor(normalized.backgroundHex)
    normalized.hex = textHex or DEFAULT_LABEL_COLOR_HEX
    normalized.borderHex = borderHex or DEFAULT_LABEL_BORDER_COLOR_HEX
    normalized.backgroundHex = backgroundHex or DEFAULT_LABEL_BACKGROUND_COLOR_HEX
    normalized.color = textColor or select(2, parseHexColor(DEFAULT_LABEL_COLOR_HEX))
    normalized.borderColor = borderColor or select(2, parseHexColor(DEFAULT_LABEL_BORDER_COLOR_HEX))
    normalized.backgroundColor = backgroundColor or select(2, parseHexColor(DEFAULT_LABEL_BACKGROUND_COLOR_HEX))
    normalized.alpha = limitAlpha(tonumber(normalized.alpha) or DEFAULT_LABEL_ALPHA)
    normalized.fontScale = limitFontScale(tonumber(normalized.fontScale) or DEFAULT_LABEL_FONT_SCALE)
    normalized.outlineThickness = limitOutline(tonumber(normalized.outlineThickness) or DEFAULT_LABEL_OUTLINE_THICKNESS)
    normalized.outlineAlpha = limitUnit(tonumber(normalized.outlineAlpha) or DEFAULT_LABEL_OUTLINE_ALPHA)
    normalized.shadowOffset = limitShadowOffset(tonumber(normalized.shadowOffset) or DEFAULT_LABEL_SHADOW_OFFSET)
    normalized.shadowAlpha = limitUnit(tonumber(normalized.shadowAlpha) or DEFAULT_LABEL_SHADOW_ALPHA)
    normalized.verticalOffset = limitVerticalOffset(tonumber(normalized.verticalOffset) or DEFAULT_LABEL_VERTICAL_OFFSET)
    normalized.horizontalOffset = limitHorizontalOffset(tonumber(normalized.horizontalOffset) or DEFAULT_LABEL_HORIZONTAL_OFFSET)
    normalized.backgroundAlpha = limitUnit(tonumber(normalized.backgroundAlpha) or DEFAULT_LABEL_BACKGROUND_ALPHA)
    normalized.backgroundPadding = limitPadding(tonumber(normalized.backgroundPadding) or DEFAULT_LABEL_BACKGROUND_PADDING)
    normalized.backgroundCornerRadius = limitCornerRadius(tonumber(normalized.backgroundCornerRadius) or DEFAULT_LABEL_BACKGROUND_CORNER_RADIUS)
    normalized.backgroundCornerStyle = cornerStyle(normalized.backgroundCornerStyle)
    return normalized
end

local function isNormalizedLabelAppearance(appearance)
    return type(appearance) == "table"
        and type(appearance.color) == "table"
        and type(appearance.borderColor) == "table"
        and type(appearance.backgroundColor) == "table"
        and type(appearance.alpha) == "number"
        and type(appearance.fontScale) == "number"
        and type(appearance.outlineThickness) == "number"
        and type(appearance.outlineAlpha) == "number"
        and type(appearance.shadowOffset) == "number"
        and type(appearance.shadowAlpha) == "number"
        and type(appearance.verticalOffset) == "number"
        and type(appearance.horizontalOffset) == "number"
        and type(appearance.backgroundAlpha) == "number"
        and type(appearance.backgroundPadding) == "number"
        and type(appearance.backgroundCornerRadius) == "number"
        and type(appearance.hex) == "string"
        and type(appearance.borderHex) == "string"
        and type(appearance.backgroundHex) == "string"
end

function LabelPresets.data(presetData)
    if type(presetData) ~= "table" then
        return nil
    end

    if presetData.appearance or presetData.tagText ~= nil then
        local tagText = type(presetData.tagText) == "string" and trimText(presetData.tagText) or nil
        if tagText == "" then
            tagText = nil
        end

        return {
            tagText = tagText,
            appearance = LabelStyle.normalize(presetData.appearance)
        }
    end

    return {
        tagText = nil,
        appearance = LabelStyle.normalize(presetData)
    }
end

function LabelPresets.getStore(playerObj)
    local modData = playerObj and playerObj:getModData()
    if not modData then
        return nil
    end

    if type(modData["CCLabelPresets"]) ~= "table" then
        modData["CCLabelPresets"] = {}
    end

    return modData["CCLabelPresets"]
end

function LabelPresets.listNames(playerObj)
    local store = LabelPresets.getStore(playerObj) or {}
    local names = {}

    for presetName in pairs(store) do
        table.insert(names, presetName)
    end

    table.sort(names, function(a, b)
        return string.lower(a) < string.lower(b)
    end)

    return names
end

function LabelPresets.findName(playerObj, presetName)
    local store = LabelPresets.getStore(playerObj)
    local key = presetKey(presetName)

    if not store or not key then
        return nil
    end

    for existingName in pairs(store) do
        if presetKey(existingName) == key then
            return existingName
        end
    end

    return nil
end

function LabelPresets.get(playerObj, presetName)
    local store = LabelPresets.getStore(playerObj)
    local existingName = LabelPresets.findName(playerObj, presetName)

    if not store or not existingName then
        return nil
    end

    local presetData = LabelPresets.data(store[existingName])
    if not presetData then
        return nil
    end

    return {
        tagText = presetData.tagText,
        appearance = LabelStyle.clone(presetData.appearance)
    }
end

function LabelPresets.save(playerObj, presetName, presetData)
    local store = LabelPresets.getStore(playerObj)
    local _, name = presetKey(presetName)
    local existingName = LabelPresets.findName(playerObj, name)
    local targetName = existingName or name
    local data = LabelPresets.data(presetData)

    if not store or not targetName or not data then
        return false
    end

    store[targetName] = data

    if playerObj then
        playerObj:transmitModData()
    end

    return targetName
end

function LabelPresets.delete(playerObj, presetName)
    local store = LabelPresets.getStore(playerObj)
    local existingName = LabelPresets.findName(playerObj, presetName)

    if not store or not existingName or store[existingName] == nil then
        return false
    end

    store[existingName] = nil

    if playerObj then
        playerObj:transmitModData()
    end

    return true
end

local function labelVisibility(visibility)
    if visibility == "faction" then
        return "faction"
    end

    return "personal"
end

local function labelDisplayMode(displayMode)
    if displayMode == "personal" then
        return "personal"
    end

    if displayMode == "faction" then
        return "faction"
    end

    if displayMode == "off" then
        return "off"
    end

    return "auto"
end

local function getPlayerLabelState(playerObj)
    local modData = playerObj and playerObj:getModData()
    if not modData then
        return nil
    end

    return modData
end

local function setPlayerState(playerObj, key, value, shouldTransmit)
    local state = getPlayerLabelState(playerObj)
    if not state then
        return false
    end

    state[key] = value

    if shouldTransmit and playerObj then
        playerObj:transmitModData()
    end

    return true
end

local function getCurrentLabelVisibility(playerObj)
    local state = getPlayerLabelState(playerObj)
    return labelVisibility(state and state["CCLabelVisibility"])
end

local function defaultLabelVisibility(playerObj)
    local visibility = getCurrentLabelVisibility(playerObj)
    if visibility == "faction" and not getCurrentFactionName(playerObj) then
        return "personal"
    end

    return visibility
end

local function setLabelVisibility(playerObj, visibility)
    return setPlayerState(playerObj, "CCLabelVisibility", labelVisibility(visibility), false)
end

local function getCurrentLabelDisplayMode(playerObj)
    local state = getPlayerLabelState(playerObj)
    return labelDisplayMode(state and state["CCLabelDisplayMode"])
end

local function setLabelDisplayMode(playerObj, displayMode, shouldTransmit)
    return setPlayerState(playerObj, "CCLabelDisplayMode", labelDisplayMode(displayMode), shouldTransmit == true)
end

function ContainerLabelsOverlay.getDisplayMode(playerObj)
    return getCurrentLabelDisplayMode(playerObj or getPlayer())
end

function ContainerLabelsOverlay.setDisplayMode(playerObj, displayMode)
    return setLabelDisplayMode(playerObj or getPlayer(), displayMode, true)
end

function ContainerLabelsOverlay.getDisplayModeOptions()
    return {
        { text = "Auto", data = "auto" },
        { text = "Personal Only", data = "personal" },
        { text = "Faction Only", data = "faction" },
        { text = "Off", data = "off" }
    }
end

local originalUserPanelCreate = ISUserPanelUI.create
local originalUserPanelRender = ISUserPanelUI.render

function ISUserPanelUI:onContainerLabelsModeChanged(comboBox)
    local displayMode = comboBox:getOptionData(comboBox.selected)
    ContainerLabelsOverlay.setDisplayMode(self.player, displayMode)
end

function ISUserPanelUI.create(self)
    originalUserPanelCreate(self)

    local labelY = self.serverOptionBtn.y
    local comboY = labelY + FONT_HGT_SMALL + 2
    local shiftY = FONT_HGT_SMALL + 2 + BUTTON_HGT + UI_BORDER_SPACING

    self.serverOptionBtn:setY(self.serverOptionBtn.y + shiftY)
    self.showConnectionInfo:setY(self.showConnectionInfo.y + shiftY)
    self.showServerInfo:setY(self.showServerInfo.y + shiftY)
    self.cancel:setY(self.cancel.y + shiftY)
    self:setHeight(self.cancel.y + BUTTON_HGT + UI_BORDER_SPACING + 1)

    self.containerLabelsModeLabelX = self.factionBtn.x
    self.containerLabelsModeLabelY = labelY

    self.containerLabelsModeCombo = ISComboBox:new(self.factionBtn.x, comboY, self.serverOptionBtn.width, BUTTON_HGT, self, ISUserPanelUI.onContainerLabelsModeChanged)
    self.containerLabelsModeCombo:initialise()
    self.containerLabelsModeCombo:instantiate()
    self.containerLabelsModeCombo.onChange = ISUserPanelUI.onContainerLabelsModeChanged
    self.containerLabelsModeCombo.target = self

    for _, option in ipairs(ContainerLabelsOverlay.getDisplayModeOptions()) do
        self.containerLabelsModeCombo:addOptionWithData(option.text, option.data)
    end

    self.containerLabelsModeCombo:selectData(ContainerLabelsOverlay.getDisplayMode(self.player))
    self:addChild(self.containerLabelsModeCombo)
end

function ISUserPanelUI.render(self)
    originalUserPanelRender(self)
    self:drawText("Container Labels", self.containerLabelsModeLabelX, self.containerLabelsModeLabelY, 1, 1, 1, 1, UIFont.Small)
end

local function getPersonalLabelBucket(playerObj)
    local state = getPlayerLabelState(playerObj)
    if not state then
        return nil
    end

    if type(state["CCContainerPersonalLabels"]) ~= "table" then
        state["CCContainerPersonalLabels"] = {}
    end

    return state["CCContainerPersonalLabels"]
end

local function getFactionLabelStore()
    local store = ModData.getOrCreate(CCLabelRegistry.FACTION_LABELS_KEY)
    if type(store.tags) ~= "table" then
        store.tags = {}
    end
    return store
end

getCurrentFactionName = function(playerObj)
    return CCLabelRegistry.getFactionName(playerObj)
end

local function getWorldObjectLabelKey(worldObject)
    return CCLabelRegistry.getWorldObjectKey(worldObject)
end

local function storedLabelData(labelData)
    if type(labelData) ~= "table" then
        return nil
    end

    local tagText = type(labelData.tagText) == "string" and labelData.tagText or nil
    if tagText and (tagText:find("^%s") or tagText:find("%s$")) then
        tagText = trimText(tagText)
        labelData.tagText = tagText
    end

    if tagText == "" then
        tagText = nil
    end

    if not tagText then
        return nil
    end

    if not isNormalizedLabelAppearance(labelData.appearance) then
        labelData.appearance = LabelStyle.normalize(labelData.appearance)
    end

    return labelData
end

local function copyLabelData(labelData)
    local data = storedLabelData(labelData)
    if not data then
        return nil
    end

    return {
        tagText = data.tagText,
        appearance = LabelStyle.clone(data.appearance)
    }
end

local function getPersonalLabelData(worldObject, playerObj)
    local objectKey = getWorldObjectLabelKey(worldObject)
    local bucket = getPersonalLabelBucket(playerObj)
    if not objectKey or not bucket then
        return nil
    end

    return storedLabelData(bucket[objectKey])
end

local function getFactionLabelData(worldObject, playerObj)
    local objectKey = getWorldObjectLabelKey(worldObject)
    local factionName = getCurrentFactionName(playerObj)
    if not objectKey or not factionName then
        return nil
    end

    local store = getFactionLabelStore()
    local factionBucket = type(store.tags) == "table" and store.tags[factionName] or nil
    if type(factionBucket) ~= "table" then
        return nil
    end

    return storedLabelData(factionBucket[objectKey])
end

local function getLabelDataForVisibility(worldObject, playerObj, visibility)
    visibility = labelVisibility(visibility)

    if visibility == "faction" then
        return getFactionLabelData(worldObject, playerObj)
    end

    return getPersonalLabelData(worldObject, playerObj)
end

local getVisibleLabelDataForDisplayMode

local function getVisibleLabelData(worldObject, playerObj)
    return getVisibleLabelDataForDisplayMode(worldObject, playerObj, getCurrentLabelDisplayMode(playerObj))
end

getVisibleLabelDataForDisplayMode = function(worldObject, playerObj, displayMode)
    displayMode = labelDisplayMode(displayMode)

    if displayMode == "off" then
        return nil
    end

    if displayMode == "personal" then
        return getPersonalLabelData(worldObject, playerObj)
    end

    if displayMode == "faction" then
        return getFactionLabelData(worldObject, playerObj)
    end

    return getPersonalLabelData(worldObject, playerObj) or getFactionLabelData(worldObject, playerObj)
end

local function resolveLabelActionVisibility(worldObject, playerObj, requireExisting)
    local personalLabelData = getPersonalLabelData(worldObject, playerObj)
    local factionLabelData = getFactionLabelData(worldObject, playerObj)
    local displayMode = getCurrentLabelDisplayMode(playerObj)

    if displayMode == "personal" and personalLabelData then
        return "personal"
    end

    if displayMode == "faction" and factionLabelData then
        return "faction"
    end

    if displayMode == "auto" then
        if personalLabelData then
            return "personal"
        end
        if factionLabelData then
            return "faction"
        end
    end

    if requireExisting then
        if personalLabelData then
            return "personal"
        end
        if factionLabelData then
            return "faction"
        end
    end

    return defaultLabelVisibility(playerObj)
end

local function applyPersonalLabelChanges(playerObj, worldObject, changes)
    local objectKey = getWorldObjectLabelKey(worldObject)
    local bucket = getPersonalLabelBucket(playerObj)
    if not objectKey or not bucket or type(changes) ~= "table" then
        return false
    end

    local entry = storedLabelData(bucket[objectKey]) or {
        tagText = nil,
        appearance = LabelStyle.normalize(nil)
    }

    if changes.setTag then
        local tagText = type(changes.tagText) == "string" and trimText(changes.tagText) or nil
        if tagText and #tagText > 28 then
            tagText = trimText(tagText:sub(1, 28))
        end
        if tagText == "" then
            tagText = nil
        end
        entry.tagText = tagText
    end

    if changes.setAppearance then
        entry.appearance = LabelStyle.normalize(changes.appearance)
    end

    if not entry.tagText then
        bucket[objectKey] = nil
    else
        bucket[objectKey] = {
            tagText = entry.tagText,
            appearance = LabelStyle.normalize(entry.appearance)
        }
    end

    if playerObj then
        playerObj:transmitModData()
    end

    return true
end

local function hsvToRgb(h, s, v)
    h = h - math.floor(h)
    s = limitUnit(s)
    v = limitUnit(v)

    if s <= 0 then
        return { r = v, g = v, b = v }
    end

    local scaledHue = h * 6
    local sector = math.floor(scaledHue)
    local fraction = scaledHue - sector
    local p = v * (1 - s)
    local q = v * (1 - s * fraction)
    local t = v * (1 - s * (1 - fraction))
    sector = sector % 6

    if sector == 0 then
        return { r = v, g = t, b = p }
    elseif sector == 1 then
        return { r = q, g = v, b = p }
    elseif sector == 2 then
        return { r = p, g = v, b = t }
    elseif sector == 3 then
        return { r = p, g = q, b = v }
    elseif sector == 4 then
        return { r = t, g = p, b = v }
    end

    return { r = v, g = p, b = q }
end

local function rgbToHsv(r, g, b)
    local cMax = math.max(r, g, b)
    local cMin = math.min(r, g, b)
    local delta = cMax - cMin
    local hue = 0

    if delta ~= 0 then
        if cMax == r then
            hue = ((g - b) / delta) % 6
        elseif cMax == g then
            hue = ((b - r) / delta) + 2
        else
            hue = ((r - g) / delta) + 4
        end

        hue = hue / 6
    end

    local saturation = cMax == 0 and 0 or delta / cMax
    return hue, saturation, cMax
end

local function isTaggableWorldObject(worldObject)
    return worldObject
        and worldObject:getSquare()
        and worldObject:getContainerCount() > 0
end

local function copyAppearance(appearance)
    return LabelStyle.clone(appearance)
end

local function getTrackedLabelSquareKey(x, y, z)
    return table.concat({ tostring(x), tostring(y), tostring(z) }, ".")
end

local function getTrackedLabelSquareKeyFromObjectKey(objectKey)
    if type(objectKey) ~= "string" then
        return nil
    end

    local x, y, z = objectKey:match("^([^%.]+)%.([^%.]+)%.([^%.]+)%.")
    if not x or not y or not z then
        return nil
    end

    return getTrackedLabelSquareKey(x, y, z)
end

local function setTrackedLabelKey(objectKey)
    trackedLabelKeys[objectKey] = true

    local squareKey = getTrackedLabelSquareKeyFromObjectKey(objectKey)
    if squareKey then
        trackedLabelSquareKeys[squareKey] = true
    end
end

local function hasTrackedLabelForSquareKey(squareKey)
    for objectKey in pairs(trackedLabelKeys) do
        if getTrackedLabelSquareKeyFromObjectKey(objectKey) == squareKey then
            return true
        end
    end

    return false
end

local function rebuildTrackedLabelKeys()
    trackedLabelKeys = {}
    trackedLabelSquareKeys = {}

    for playerIndex = 0, getNumActivePlayers() - 1 do
        local playerObj = getSpecificPlayer(playerIndex)
        local bucket = getPersonalLabelBucket(playerObj)

        if bucket then
            for objectKey, labelData in pairs(bucket) do
                if storedLabelData(labelData) then
                    setTrackedLabelKey(objectKey)
                end
            end
        end
    end

    local factionStore = getFactionLabelStore()
    if type(factionStore.tags) == "table" then
        for _, factionBucket in pairs(factionStore.tags) do
            if type(factionBucket) == "table" then
                for objectKey, labelData in pairs(factionBucket) do
                    if storedLabelData(labelData) then
                        setTrackedLabelKey(objectKey)
                    end
                end
            end
        end
    end
end

local function hasTrackedLabelForWorldObject(worldObject)
    local objectKey = getWorldObjectLabelKey(worldObject)
    return objectKey and trackedLabelKeys[objectKey] == true or false
end

local function refreshTrackedLabelKeyForWorldObject(worldObject)
    local objectKey = getWorldObjectLabelKey(worldObject)
    if not objectKey then
        return
    end

    local squareKey = getTrackedLabelSquareKeyFromObjectKey(objectKey)
    trackedLabelKeys[objectKey] = nil

    for playerIndex = 0, getNumActivePlayers() - 1 do
        local playerObj = getSpecificPlayer(playerIndex)
        local bucket = getPersonalLabelBucket(playerObj)

        if bucket and storedLabelData(bucket[objectKey]) then
            setTrackedLabelKey(objectKey)
            return
        end
    end

    local factionStore = getFactionLabelStore()
    if type(factionStore.tags) == "table" then
        for _, factionBucket in pairs(factionStore.tags) do
            if type(factionBucket) == "table" and storedLabelData(factionBucket[objectKey]) then
                setTrackedLabelKey(objectKey)
                return
            end
        end
    end

    if squareKey then
        trackedLabelSquareKeys[squareKey] = hasTrackedLabelForSquareKey(squareKey) or nil
    end
end

local function registerWorldObject(worldObject)
    if isTaggableWorldObject(worldObject) and hasTrackedLabelForWorldObject(worldObject) then
        labelRegistry[worldObject] = true
        return
    end

    labelRegistry[worldObject] = nil

    if ContainerLabelsOverlay.instance and ContainerLabelsOverlay.instance.visibilityState then
        ContainerLabelsOverlay.instance.visibilityState[worldObject] = nil
    end
end

local function registerLoadedSquare(square)
    if not square then
        return
    end

    local squareKey = getTrackedLabelSquareKey(square:getX(), square:getY(), square:getZ())
    if not trackedLabelSquareKeys[squareKey] then
        return
    end

    local objects = square:getObjects()
    if not objects then
        return
    end

    for objectIndex = 0, objects:size() - 1 do
        registerWorldObject(objects:get(objectIndex))
    end
end

local function applyLabelChanges(playerObj, worldObject, changes, visibility)
    if not worldObject or type(changes) ~= "table" then
        return false
    end

    visibility = labelVisibility(visibility or defaultLabelVisibility(playerObj))

    if visibility == "faction" then
        if isClient() then
            return CCLabelRegistry.requestFactionApply(playerObj, worldObject, changes)
        end

        local success = CCLabelRegistry.applyFactionChangesLocal(playerObj, worldObject, changes)
        if success then
            refreshTrackedLabelKeyForWorldObject(worldObject)
            registerWorldObject(worldObject)
        end
        return success
    end

    local success = applyPersonalLabelChanges(playerObj, worldObject, changes)
    if success then
        refreshTrackedLabelKeyForWorldObject(worldObject)
        registerWorldObject(worldObject)
    end
    return success
end

local function rebuildLoadedObjectRegistry()
    local cell = getCell()

    if not cell then
        return
    end

    rebuildTrackedLabelKeys()
    labelRegistry = {}

    if ContainerLabelsOverlay.instance then
        ContainerLabelsOverlay.instance.visibilityState = {}
    end

    for playerIndex = 0, getNumActivePlayers() - 1 do
        local playerObj = getSpecificPlayer(playerIndex)

        if playerObj then
            local chunkMap = cell:getChunkMap(playerObj:getPlayerNum())

            if chunkMap and not chunkMap.ignore then
                for z = -32, 31 do
                    for y = chunkMap:getWorldYMinTiles(), chunkMap:getWorldYMaxTiles() do
                        for x = chunkMap:getWorldXMinTiles(), chunkMap:getWorldXMaxTiles() do
                            local square = cell:getGridSquare(x, y, z)

                            if square then
                                registerLoadedSquare(square)
                            end
                        end
                    end
                end
            end
        end
    end
end

local function collectFactionLabelKeys(store, keys)
    if type(store) ~= "table" or type(store.tags) ~= "table" then
        return
    end

    for _, factionBucket in pairs(store.tags) do
        if type(factionBucket) == "table" then
            for objectKey in pairs(factionBucket) do
                if type(objectKey) == "string" then
                    keys[objectKey] = true
                end
            end
        end
    end
end

local function refreshFactionLabelRegistry(affectedObjectKeys, updatedStore)
    collectFactionLabelKeys(updatedStore, affectedObjectKeys)

    rebuildTrackedLabelKeys()

    local registeredObjects = {}
    for worldObject in pairs(labelRegistry) do
        table.insert(registeredObjects, worldObject)
    end

    for _, worldObject in ipairs(registeredObjects) do
        local objectKey = getWorldObjectLabelKey(worldObject)
        if objectKey and affectedObjectKeys[objectKey] then
            registerWorldObject(worldObject)
        end
    end

    local cell = getCell()
    if not cell then
        return
    end

    local visitedSquares = {}
    for objectKey in pairs(affectedObjectKeys) do
        local x, y, z = objectKey:match("^([^%.]+)%.([^%.]+)%.([^%.]+)%.")
        x = tonumber(x)
        y = tonumber(y)
        z = tonumber(z)

        if x and y and z then
            local squareKey = getTrackedLabelSquareKey(x, y, z)
            if not visitedSquares[squareKey] then
                visitedSquares[squareKey] = true
                registerLoadedSquare(cell:getGridSquare(x, y, z))
            end
        end
    end
end

local function getContextWorldObject(worldobjects)
    local visitedSquares = {}
    local fallbackObject

    local function getPreferredWorldObject(candidate)
        if not isTaggableWorldObject(candidate) then
            return
        end

        if not fallbackObject then
            fallbackObject = candidate
        end

        if CCTieredStorage
            and CCTieredStorage.canUpgradeWorldObject
            and CCTieredStorage.canUpgradeWorldObject(candidate) then
            return candidate
        end
    end

    for _, worldObject in ipairs(worldobjects) do
        local preferred = getPreferredWorldObject(worldObject)
        if preferred then
            return preferred
        end

        local square = worldObject and worldObject:getSquare()

        if square and not visitedSquares[square] then
            visitedSquares[square] = true

            local objects = square:getObjects()

            for objectIndex = 0, objects:size() - 1 do
                local squareObject = objects:get(objectIndex)
                local preferred = getPreferredWorldObject(squareObject)
                if preferred then
                    return preferred
                end
            end
        end
    end

    return fallbackObject
end

local function containerOptionsMenu(context, worldObject)
    local containerOptions = context:addOption("Container Options", worldObject, nil)
    local subMenu = ISContextMenu:getNew(context)
    context:addSubMenu(containerOptions, subMenu)
    return containerOptions, subMenu
end

local function isPointInRect(x, y, rectX, rectY, rectW, rectH)
    return x >= rectX and y >= rectY and x < rectX + rectW and y < rectY + rectH
end

local function getScaledTextMetrics(text, font, zoom)
    local textManager = getTextManager()
    return textManager:MeasureStringX(font, text) * zoom, textManager:getFontHeight(font) * zoom
end

local function getHoveredWorldObject()
    return UIManager.getLastPicked()
end

local function getHoveredContainerWorldObject()
    local hoveredObject = getHoveredWorldObject()

    if isTaggableWorldObject(hoveredObject) then
        return hoveredObject
    end
end

local function isHoveredContainer(worldObject, hoveredObject)
    if not worldObject or not hoveredObject then
        return false
    end

    return worldObject == hoveredObject
end

local function getContainerDistanceSq(playerObj, square)
    local deltaX = square:getX() + 0.5 - playerObj:getX()
    local deltaY = square:getY() + 0.5 - playerObj:getY()
    local deltaZ = square:getZ() - playerObj:getZ()
    return deltaX * deltaX + deltaY * deltaY + deltaZ * deltaZ
end

local function isSquareVisibleToPlayer(square, playerIndex)
    if not square then
        return false
    end

    if square.getCanSee then
        return square:getCanSee(playerIndex)
    end

    if square.isCanSee then
        return square:isCanSee(playerIndex)
    end

    return true
end

local function shouldShowLabelForVisibilityMode(visibilityMode, worldObject, square, playerObj, playerIndex, hoveredObject, labelDistanceSquared)
    if visibilityMode == "hover" then
        return isHoveredContainer(worldObject, hoveredObject)
    end

    if visibilityMode == "range_based" then
        return not labelDistanceSquared
            or getContainerDistanceSq(playerObj, square) <= labelDistanceSquared
    end

    if visibilityMode == "line_of_sight_hover" then
        return isSquareVisibleToPlayer(square, playerIndex)
            or isHoveredContainer(worldObject, hoveredObject)
    end

    return isSquareVisibleToPlayer(square, playerIndex)
end

local function drawBeveledRect(element, x, y, width, height, radius, alpha, r, g, b)
    local bevel = math.floor(limitValue(radius or 0, 0, math.min(width, height) / 2) + 0.5)

    if bevel <= 0 then
        element:drawRect(x, y, width, height, alpha, r, g, b)
        return
    end

    element:drawRect(x + bevel, y, width - bevel * 2, height, alpha, r, g, b)
    element:drawRect(x, y + bevel, bevel, height - bevel * 2, alpha, r, g, b)
    element:drawRect(x + width - bevel, y + bevel, bevel, height - bevel * 2, alpha, r, g, b)

    for row = 0, bevel - 1 do
        local inset = bevel - row
        local rowWidth = width - inset * 2

        if rowWidth > 0 then
            element:drawRect(x + inset, y + row, rowWidth, 1, alpha, r, g, b)
            element:drawRect(x + inset, y + height - row - 1, rowWidth, 1, alpha, r, g, b)
        end
    end
end

local function drawRoundedRect(element, x, y, width, height, radius, alpha, r, g, b)
    local cornerRadius = math.floor(limitValue(radius or 0, 0, math.min(width, height) / 2) + 0.5)

    if cornerRadius <= 0 then
        element:drawRect(x, y, width, height, alpha, r, g, b)
        return
    end

    local middleHeight = height - cornerRadius * 2

    if middleHeight > 0 then
        element:drawRect(x, y + cornerRadius, width, middleHeight, alpha, r, g, b)
    end

    for row = 0, cornerRadius - 1 do
        local dy = cornerRadius - row - 0.5
        local inset = math.floor(cornerRadius - math.sqrt(math.max(0, cornerRadius * cornerRadius - dy * dy)) + 0.5)
        local rowWidth = width - inset * 2

        if rowWidth > 0 then
            element:drawRect(x + inset, y + row, rowWidth, 1, alpha, r, g, b)
            element:drawRect(x + inset, y + height - row - 1, rowWidth, 1, alpha, r, g, b)
        end
    end
end

local function drawBackgroundRect(element, x, y, width, height, appearance, alpha)
    if cornerStyle(appearance.backgroundCornerStyle) == "round" then
        drawRoundedRect(
            element,
            x,
            y,
            width,
            height,
            appearance.backgroundCornerRadius,
            alpha,
            appearance.backgroundColor.r,
            appearance.backgroundColor.g,
            appearance.backgroundColor.b
        )
        return
    end

    drawBeveledRect(
        element,
        x,
        y,
        width,
        height,
        appearance.backgroundCornerRadius,
        alpha,
        appearance.backgroundColor.r,
        appearance.backgroundColor.g,
        appearance.backgroundColor.b
    )
end

local function drawStyledCenteredText(element, text, centerX, topY, font, appearance, fontScale, alphaMultiplier)
    local scale = fontScale or appearance.fontScale
    local textWidth, textHeight = getScaledTextMetrics(text, font, scale)
    local textX = centerX - textWidth / 2
    local textAlpha = appearance.alpha * (alphaMultiplier or 1)

    if appearance.backgroundAlpha > 0 then
        local padding = appearance.backgroundPadding
        drawBackgroundRect(
            element,
            textX - padding,
            topY - padding,
            textWidth + padding * 2,
            textHeight + padding * 2,
            appearance,
            textAlpha * appearance.backgroundAlpha
        )
    end

    if appearance.outlineThickness > 0 and appearance.outlineAlpha > 0 then
        local radius = appearance.outlineThickness
        local maxOffset = math.ceil(radius)
        local sampleStep = 0.5

        for offsetY = -maxOffset, maxOffset, sampleStep do
            for offsetX = -maxOffset, maxOffset, sampleStep do
                if offsetX ~= 0 or offsetY ~= 0 then
                    local distance = math.sqrt(offsetX * offsetX + offsetY * offsetY)

                    if distance <= radius then
                        local weight = 1 - math.max(0, distance - 0.5) / math.max(radius, 0.5)
                        element:drawTextZoomed(
                            text,
                            textX + offsetX,
                            topY + offsetY,
                            scale,
                            appearance.borderColor.r,
                            appearance.borderColor.g,
                            appearance.borderColor.b,
                            textAlpha * appearance.outlineAlpha * weight,
                            font
                        )
                    end
                end
            end
        end
    end

    if appearance.shadowOffset > 0 and appearance.shadowAlpha > 0 then
        element:drawTextZoomed(
            text,
            textX + appearance.shadowOffset,
            topY + appearance.shadowOffset,
            scale,
            0,
            0,
            0,
            textAlpha * appearance.shadowAlpha,
            font
        )
    end

    element:drawTextZoomed(
        text,
        textX,
        topY,
        scale,
        appearance.color.r,
        appearance.color.g,
        appearance.color.b,
        textAlpha,
        font
    )

    return textWidth, textHeight
end

local function getWorldLabelScale(appearance, consistentLabelSize, consistentSizeWithZoom, zoomScale)
    local scale = appearance.fontScale * consistentLabelSize

    if consistentSizeWithZoom and zoomScale and zoomScale > 0 then
        scale = scale / zoomScale
    end

    return math.max(0.05, scale)
end

function ContainerLabelEditorDialog:initialise()
    ISPanel.initialise(self)
    self:createChildren()
    self:setActiveColorTarget("text")
    self:loadVisibilityState(self.currentVisibility)
    self:syncHexEntry(true)
    self:onLabelEntryChanged(self.entry)
end

function ContainerLabelEditorDialog:getColorTargetLabel(target)
    if target == "border" then
        return "Border"
    elseif target == "background" then
        return "Background"
    end

    return "Text"
end

function ContainerLabelEditorDialog:getColorTargetState(target)
    if target == "border" then
        return self.currentBorderHex, self.currentBorderColor
    elseif target == "background" then
        return self.currentBackgroundHex, self.currentBackgroundColor
    end

    return self.currentTextHex, self.currentTextColor
end

function ContainerLabelEditorDialog:setColorTargetState(target, hex, color)
    if target == "border" then
        self.currentBorderHex = hex
        self.currentBorderColor = color
    elseif target == "background" then
        self.currentBackgroundHex = hex
        self.currentBackgroundColor = color
    else
        self.currentTextHex = hex
        self.currentTextColor = color
    end
end

function ContainerLabelEditorDialog:updateColorTabButtons()
    if not self.colorTabButtons then
        return
    end

    for target, button in pairs(self.colorTabButtons) do
        local isActive = target == self.activeColorTarget
        button.backgroundColor = isActive and { r = 0.22, g = 0.22, b = 0.22, a = 1 } or { r = 0.1, g = 0.1, b = 0.1, a = 0.9 }
        button.backgroundColorMouseOver = isActive and { r = 0.28, g = 0.28, b = 0.28, a = 1 } or { r = 0.18, g = 0.18, b = 0.18, a = 1 }
        button.borderColor = isActive and { r = 1, g = 1, b = 1, a = 0.9 } or { r = 0.5, g = 0.5, b = 0.5, a = 0.8 }
    end
end

function ContainerLabelEditorDialog:setActiveColorTarget(target)
    self.activeColorTarget = target or "text"
    self.currentHex, self.currentColor = self:getColorTargetState(self.activeColorTarget)
    self.hue, self.saturation, self.value = rgbToHsv(self.currentColor.r, self.currentColor.g, self.currentColor.b)
    self:updateColorTabButtons()
    self:syncHexEntry(true)
end

function ContainerLabelEditorDialog:createChildren()
    local buttonWidth = 90
    local savePresetButtonWidth = 100
    local tabWidth = 66
    local tabX = self.tabX

    self.colorTabButtons = {}

    for _, target in ipairs({ "text", "border", "background" }) do
        local button = ISButton:new(tabX, self.tabY, tabWidth, self.tabHeight, self:getColorTargetLabel(target), self, ContainerLabelEditorDialog.onColorTabButtonClick)
        button.internal = target
        button:initialise()
        button:instantiate()
        self:addChild(button)
        self.colorTabButtons[target] = button
        tabX = tabX + tabWidth - 1
    end

    self.hexEntry = ISTextEntryBox:new(self.currentHex, self.hexEntryX, self.hexEntryY, 160, self.entryHeight)
    self.hexEntry:initialise()
    self.hexEntry:instantiate()
    self.hexEntry:setMaxTextLength(7)
    self.hexEntry:setForceUpperCase(true)
    self.hexEntry:setPlaceholderText("#RRGGBB")
    self.hexEntry.onTextChangeFunction = ContainerLabelEditorDialog.onHexEntryTextChanged
    self.hexEntry.target = self
    self:addChild(self.hexEntry)

    self.cornerStyleCombo = ISComboBox:new(self.cornerStyleX, self.cornerStyleY, self.cornerStyleWidth, self.entryHeight, self, ContainerLabelEditorDialog.onCornerStyleComboChanged)
    self.cornerStyleCombo:initialise()
    self.cornerStyleCombo:instantiate()
    self.cornerStyleCombo:addOptionWithData("Round", "round")
    self.cornerStyleCombo:addOptionWithData("Bevel", "bevel")
    self.cornerStyleCombo:selectData(self.currentBackgroundCornerStyle)
    self.cornerStyleCombo.onChange = ContainerLabelEditorDialog.onCornerStyleComboChanged
    self.cornerStyleCombo.target = self
    self:addChild(self.cornerStyleCombo)

    self.entry = ISTextEntryBox:new(self.defaultEntryText, self.textEntryX, self.textEntryY, self.textEntryWidth, self.textEntryHeight)
    self.entry.font = UIFont.Medium
    self.entry:initialise()
    self.entry:instantiate()
    self.entry:setMaxTextLength(28)
    self.entry:setPlaceholderText("Container label")
    self.entry.onTextChangeFunction = ContainerLabelEditorDialog.onLabelEntryTextChanged
    self.entry.target = self
    self:addChild(self.entry)

    self.visibilityCombo = ISComboBox:new(self.previewX, self.textEntryY, self.previewWidth, self.textEntryHeight, self, ContainerLabelEditorDialog.onVisibilityComboChanged)
    self.visibilityCombo:initialise()
    self.visibilityCombo:instantiate()
    self.visibilityCombo:addOptionWithData("Personal", "personal")
    if self.hasFactionVisibility then
        self.visibilityCombo:addOptionWithData("Faction", "faction")
    end
    self.visibilityCombo:selectData(self.currentVisibility)
    self.visibilityCombo.onChange = ContainerLabelEditorDialog.onVisibilityComboChanged
    self.visibilityCombo.target = self
    self:addChild(self.visibilityCombo)

    self.savePresetButton = ISButton:new(COLOR_PICKER_PADDING, self.buttonY, savePresetButtonWidth, self.buttonHeight, "Save Preset", self, ContainerLabelEditorDialog.onButtonClick)
    self.savePresetButton.internal = "SAVE_AS_PRESET"
    self.savePresetButton:initialise()
    self.savePresetButton:instantiate()
    self:addChild(self.savePresetButton)

    self.presetsButton = ISButton:new(COLOR_PICKER_PADDING + savePresetButtonWidth + 8, self.buttonY, buttonWidth, self.buttonHeight, "Presets", self, ContainerLabelEditorDialog.onButtonClick)
    self.presetsButton.internal = "PRESETS"
    self.presetsButton:initialise()
    self.presetsButton:instantiate()
    self:addChild(self.presetsButton)

    self.okButton = ISButton:new(self.width - COLOR_PICKER_PADDING - buttonWidth * 2 - 8, self.buttonY, buttonWidth, self.buttonHeight, "OK", self, ContainerLabelEditorDialog.onButtonClick)
    self.okButton.internal = "OK"
    self.okButton:initialise()
    self.okButton:instantiate()
    self.okButton:enableAcceptColor()
    self:addChild(self.okButton)

    self.cancelButton = ISButton:new(self.width - COLOR_PICKER_PADDING - buttonWidth, self.buttonY, buttonWidth, self.buttonHeight, "Cancel", self, ContainerLabelEditorDialog.onButtonClick)
    self.cancelButton.internal = "CANCEL"
    self.cancelButton:initialise()
    self.cancelButton:instantiate()
    self.cancelButton:enableCancelColor()
    self:addChild(self.cancelButton)

    self:updateTitleForCurrentVisibility()
end

function ContainerLabelEditorDialog:onButtonClick(button)
    if button.internal == "SAVE_AS_PRESET" then
        local tagText = trimText(self.entry:getText())

        if tagText == "" then
            self.entry:setValid(false)
            return
        end

        if self.entry:getInternalText():len() > 28 then
            HaloTextHelper.addBadText(self.playerObj, getText("IGUI_PlayerText_ItemNameTooLong", 28))
            self.entry:setValid(false)
            return
        end

        self:openSavePreset()
        return
    end

    if button.internal == "PRESETS" then
        self:openPresets()
        return
    end

    if button.internal == "OK" then
        self:captureCurrentVisibilityData()

        local currentData = self:getVisibilityData(self.currentVisibility)
        local tagText = currentData and currentData.tagText or ""

        if self.entry:getInternalText():len() > 28 then
            HaloTextHelper.addBadText(self.playerObj, getText("IGUI_PlayerText_ItemNameTooLong", 28))
            self.entry:setValid(false)
            return
        end

        if tagText == "" then
            applyLabelChanges(self.playerObj, self.worldObject, {
                setTag = true,
                tagText = nil,
                setAppearance = true,
                appearance = nil
            }, self.currentVisibility)
        else
            applyLabelChanges(self.playerObj, self.worldObject, {
                setTag = true,
                tagText = tagText,
                setAppearance = true,
                appearance = currentData.appearance
            }, self.currentVisibility)
        end
    end

    self:close()
end

function ContainerLabelEditorDialog:onColorTabClick(button)
    self:setActiveColorTarget(button.internal)
end

function ContainerLabelEditorDialog:onMouseDown(x, y)
    if isPointInRect(x, y, self.fieldX, self.fieldY, self.fieldSize, self.fieldSize) then
        self.dragMode = "field"
        self:updateFromFieldPosition(x, y)
        return true
    end

    if isPointInRect(x, y, self.hueX, self.hueY, self.hueWidth, self.fieldSize) then
        self.dragMode = "hue"
        self:updateFromHuePosition(y)
        return true
    end

    for _, slider in ipairs(self.sliderList) do
        if isPointInRect(x, y, slider.x, slider.y, slider.width, slider.height) then
            self.dragMode = "slider"
            self.dragSlider = slider
            self:updateSliderFromX(slider, x)
            return true
        end
    end

    if y <= self.titleBarHeight then
        self.moving = true
        self:bringToTop()
    end

    return true
end

function ContainerLabelEditorDialog:onMouseMove(dx, dy)
    if self.dragMode == "field" then
        self:updateFromFieldPosition(self:getMouseX() + dx, self:getMouseY() + dy)
    elseif self.dragMode == "hue" then
        self:updateFromHuePosition(self:getMouseY() + dy)
    elseif self.dragMode == "slider" and self.dragSlider then
        self:updateSliderFromX(self.dragSlider, self:getMouseX() + dx)
    elseif self.moving then
        self:setX(self.x + dx)
        self:setY(self.y + dy)
        self:bringToTop()
    end
end

function ContainerLabelEditorDialog:onMouseMoveOutside(dx, dy)
    self:onMouseMove(dx, dy)
end

function ContainerLabelEditorDialog:onMouseUp(x, y)
    self.dragMode = nil
    self.dragSlider = nil
    self.moving = false
    return true
end

function ContainerLabelEditorDialog:onMouseUpOutside(x, y)
    return self:onMouseUp(x, y)
end

function ContainerLabelEditorDialog:updateFromFieldPosition(x, y)
    self.saturation = limitUnit((x - self.fieldX) / math.max(1, self.fieldSize - 1))
    self.value = 1 - limitUnit((y - self.fieldY) / math.max(1, self.fieldSize - 1))
    self:updateColorFromHSV(true)
end

function ContainerLabelEditorDialog:updateFromHuePosition(y)
    self.hue = limitUnit((y - self.hueY) / math.max(1, self.fieldSize - 1))
    self:updateColorFromHSV(true)
end

function ContainerLabelEditorDialog:updateColorFromHSV(syncHexEntry)
    self.currentColor = hsvToRgb(self.hue, self.saturation, self.value)
    self.currentHex = rgbToHex(self.currentColor.r, self.currentColor.g, self.currentColor.b)
    self:setColorTargetState(self.activeColorTarget, self.currentHex, self.currentColor)

    if syncHexEntry then
        self:syncHexEntry(true)
    end
end

function ContainerLabelEditorDialog:addSlider(label, valueKey, x, y, width, minValue, maxValue, step, limitValueFn, formatValue, style)
    local slider = {
        label = label,
        valueKey = valueKey,
        x = x,
        y = y,
        width = width,
        height = 14,
        minValue = minValue,
        maxValue = maxValue,
        step = step,
        limitValue = limitValueFn,
        formatValue = formatValue,
        style = style or "solid"
    }

    table.insert(self.sliderList, slider)
    return slider
end

function ContainerLabelEditorDialog:updateSliderFromX(slider, x)
    local fraction = limitUnit((x - slider.x) / math.max(1, slider.width - 1))
    local value = slider.minValue + (slider.maxValue - slider.minValue) * fraction
    value = roundToStep(value, slider.minValue, slider.step)
    value = slider.limitValue(value)
    self[slider.valueKey] = value
end

function ContainerLabelEditorDialog:getSliderFraction(slider)
    return limitUnit((self[slider.valueKey] - slider.minValue) / math.max(0.0001, slider.maxValue - slider.minValue))
end

function ContainerLabelEditorDialog:getSliderLabel(slider)
    return slider.label .. " " .. slider.formatValue(self[slider.valueKey])
end

function ContainerLabelEditorDialog:getCurrentAppearance()
    return {
        hex = self.currentTextHex,
        color = { r = self.currentTextColor.r, g = self.currentTextColor.g, b = self.currentTextColor.b },
        borderHex = self.currentBorderHex,
        borderColor = { r = self.currentBorderColor.r, g = self.currentBorderColor.g, b = self.currentBorderColor.b },
        backgroundHex = self.currentBackgroundHex,
        backgroundColor = { r = self.currentBackgroundColor.r, g = self.currentBackgroundColor.g, b = self.currentBackgroundColor.b },
        alpha = self.currentAlpha,
        fontScale = self.currentFontScale,
        outlineThickness = self.currentOutlineThickness,
        outlineAlpha = self.currentOutlineAlpha,
        shadowOffset = self.currentShadowOffset,
        shadowAlpha = self.currentShadowAlpha,
        verticalOffset = self.currentVerticalOffset,
        horizontalOffset = self.currentHorizontalOffset,
        backgroundAlpha = self.currentBackgroundAlpha,
        backgroundPadding = self.currentBackgroundPadding,
        backgroundCornerRadius = self.currentBackgroundCornerRadius,
        backgroundCornerStyle = self.currentBackgroundCornerStyle
    }
end

function ContainerLabelEditorDialog:onCornerStyleChanged(comboBox)
    self.currentBackgroundCornerStyle = cornerStyle(comboBox:getOptionData(comboBox.selected))
end

function ContainerLabelEditorDialog:getCurrentTagText()
    return trimText(self.entry and self.entry:getInternalText() or "")
end

function ContainerLabelEditorDialog:getVisibilityData(visibility)
    return self.visibilityData and self.visibilityData[labelVisibility(visibility)] or nil
end

function ContainerLabelEditorDialog:getVisibilityName(visibility)
    if labelVisibility(visibility) == "faction" then
        return "Faction"
    end

    return "Personal"
end

function ContainerLabelEditorDialog:updateTitleForCurrentVisibility()
    local currentData = self:getVisibilityData(self.currentVisibility)
    local action = currentData and currentData.tagText and "Edit" or "Set"
    self.title = string.format("%s %s Label", action, self:getVisibilityName(self.currentVisibility))
end

function ContainerLabelEditorDialog:updateVisibilitySelector()
    if not self.visibilityCombo then
        return
    end

    self.visibilityCombo:setEnabled(self.hasFactionVisibility)
    self.visibilityCombo:selectData(self.currentVisibility)
end

function ContainerLabelEditorDialog:captureCurrentVisibilityData()
    local visibility = labelVisibility(self.currentVisibility)
    if not self.visibilityData then
        return
    end

    local tagText = self:getCurrentTagText()
    self.visibilityData[visibility] = tagText ~= "" and {
        tagText = tagText,
        appearance = self:getCurrentAppearance()
    } or nil
end

function ContainerLabelEditorDialog:loadVisibilityState(visibility)
    visibility = labelVisibility(visibility)
    local visibilityData = self:getVisibilityData(visibility)
    local appearance = visibilityData and visibilityData.appearance or LabelStyle.normalize(nil)

    self.currentVisibility = visibility
    self:applyAppearance(appearance)

    if self.entry then
        self.entry:setText(visibilityData and visibilityData.tagText or "")
        self.entry:setValid(true)
    end

    self:updateVisibilitySelector()
    self:updateTitleForCurrentVisibility()
    setLabelVisibility(self.playerObj, visibility)
end

function ContainerLabelEditorDialog:setCurrentVisibility(visibility)
    visibility = labelVisibility(visibility)
    if visibility == "faction" and not self.hasFactionVisibility then
        return
    end

    if self.currentVisibility == visibility then
        return
    end

    self:captureCurrentVisibilityData()
    self:loadVisibilityState(visibility)
end

function ContainerLabelEditorDialog:applyAppearance(appearance)
    local style = LabelStyle.normalize(appearance)
    local _, textColor = parseHexColor(style.hex)
    local _, borderColor = parseHexColor(style.borderHex)
    local _, backgroundColor = parseHexColor(style.backgroundHex)

    self.currentTextHex = style.hex
    self.currentTextColor = textColor
    self.currentBorderHex = style.borderHex
    self.currentBorderColor = borderColor
    self.currentBackgroundHex = style.backgroundHex
    self.currentBackgroundColor = backgroundColor
    self.currentAlpha = style.alpha
    self.currentFontScale = style.fontScale
    self.currentOutlineThickness = style.outlineThickness
    self.currentOutlineAlpha = style.outlineAlpha
    self.currentShadowOffset = style.shadowOffset
    self.currentShadowAlpha = style.shadowAlpha
    self.currentVerticalOffset = style.verticalOffset
    self.currentHorizontalOffset = style.horizontalOffset
    self.currentBackgroundAlpha = style.backgroundAlpha
    self.currentBackgroundPadding = style.backgroundPadding
    self.currentBackgroundCornerRadius = style.backgroundCornerRadius
    self.currentBackgroundCornerStyle = style.backgroundCornerStyle

    if self.cornerStyleCombo then
        self.cornerStyleCombo:selectData(self.currentBackgroundCornerStyle)
    end

    self:setActiveColorTarget(self.activeColorTarget or "text")
end

function ContainerLabelEditorDialog:applyPreset(presetData)
    if type(presetData) ~= "table" then
        return
    end

    if type(presetData.tagText) == "string" and self.entry then
        self.entry:setText(presetData.tagText)
        self.entry:setValid(true)
    end

    self:applyAppearance(presetData.appearance)
end

function ContainerLabelEditorDialog:handleVisibilityComboChanged(comboBox)
    local selectedVisibility = comboBox:getOptionData(comboBox.selected)
    self:setCurrentVisibility(selectedVisibility)
end

function ContainerLabelEditorDialog:openPresets()
    if self.presetDialog then
        self.presetDialog:bringToTop()
        return
    end

    local dialog = ContainerLabelPresetDialog:new(self.playerObj, self)
    dialog:initialise()
    dialog:instantiate()
    dialog:addToUIManager()
    dialog:bringToTop()
    self.presetDialog = dialog
end

function ContainerLabelEditorDialog:openSavePreset()
    if self.savePresetDialog then
        self.savePresetDialog:bringToTop()
        return
    end

    local dialog = ContainerLabelPresetSaveDialog:new(self.playerObj, self)
    dialog:initialise()
    dialog:instantiate()
    dialog:addToUIManager()
    dialog:setAlwaysOnTop(true)
    dialog:bringToTop()
    self.savePresetDialog = dialog

    if dialog.nameEntry then
        dialog.nameEntry:focus()
    end
end

function ContainerLabelEditorDialog:setCurrentHex(hexColor, syncHexEntry)
    local hex, color = parseHexColor(hexColor)

    if not hex then
        hex = DEFAULT_LABEL_COLOR_HEX
        color = { r = 1, g = 1, b = 1 }
    end

    self.currentHex = hex
    self.currentColor = color
    self:setColorTargetState(self.activeColorTarget, hex, color)
    self.hue, self.saturation, self.value = rgbToHsv(color.r, color.g, color.b)

    if syncHexEntry then
        self:syncHexEntry(true)
    end
end

function ContainerLabelEditorDialog:syncHexEntry(valid)
    if not self.hexEntry then
        return
    end

    self.isSyncingHex = true
    self.hexEntry:setText(self.currentHex)
    self.hexEntry:setValid(valid)
    self.isSyncingHex = false
end

function ContainerLabelEditorDialog:onHexEntryChanged(entry)
    if self.isSyncingHex then
        return
    end

    local hex = parseHexColor(entry:getInternalText())

    if hex then
        self:setCurrentHex(hex, false)
        entry:setValid(true)
        return
    end

    entry:setValid(false)
end

function ContainerLabelEditorDialog:onLabelEntryChanged(entry)
    local isValid = entry:getInternalText():len() <= 28
    entry:setValid(isValid)
end

function ContainerLabelEditorDialog.onHexEntryTextChanged(target, entry)
    target:onHexEntryChanged(entry)
end

function ContainerLabelEditorDialog.onLabelEntryTextChanged(target, entry)
    target:onLabelEntryChanged(entry)
end

function ContainerLabelEditorDialog.onColorTabButtonClick(target, button)
    target:onColorTabClick(button)
end

function ContainerLabelEditorDialog.onVisibilityComboChanged(target, comboBox)
    target:handleVisibilityComboChanged(comboBox)
end

function ContainerLabelEditorDialog.onCornerStyleComboChanged(target, comboBox)
    target:onCornerStyleChanged(comboBox)
end

function ContainerLabelEditorDialog:prerender()
    self:drawRect(0, 0, self.width, self.height, self.backgroundColor.a, self.backgroundColor.r, self.backgroundColor.g, self.backgroundColor.b)
    self:drawRectBorder(0, 0, self.width, self.height, self.borderColor.a, self.borderColor.r, self.borderColor.g, self.borderColor.b)
    self:drawTextCentre(self.title, self.width / 2, 6, 1, 1, 1, 1, UIFont.Small)
    self:drawTextCentre("Preview", self.previewX + self.previewWidth / 2, self.previewY - 18, 1, 1, 1, 1, UIFont.Small)
    self:drawText(self:getColorTargetLabel(self.activeColorTarget) .. " Color", self.hexEntryX, self.hexEntryY - 18, 1, 1, 1, 1, UIFont.Small)
    self:drawText("Label", self.textEntryX, self.textEntryY - 22, 1, 1, 1, 1, UIFont.Small)
    self:drawText("Visibility", self.previewX, self.textEntryY - 22, 1, 1, 1, 1, UIFont.Small)
    self:drawText("Corner Style", self.cornerStyleX, self.cornerStyleY - 18, 1, 1, 1, 1, UIFont.Small)

    for _, slider in ipairs(self.sliderList) do
        self:drawText(self:getSliderLabel(slider), slider.x, slider.y - 18, 1, 1, 1, 1, UIFont.Small)
    end

end

function ContainerLabelEditorDialog:render()
    local hueColor = hsvToRgb(self.hue, 1, 1)
    local cursorX = self.fieldX + (self.fieldSize - 1) * self.saturation
    local cursorY = self.fieldY + (self.fieldSize - 1) * (1 - self.value)
    local hueCursorY = self.hueY + (self.fieldSize - 1) * self.hue

    self:drawRectBorder(self.fieldX - 1, self.fieldY - 1, self.fieldSize + 2, self.fieldSize + 2, 1, 1, 1, 1)
    self:drawTextureScaled(self.hueImage, self.fieldX, self.fieldY, self.fieldSize, self.fieldSize, 1, hueColor.r, hueColor.g, hueColor.b)
    self:drawTextureScaled(self.satImage, self.fieldX, self.fieldY, self.fieldSize, self.fieldSize, 1, 1, 1, 1)

    for offsetY = 0, self.fieldSize - 1, 3 do
        local hueStepColor = hsvToRgb(offsetY / math.max(1, self.fieldSize - 1), 1, 1)
        self:drawRect(self.hueX, self.hueY + offsetY, self.hueWidth, 3, 1, hueStepColor.r, hueStepColor.g, hueStepColor.b)
    end

    self:drawRectBorder(self.hueX - 1, self.hueY - 1, self.hueWidth + 2, self.fieldSize + 2, 1, 1, 1, 1)
    self:drawRect(self.previewX, self.previewY, self.previewWidth, self.previewHeight, 1, 0.15, 0.15, 0.15)
    self:drawRectBorder(self.previewX - 1, self.previewY - 1, self.previewWidth + 2, self.previewHeight + 2, 1, 1, 1, 1)

    local previewText = trimText(self.entry and self.entry:getInternalText() or "")

    if previewText == "" then
        previewText = "Aa"
    end

    local previewAppearance = self:getCurrentAppearance()
    local basePreviewWidth, basePreviewHeight = getScaledTextMetrics(previewText, UIFont.Small, 1)
    local previewWidthLimit = (self.previewWidth - 8) / math.max(basePreviewWidth, 1)
    local previewHeightLimit = (self.previewHeight - 8) / math.max(basePreviewHeight, 1)
    previewAppearance.fontScale = math.min(previewAppearance.fontScale, previewWidthLimit, previewHeightLimit, 1.15)
    previewAppearance.horizontalOffset = 0
    previewAppearance.verticalOffset = 0

    local _, previewTextHeight = getScaledTextMetrics(previewText, UIFont.Small, previewAppearance.fontScale)
    drawStyledCenteredText(
        self,
        previewText,
        self.previewX + self.previewWidth / 2,
        self.previewY + (self.previewHeight - previewTextHeight) / 2,
        UIFont.Small,
        previewAppearance
    )

    for _, slider in ipairs(self.sliderList) do
        local fraction = self:getSliderFraction(slider)
        local cursorSliderX = slider.x + (slider.width - 1) * fraction

        self:drawRect(slider.x, slider.y, slider.width, slider.height, 1, 0.15, 0.15, 0.15)

        if slider.style == "alphaGradient" then
            for offsetX = 0, slider.width - 1, 2 do
                local sliderAlpha = slider.minValue + (offsetX / math.max(1, slider.width - 1)) * (slider.maxValue - slider.minValue)
                self:drawRect(slider.x + offsetX, slider.y, 2, slider.height, sliderAlpha, self.currentTextColor.r, self.currentTextColor.g, self.currentTextColor.b)
            end
        else
            self:drawRect(slider.x, slider.y, slider.width * fraction, slider.height, 0.9, 1, 1, 1)
        end

        self:drawRectBorder(slider.x - 1, slider.y - 1, slider.width + 2, slider.height + 2, 1, 1, 1, 1)
        self:drawRectBorder(cursorSliderX - 2, slider.y - 3, 5, slider.height + 6, 1, 1, 1, 1)
        self:drawRectBorder(cursorSliderX - 1, slider.y - 2, 3, slider.height + 4, 1, 0, 0, 0)
    end

    self:drawRectBorder(cursorX - 5, cursorY - 5, 11, 11, 1, 1, 1, 1)
    self:drawRectBorder(cursorX - 4, cursorY - 4, 9, 9, 1, 0, 0, 0)
    self:drawRect(cursorX - 3, cursorY - 3, 7, 7, 1, self.currentColor.r, self.currentColor.g, self.currentColor.b)
    self:drawRectBorder(self.hueX - 3, hueCursorY - 2, self.hueWidth + 6, 5, 1, 1, 1, 1)
    self:drawRectBorder(self.hueX - 2, hueCursorY - 1, self.hueWidth + 4, 3, 1, 0, 0, 0)
end

function ContainerLabelEditorDialog:close()
    if self.presetDialog then
        self.presetDialog:close()
        self.presetDialog = nil
    end

    if self.savePresetDialog then
        self.savePresetDialog:close()
        self.savePresetDialog = nil
    end

    if self.renamePresetDialog then
        self.renamePresetDialog:close()
        self.renamePresetDialog = nil
    end

    if ContainerLabelsOverlay.labelEditor == self then
        ContainerLabelsOverlay.labelEditor = nil
    end

    if self.hexEntry then
        self.hexEntry:unfocus()
    end

    if self.entry then
        self.entry:unfocus()
    end

    self:setVisible(false)
    self:removeFromUIManager()
end

function ContainerLabelEditorDialog:new(playerObj, worldObject, initialVisibility, personalLabelData, factionLabelData)
    local fieldSize = 180
    local pickerWidth = fieldSize + COLOR_PICKER_PADDING + 22
    local rightColumnWidth = 160
    local buttonHeight = getTextManager():getFontHeight(UIFont.Small) + 8
    local entryHeight = getTextManager():getFontHeight(UIFont.Small) + 10
    local textEntryHeight = getTextManager():getFontHeight(UIFont.Medium) + 12
    local fieldY = 60
    local textEntryY = fieldY + fieldSize + 32
    local styleStartY = textEntryY + textEntryHeight + 42
    local sliderRowHeight = 42
    local sliderRowCount = 6
    local buttonY = styleStartY + sliderRowHeight * sliderRowCount + 8
    local width = COLOR_PICKER_PADDING * 4 + pickerWidth + rightColumnWidth
    local height = buttonY + buttonHeight + COLOR_PICKER_PADDING
    local playerNum = playerObj and playerObj:getPlayerNum() or 0
    local x = getPlayerScreenLeft(playerNum) + (getPlayerScreenWidth(playerNum) - width) / 2
    local y = getPlayerScreenTop(playerNum) + (getPlayerScreenHeight(playerNum) - height) / 2
    local o = ISPanel:new(x, y, width, height)
    local visibility = labelVisibility(initialVisibility)
    local personalData = copyLabelData(personalLabelData)
    local factionData = copyLabelData(factionLabelData)
    local hasFactionVisibility = getCurrentFactionName(playerObj) ~= nil
    if visibility == "faction" and not hasFactionVisibility then
        visibility = "personal"
    end
    local currentData = visibility == "faction" and factionData or personalData
    local appearance = currentData and currentData.appearance or LabelStyle.normalize(nil)
    setmetatable(o, self)
    self.__index = self
    o.backgroundColor = { r = 0, g = 0, b = 0, a = 0.92 }
    o.borderColor = { r = 0.4, g = 0.4, b = 0.4, a = 1 }
    o.moveWithMouse = true
    o.playerObj = playerObj
    o.worldObject = worldObject
    o.visibilityData = {
        ["personal"] = personalData,
        ["faction"] = factionData
    }
    o.currentVisibility = visibility
    o.hasFactionVisibility = hasFactionVisibility
    o.defaultEntryText = currentData and currentData.tagText or ""
    o.title = "Container Label"
    o.buttonHeight = buttonHeight
    o.entryHeight = entryHeight
    o.textEntryHeight = textEntryHeight
    o.fieldX = COLOR_PICKER_PADDING
    o.fieldY = fieldY
    o.fieldSize = fieldSize
    o.hueX = o.fieldX + o.fieldSize + COLOR_PICKER_PADDING
    o.hueY = o.fieldY
    o.hueWidth = 22
    o.tabX = o.fieldX
    o.tabY = o.fieldY - 22 - 8
    o.tabHeight = 22
    o.previewWidth = 160
    o.previewHeight = 64
    o.previewX = o.hueX + o.hueWidth + COLOR_PICKER_PADDING
    o.previewY = o.fieldY
    o.hexEntryX = o.previewX
    o.hexEntryY = o.previewY + o.previewHeight + 28
    o.textEntryWidth = pickerWidth
    o.textEntryX = o.fieldX
    o.textEntryY = textEntryY
    o.styleStartY = styleStartY
    o.buttonY = buttonY
    o.currentTextHex = appearance.hex or DEFAULT_LABEL_COLOR_HEX
    o.currentTextColor = { r = appearance.color.r, g = appearance.color.g, b = appearance.color.b }
    o.currentBorderHex = appearance.borderHex or DEFAULT_LABEL_BORDER_COLOR_HEX
    o.currentBorderColor = { r = appearance.borderColor.r, g = appearance.borderColor.g, b = appearance.borderColor.b }
    o.currentBackgroundHex = appearance.backgroundHex or DEFAULT_LABEL_BACKGROUND_COLOR_HEX
    o.currentBackgroundColor = { r = appearance.backgroundColor.r, g = appearance.backgroundColor.g, b = appearance.backgroundColor.b }
    o.currentHex = o.currentTextHex
    o.currentColor = { r = o.currentTextColor.r, g = o.currentTextColor.g, b = o.currentTextColor.b }
    o.currentAlpha = appearance.alpha or DEFAULT_LABEL_ALPHA
    o.currentFontScale = appearance.fontScale or DEFAULT_LABEL_FONT_SCALE
    o.currentOutlineThickness = appearance.outlineThickness or DEFAULT_LABEL_OUTLINE_THICKNESS
    o.currentOutlineAlpha = appearance.outlineAlpha or DEFAULT_LABEL_OUTLINE_ALPHA
    o.currentShadowOffset = appearance.shadowOffset or DEFAULT_LABEL_SHADOW_OFFSET
    o.currentShadowAlpha = appearance.shadowAlpha or DEFAULT_LABEL_SHADOW_ALPHA
    o.currentVerticalOffset = appearance.verticalOffset or DEFAULT_LABEL_VERTICAL_OFFSET
    o.currentHorizontalOffset = appearance.horizontalOffset or DEFAULT_LABEL_HORIZONTAL_OFFSET
    o.currentBackgroundAlpha = appearance.backgroundAlpha or DEFAULT_LABEL_BACKGROUND_ALPHA
    o.currentBackgroundPadding = appearance.backgroundPadding or DEFAULT_LABEL_BACKGROUND_PADDING
    o.currentBackgroundCornerRadius = appearance.backgroundCornerRadius or DEFAULT_LABEL_BACKGROUND_CORNER_RADIUS
    o.currentBackgroundCornerStyle = cornerStyle(appearance.backgroundCornerStyle or DEFAULT_LABEL_BACKGROUND_CORNER_STYLE)
    o.hue, o.saturation, o.value = rgbToHsv(o.currentTextColor.r, o.currentTextColor.g, o.currentTextColor.b)
    o.dragMode = nil
    o.dragSlider = nil
    o.moving = false
    o.isSyncingHex = false
    o.activeColorTarget = "text"
    o.presetDialog = nil
    o.savePresetDialog = nil
    o.renamePresetDialog = nil
    o.titleBarHeight = 22
    o.sliderList = {}
    o.hueImage = getTexture("media/ui/ColorPicker/ColorPicker_Hue.png")
    o.satImage = getTexture("media/ui/ColorPicker/ColorPicker_Sat.png")
    o.styleColumnGap = 14
    o.styleColumnWidth = math.floor((width - COLOR_PICKER_PADDING * 2 - o.styleColumnGap) / 2)
    o.styleFullWidth = width - COLOR_PICKER_PADDING * 2

    local leftX = o.fieldX
    local rightX = o.fieldX + o.styleColumnWidth + o.styleColumnGap
    local rowY = o.styleStartY

    o:addSlider("Opacity", "currentAlpha", o.previewX, o.hexEntryY + o.entryHeight + 28, 160, 0.01, 1, 0.01, limitAlpha, function(value)
        return string.format("%.0f%%", value * 100)
    end, "alphaGradient")
    o:addSlider("Vertical Offset", "currentVerticalOffset", leftX, rowY, o.styleFullWidth, -100, 100, 1, limitVerticalOffset, function(value)
        return string.format("%+.0f", value)
    end)
    rowY = rowY + sliderRowHeight
    o:addSlider("Horizontal Offset", "currentHorizontalOffset", leftX, rowY, o.styleColumnWidth, -50, 50, 1, limitHorizontalOffset, function(value)
        return string.format("%+.0f", value)
    end)
    o:addSlider("Font Size", "currentFontScale", rightX, rowY, o.styleColumnWidth, 0.5, 3, 0.05, limitFontScale, function(value)
        return string.format("%.2fx", value)
    end)
    rowY = rowY + sliderRowHeight
    o:addSlider("Border Thickness", "currentOutlineThickness", leftX, rowY, o.styleColumnWidth, 0, 10, 0.5, limitOutline, function(value)
        return string.format("%.1f", value)
    end)
    o:addSlider("Border Opacity", "currentOutlineAlpha", rightX, rowY, o.styleColumnWidth, 0, 1, 0.05, limitUnit, function(value)
        return string.format("%.0f%%", value * 100)
    end)
    rowY = rowY + sliderRowHeight
    o:addSlider("Shadow Offset", "currentShadowOffset", leftX, rowY, o.styleColumnWidth, 0, 8, 0.25, limitShadowOffset, function(value)
        return string.format("%.2f", value)
    end)
    o:addSlider("Shadow Opacity", "currentShadowAlpha", rightX, rowY, o.styleColumnWidth, 0, 1, 0.05, limitUnit, function(value)
        return string.format("%.0f%%", value * 100)
    end)
    rowY = rowY + sliderRowHeight
    o:addSlider("Background Padding", "currentBackgroundPadding", leftX, rowY, o.styleColumnWidth, 0, 16, 0.5, limitPadding, function(value)
        return string.format("%.1f", value)
    end)
    o:addSlider("Background Opacity", "currentBackgroundAlpha", rightX, rowY, o.styleColumnWidth, 0, 1, 0.05, limitUnit, function(value)
        return string.format("%.0f%%", value * 100)
    end)
    rowY = rowY + sliderRowHeight
    o.cornerStyleX = leftX
    o.cornerStyleY = rowY - 1
    o.cornerStyleWidth = o.styleColumnWidth
    o:addSlider("Corner Radius", "currentBackgroundCornerRadius", rightX, rowY, o.styleColumnWidth, 0, 20, 1, limitCornerRadius, function(value)
        return string.format("%.0f", value)
    end)
    return o
end

function ContainerLabelPresetDialog:createChildren()
    local padding = 12
    local buttonWidth = 72
    local listWidth = self.width - padding * 2
    local previewHeight = 72
    local previewTopY = 44
    local previewSpacing = 22
    local listY = previewTopY + previewHeight + previewSpacing
    local listHeight = self.height - listY - padding * 2 - self.buttonHeight

    self.previewX = padding
    self.previewY = previewTopY
    self.previewWidth = listWidth
    self.previewHeight = previewHeight

    self.presetList = ISScrollingListBox:new(padding, listY, listWidth, listHeight)
    self.presetList:initialise()
    self.presetList:instantiate()
    self.presetList:setFont(UIFont.Small, 2)
    self.presetList.itemheight = math.max(self.presetList.itemheight, getTextManager():getFontHeight(UIFont.Small) + 10)
    self.presetList.drawBorder = true
    self.presetList.ownerDialog = self
    self.presetList:setOnMouseDownFunction(self, ContainerLabelPresetDialog.onPresetListSelectionChanged)
    self.presetList:setOnMouseDoubleClick(self, ContainerLabelPresetDialog.onPresetListDoubleClick)
    self.presetList.onRightMouseUp = function(list, x, y)
        return list.ownerDialog:onPresetListRightMouseUp(x, y)
    end
    self:addChild(self.presetList)

    self.closeButton = ISButton:new(self.width - padding - buttonWidth, self.buttonY, buttonWidth, self.buttonHeight, "Close", self, ContainerLabelPresetDialog.onButtonClick)
    self.closeButton.internal = "CLOSE"
    self.closeButton:initialise()
    self.closeButton:instantiate()
    self.closeButton:enableCancelColor()
    self:addChild(self.closeButton)

    self:refreshPresetList()
end

function ContainerLabelPresetDialog:getSelectedPresetName()
    if not self.presetList or self.presetList.selected < 1 then
        return nil
    end

    local item = self.presetList.items[self.presetList.selected]
    return item and item.item or nil
end

function ContainerLabelPresetDialog:getSelectedPresetData()
    return LabelPresets.get(self.playerObj, self:getSelectedPresetName())
end

function ContainerLabelPresetDialog:refreshPresetList(selectedName)
    local presetNames = LabelPresets.listNames(self.playerObj)
    local resolvedSelection = LabelPresets.findName(self.playerObj, selectedName)

    self.presetList:clear()
    self.presetList.selected = -1

    for _, presetName in ipairs(presetNames) do
        self.presetList:addItem(presetName, presetName)
    end

    if #presetNames > 0 then
        self.presetList.selected = 1

        if resolvedSelection then
            for index, item in ipairs(self.presetList.items) do
                if item.item == resolvedSelection then
                    self.presetList.selected = index
                    break
                end
            end
        end
    end

end

function ContainerLabelPresetDialog:openRenamePreset()
    local presetName = self:getSelectedPresetName()
    if not presetName then
        return
    end

    if self.editor.renamePresetDialog then
        self.editor.renamePresetDialog:close()
    end

    local dialog = ContainerLabelPresetRenameDialog:new(self.playerObj, self.editor, presetName)
    dialog:initialise()
    dialog:instantiate()
    dialog:addToUIManager()
    dialog:setAlwaysOnTop(true)
    dialog:bringToTop()
    self.editor.renamePresetDialog = dialog

    if dialog.nameEntry then
        dialog.nameEntry:focus()
    end
end

function ContainerLabelPresetDialog:applyPreset()
    local selectedPreset = self:getSelectedPresetData()
    if not selectedPreset then
        return false
    end

    self.editor:applyPreset(selectedPreset)
    self.editor:bringToTop()
    self:close()
    return true
end

function ContainerLabelPresetDialog:onButtonPress(button)
    if button.internal == "CLOSE" then
        self:close()
    end
end

function ContainerLabelPresetDialog:prerender()
    self:drawRect(0, 0, self.width, self.height, self.backgroundColor.a, self.backgroundColor.r, self.backgroundColor.g, self.backgroundColor.b)
    self:drawRectBorder(0, 0, self.width, self.height, self.borderColor.a, self.borderColor.r, self.borderColor.g, self.borderColor.b)
    self:drawTextCentre(self.title, self.width / 2, 6, 1, 1, 1, 1, UIFont.Small)
    self:drawText("Preview", 12, 26, 1, 1, 1, 1, UIFont.Small)
    self:drawRect(self.previewX, self.previewY, self.previewWidth, self.previewHeight, 1, 0.15, 0.15, 0.15)
    self:drawRectBorder(self.previewX - 1, self.previewY - 1, self.previewWidth + 2, self.previewHeight + 2, 1, 1, 1, 1)

    local presetData = self:getSelectedPresetData()
    local previewText = (presetData and presetData.tagText) or self.editor:getCurrentTagText() or "Aa"
    if previewText == "" then
        previewText = "Aa"
    end

    local previewAppearance = LabelStyle.clone((presetData and presetData.appearance) or self.editor:getCurrentAppearance())
    local basePreviewWidth, basePreviewHeight = getScaledTextMetrics(previewText, UIFont.Small, 1)
    local previewWidthLimit = (self.previewWidth - 8) / math.max(basePreviewWidth, 1)
    local previewHeightLimit = (self.previewHeight - 8) / math.max(basePreviewHeight, 1)
    previewAppearance.fontScale = math.min(previewAppearance.fontScale, previewWidthLimit, previewHeightLimit, 1.15)
    previewAppearance.horizontalOffset = 0
    previewAppearance.verticalOffset = 0

    local _, previewTextHeight = getScaledTextMetrics(previewText, UIFont.Small, previewAppearance.fontScale)
    drawStyledCenteredText(
        self,
        previewText,
        self.previewX + self.previewWidth / 2,
        self.previewY + (self.previewHeight - previewTextHeight) / 2,
        UIFont.Small,
        previewAppearance
    )

    self:drawText("Saved Presets", 12, self.previewY + self.previewHeight + 6, 1, 1, 1, 1, UIFont.Small)
    self:drawText("Double-click to apply.", 12, self.buttonY + 3, 0.85, 0.85, 0.85, 1, UIFont.Small)
end

function ContainerLabelPresetDialog:close()
    if self.editor and self.editor.presetDialog == self then
        self.editor.presetDialog = nil
    end

    self:setVisible(false)
    self:removeFromUIManager()
end

function ContainerLabelPresetDialog:onPresetListDoubleClicked(presetName)
    self:applyPreset()
end

function ContainerLabelPresetDialog:onPresetListRightMouseUp(x, y)
    local row = self.presetList:rowAt(x, y)

    if row < 1 or row > #self.presetList.items then
        return false
    end

    self.presetList.selected = row

    local presetName = self:getSelectedPresetName()
    if not presetName then
        return false
    end

    local context = ISContextMenu.get(self.playerObj:getPlayerNum(), self.presetList:getAbsoluteX() + x, self.presetList:getAbsoluteY() + y)
    context:addOption("Apply", self, ContainerLabelPresetDialog.applyPreset)
    context:addOption("Rename", self, ContainerLabelPresetDialog.openRenamePreset)
    context:addOption("Delete", self, ContainerLabelPresetDialog.confirmDeletePreset)
    context:setAlwaysOnTop(true)
    context:bringToTop()
    return true
end

function ContainerLabelPresetDialog:confirmDeletePreset()
    local presetName = self:getSelectedPresetName()
    if not presetName then
        return
    end

    self.pendingDeletePresetName = presetName
    local modal = ISModalDialog:new(
        self.x + (self.width / 2) - 140,
        self.y + (self.height / 2) - 60,
        280,
        120,
        "Delete preset \"" .. presetName .. "\"?",
        true,
        self,
        ContainerLabelPresetDialog.onConfirmDelete
    )
    modal:initialise()
    modal:setAlwaysOnTop(true)
    modal:addToUIManager()
    modal:bringToTop()
end

function ContainerLabelPresetDialog:onDeleteConfirmed(button)
    if button.internal ~= "YES" then
        self.pendingDeletePresetName = nil
        return
    end

    local presetName = self.pendingDeletePresetName
    self.pendingDeletePresetName = nil

    if not presetName then
        return
    end

    local deleted = LabelPresets.delete(self.playerObj, presetName)
    if deleted then
        self:refreshPresetList()
    end
end

function ContainerLabelPresetDialog.onPresetListDoubleClick(target, presetName)
    target:onPresetListDoubleClicked(presetName)
end

function ContainerLabelPresetDialog.onConfirmDelete(target, button)
    target:onDeleteConfirmed(button)
end

function ContainerLabelPresetDialog.onButtonClick(target, button)
    target:onButtonPress(button)
end

function ContainerLabelPresetDialog:new(playerObj, editor)
    local width = 340
    local buttonHeight = getTextManager():getFontHeight(UIFont.Small) + 8
    local playerNum = playerObj and playerObj:getPlayerNum() or 0
    local screenLeft = getPlayerScreenLeft(playerNum)
    local screenTop = getPlayerScreenTop(playerNum)
    local screenWidth = getPlayerScreenWidth(playerNum)
    local screenHeight = getPlayerScreenHeight(playerNum)
    local targetHeight = math.floor(((editor and editor.height) or 520) * 0.75)
    local minimumHeight = 240
    local height = math.max(minimumHeight, targetHeight)
    height = math.min(height, screenHeight - 32)
    local x = screenLeft + (screenWidth - width) / 2
    local y = screenTop + (screenHeight - height) / 2

    if editor then
        x = math.min(screenLeft + screenWidth - width, math.max(screenLeft, editor.x + 24))
        y = math.min(screenTop + screenHeight - height, math.max(screenTop, editor.y + 24))
    end

    local o = ISPanel:new(x, y, width, height)
    setmetatable(o, self)
    self.__index = self
    o.backgroundColor = { r = 0, g = 0, b = 0, a = 0.94 }
    o.borderColor = { r = 0.4, g = 0.4, b = 0.4, a = 1 }
    o.moveWithMouse = true
    o.playerObj = playerObj
    o.editor = editor
    o.pendingDeletePresetName = nil
    o.title = "Label Presets"
    o.buttonHeight = buttonHeight
    o.buttonY = height - buttonHeight - 12
    return o
end

function ContainerLabelPresetSaveDialog:createChildren()
    local padding = 12
    local buttonWidth = 90
    local rowWidth = self.width - padding * 2

    self.nameEntry = ISTextEntryBox:new("", padding, 48, rowWidth, self.entryHeight)
    self.nameEntry:initialise()
    self.nameEntry:instantiate()
    self.nameEntry:setPlaceholderText("Preset name")
    self.nameEntry.onTextChangeFunction = ContainerLabelPresetSaveDialog.onNameEntryTextChanged
    self.nameEntry.target = self
    self:addChild(self.nameEntry)

    self.primaryButton = ISButton:new(self.width - padding - buttonWidth * 2 - 8, self.buttonY, buttonWidth, self.buttonHeight, "Save", self, ContainerLabelPresetSaveDialog.onButtonClick)
    self.primaryButton.internal = "SAVE"
    self.primaryButton:initialise()
    self.primaryButton:instantiate()
    self:addChild(self.primaryButton)

    self.cancelButton = ISButton:new(self.width - padding - buttonWidth, self.buttonY, buttonWidth, self.buttonHeight, "Cancel", self, ContainerLabelPresetSaveDialog.onButtonClick)
    self.cancelButton.internal = "CANCEL"
    self.cancelButton:initialise()
    self.cancelButton:instantiate()
    self.cancelButton:enableCancelColor()
    self:addChild(self.cancelButton)

    self:updatePrimaryButtonState()
end

function ContainerLabelPresetSaveDialog:updatePrimaryButtonState()
    local currentText = self.nameEntry:getInternalText() or ""
    local _, name = presetKey(currentText)
    local existingName = LabelPresets.findName(self.playerObj, name)
    local hasName = name ~= nil

    self.nameEntry:setValid(hasName or currentText == "")
    self.primaryButton:setEnable(hasName)

    if existingName then
        self.primaryButton:setTitle("Overwrite")
        self.primaryButton:enableCancelColor()
        self.showOverwriteWarning = true
        return
    end

    self.primaryButton:setTitle("Save")
    self.primaryButton:enableAcceptColor()
    self.showOverwriteWarning = false
end

function ContainerLabelPresetSaveDialog:onNameEntryChanged()
    self:updatePrimaryButtonState()
end

function ContainerLabelPresetSaveDialog:onButtonPress(button)
    if button.internal == "CANCEL" then
        self:close()
        return
    end

    local _, presetName = presetKey(self.nameEntry:getInternalText() or "")

    if not presetName then
        self.nameEntry:setValid(false)
        return
    end

    local currentTagText = self.editor:getCurrentTagText()
    local savedName = LabelPresets.save(self.playerObj, presetName, {
        tagText = currentTagText ~= "" and currentTagText or nil,
        appearance = self.editor:getCurrentAppearance()
    })

    if not savedName then
        self.nameEntry:setValid(false)
        return
    end

    if self.editor and self.editor.presetDialog then
        self.editor.presetDialog:refreshPresetList(savedName)
    end

    self:close()
end

function ContainerLabelPresetSaveDialog:prerender()
    self:drawRect(0, 0, self.width, self.height, self.backgroundColor.a, self.backgroundColor.r, self.backgroundColor.g, self.backgroundColor.b)
    self:drawRectBorder(0, 0, self.width, self.height, self.borderColor.a, self.borderColor.r, self.borderColor.g, self.borderColor.b)
    self:drawTextCentre(self.title, self.width / 2, 6, 1, 1, 1, 1, UIFont.Small)
    self:drawText("Preset Name", 12, 30, 1, 1, 1, 1, UIFont.Small)

    if self.showOverwriteWarning then
        self:drawText("A preset with this name already exists.", 12, 82, 0.95, 0.4, 0.4, 1, UIFont.Small)
    end
end

function ContainerLabelPresetSaveDialog:close()
    if self.editor and self.editor.savePresetDialog == self then
        self.editor.savePresetDialog = nil
    end

    if self.nameEntry then
        self.nameEntry:unfocus()
    end

    self:setVisible(false)
    self:removeFromUIManager()
end

function ContainerLabelPresetSaveDialog.onNameEntryTextChanged(target, entry)
    target:onNameEntryChanged(entry)
end

function ContainerLabelPresetSaveDialog.onButtonClick(target, button)
    target:onButtonPress(button)
end

function ContainerLabelPresetSaveDialog:new(playerObj, editor)
    local width = 320
    local buttonHeight = getTextManager():getFontHeight(UIFont.Small) + 8
    local entryHeight = getTextManager():getFontHeight(UIFont.Small) + 10
    local height = 140
    local playerNum = playerObj and playerObj:getPlayerNum() or 0
    local screenLeft = getPlayerScreenLeft(playerNum)
    local screenTop = getPlayerScreenTop(playerNum)
    local screenWidth = getPlayerScreenWidth(playerNum)
    local screenHeight = getPlayerScreenHeight(playerNum)
    local x = screenLeft + (screenWidth - width) / 2
    local y = screenTop + (screenHeight - height) / 2

    if editor then
        x = math.min(screenLeft + screenWidth - width, math.max(screenLeft, editor.x + 36))
        y = math.min(screenTop + screenHeight - height, math.max(screenTop, editor.y + 36))
    end

    local o = ISPanel:new(x, y, width, height)
    setmetatable(o, self)
    self.__index = self
    o.backgroundColor = { r = 0, g = 0, b = 0, a = 0.94 }
    o.borderColor = { r = 0.4, g = 0.4, b = 0.4, a = 1 }
    o.moveWithMouse = true
    o.playerObj = playerObj
    o.editor = editor
    o.title = "Save Label Preset"
    o.entryHeight = entryHeight
    o.buttonHeight = buttonHeight
    o.buttonY = height - buttonHeight - 12
    o.showOverwriteWarning = false
    return o
end

function ContainerLabelPresetRenameDialog:createChildren()
    local padding = 12
    local buttonWidth = 90
    local rowWidth = self.width - padding * 2

    self.nameEntry = ISTextEntryBox:new(self.originalPresetName or "", padding, 48, rowWidth, self.entryHeight)
    self.nameEntry:initialise()
    self.nameEntry:instantiate()
    self.nameEntry:setPlaceholderText("Preset name")
    self.nameEntry.onTextChangeFunction = ContainerLabelPresetRenameDialog.onNameEntryTextChanged
    self.nameEntry.target = self
    self:addChild(self.nameEntry)

    self.primaryButton = ISButton:new(self.width - padding - buttonWidth * 2 - 8, self.buttonY, buttonWidth, self.buttonHeight, "Rename", self, ContainerLabelPresetRenameDialog.onButtonClick)
    self.primaryButton.internal = "RENAME"
    self.primaryButton:initialise()
    self.primaryButton:instantiate()
    self:addChild(self.primaryButton)

    self.cancelButton = ISButton:new(self.width - padding - buttonWidth, self.buttonY, buttonWidth, self.buttonHeight, "Cancel", self, ContainerLabelPresetRenameDialog.onButtonClick)
    self.cancelButton.internal = "CANCEL"
    self.cancelButton:initialise()
    self.cancelButton:instantiate()
    self.cancelButton:enableCancelColor()
    self:addChild(self.cancelButton)

    self:updatePrimaryButtonState()
end

function ContainerLabelPresetRenameDialog:updatePrimaryButtonState()
    local currentText = self.nameEntry:getInternalText() or ""
    local currentKey, name = presetKey(currentText)
    local existingName = LabelPresets.findName(self.playerObj, name)
    local originalKey = presetKey(self.originalPresetName)
    local isSamePreset = currentKey ~= nil and currentKey == originalKey
    local hasName = name ~= nil
    local willOverwrite = existingName ~= nil and not isSamePreset

    self.nameEntry:setValid(hasName or currentText == "")
    self.primaryButton:setEnable(hasName)

    if willOverwrite then
        self.primaryButton:setTitle("Overwrite")
        self.primaryButton:enableCancelColor()
        self.showOverwriteWarning = true
        return
    end

    self.primaryButton:setTitle("Rename")
    self.primaryButton:enableAcceptColor()
    self.showOverwriteWarning = false
end

function ContainerLabelPresetRenameDialog:onNameEntryChanged()
    self:updatePrimaryButtonState()
end

function ContainerLabelPresetRenameDialog:onButtonPress(button)
    if button.internal == "CANCEL" then
        self:close()
        return
    end

    local newKey, newName = presetKey(self.nameEntry:getInternalText() or "")
    local originalKey = presetKey(self.originalPresetName)

    if not newKey or not newName then
        self.nameEntry:setValid(false)
        return
    end

    local originalPresetData = LabelPresets.get(self.playerObj, self.originalPresetName)
    if not originalPresetData then
        self.nameEntry:setValid(false)
        return
    end

    local savedName = LabelPresets.save(self.playerObj, newName, originalPresetData)
    if not savedName then
        self.nameEntry:setValid(false)
        return
    end

    if newKey ~= originalKey then
        LabelPresets.delete(self.playerObj, self.originalPresetName)
    end

    if self.editor and self.editor.presetDialog then
        self.editor.presetDialog:refreshPresetList(savedName)
    end

    self:close()
end

function ContainerLabelPresetRenameDialog:prerender()
    self:drawRect(0, 0, self.width, self.height, self.backgroundColor.a, self.backgroundColor.r, self.backgroundColor.g, self.backgroundColor.b)
    self:drawRectBorder(0, 0, self.width, self.height, self.borderColor.a, self.borderColor.r, self.borderColor.g, self.borderColor.b)
    self:drawTextCentre(self.title, self.width / 2, 6, 1, 1, 1, 1, UIFont.Small)
    self:drawText("Preset Name", 12, 30, 1, 1, 1, 1, UIFont.Small)

    if self.showOverwriteWarning then
        self:drawText("A preset with this name already exists.", 12, 82, 0.95, 0.4, 0.4, 1, UIFont.Small)
    end
end

function ContainerLabelPresetRenameDialog:close()
    if self.editor and self.editor.renamePresetDialog == self then
        self.editor.renamePresetDialog = nil
    end

    if self.nameEntry then
        self.nameEntry:unfocus()
    end

    self:setVisible(false)
    self:removeFromUIManager()
end

function ContainerLabelPresetRenameDialog.onNameEntryTextChanged(target, entry)
    target:onNameEntryChanged(entry)
end

function ContainerLabelPresetRenameDialog.onButtonClick(target, button)
    target:onButtonPress(button)
end

function ContainerLabelPresetRenameDialog:new(playerObj, editor, originalPresetName)
    local width = 320
    local buttonHeight = getTextManager():getFontHeight(UIFont.Small) + 8
    local entryHeight = getTextManager():getFontHeight(UIFont.Small) + 10
    local height = 140
    local playerNum = playerObj and playerObj:getPlayerNum() or 0
    local screenLeft = getPlayerScreenLeft(playerNum)
    local screenTop = getPlayerScreenTop(playerNum)
    local screenWidth = getPlayerScreenWidth(playerNum)
    local screenHeight = getPlayerScreenHeight(playerNum)
    local x = screenLeft + (screenWidth - width) / 2
    local y = screenTop + (screenHeight - height) / 2

    if editor then
        x = math.min(screenLeft + screenWidth - width, math.max(screenLeft, editor.x + 36))
        y = math.min(screenTop + screenHeight - height, math.max(screenTop, editor.y + 36))
    end

    local o = ISPanel:new(x, y, width, height)
    setmetatable(o, self)
    self.__index = self
    o.backgroundColor = { r = 0, g = 0, b = 0, a = 0.94 }
    o.borderColor = { r = 0.4, g = 0.4, b = 0.4, a = 1 }
    o.moveWithMouse = true
    o.playerObj = playerObj
    o.editor = editor
    o.originalPresetName = originalPresetName
    o.title = "Rename Label Preset"
    o.entryHeight = entryHeight
    o.buttonHeight = buttonHeight
    o.buttonY = height - buttonHeight - 12
    o.showOverwriteWarning = false
    return o
end

function ContainerLabelsOverlay:initialise()
    ISPanel.initialise(self)
end

function ContainerLabelsOverlay:instantiate()
    ISPanel.instantiate(self)
    self.javaObject:setConsumeMouseEvents(false)
end

function ContainerLabelsOverlay:onMouseDown(x, y)
    return false
end

function ContainerLabelsOverlay:onMouseUp(x, y)
    return false
end

function ContainerLabelsOverlay:onRightMouseDown(x, y)
    return false
end

function ContainerLabelsOverlay:onRightMouseUp(x, y)
    return false
end

function ContainerLabelsOverlay:onMouseMove(dx, dy)
    return false
end

function ContainerLabelsOverlay:onMouseMoveOutside(dx, dy)
    return false
end

function ContainerLabelsOverlay:drawLabelText(screenX, screenY, text, appearance, fontScale, zoomScale, alphaMultiplier)
    local zoom = zoomScale or 1
    local horizontalOffset = appearance.horizontalOffset
    local verticalOffset = appearance.verticalOffset

    if zoom > 0 then
        horizontalOffset = horizontalOffset / zoom
        verticalOffset = verticalOffset / zoom
    end

    drawStyledCenteredText(
        self,
        text,
        screenX + horizontalOffset,
        screenY - verticalOffset,
        self.font,
        appearance,
        fontScale,
        alphaMultiplier
    )
end

function ContainerLabelsOverlay:updateVisibility(visibilityTable, worldObject, targetVisible, fadeStep)
    local currentAlpha = visibilityTable[worldObject] or 0

    if targetVisible then
        currentAlpha = math.min(1, currentAlpha + fadeStep)
    else
        currentAlpha = math.max(0, currentAlpha - fadeStep)
    end

    if currentAlpha <= 0.001 and not targetVisible then
        visibilityTable[worldObject] = nil
        return 0
    end

    visibilityTable[worldObject] = currentAlpha
    return currentAlpha
end

function ContainerLabelsOverlay:prerender()
    if not CCModOptions.showContainerLabels:getValue() then
        return
    end

    -- Keep the overlay non-hoverable so UIManager can continue updating the
    -- picked world object under the mouse.
    self:setWidth(0)
    self:setHeight(0)
    self.font = CCModOptions.getLabelFont()

    local visibilityMode = CCModOptions.getVisibilityMode()
    local fadeSpeed = CCModOptions.getVisibilityFadeSpeed()
    local useFade = fadeSpeed < MAX_FADE_SPEED
    local fadeStep = 1
    local labelDistance = CCModOptions.getLabelDistanceRangeBased()
    local labelDistanceSquared = labelDistance > 0 and labelDistance * labelDistance or nil
    local consistentLabelSize = CCModOptions.getConsistentLabelSize()
    local consistentSizeWithZoom = CCModOptions.isConsistentSizeWithZoomEnabled()
    local core = getCore()
    local tileScale = Core.getTileScale()

    if useFade then
        local deltaSeconds = GameTime.getInstance():getRealworldSecondsSinceLastUpdate()
        fadeStep = math.max(0.001, deltaSeconds * fadeSpeed)
    end

    for playerIndex = 0, getNumActivePlayers() - 1 do
        local playerObj = getSpecificPlayer(playerIndex)

        if playerObj then
            local displayMode = getCurrentLabelDisplayMode(playerObj)
            local zoomScale = core:getZoom(playerIndex)
            local hoveredObject = (visibilityMode == "hover" or visibilityMode == "line_of_sight_hover")
                and getHoveredContainerWorldObject() or nil

            for worldObject in pairs(labelRegistry) do
                if not isTaggableWorldObject(worldObject) then
                    labelRegistry[worldObject] = nil
                    self.visibilityState[worldObject] = nil
                else
                    local labelData = getVisibleLabelDataForDisplayMode(worldObject, playerObj, displayMode)
                    local tagText = labelData and labelData.tagText or nil

                    if tagText then
                        local square = worldObject:getSquare()

                        if square then
                            local shouldShow = shouldShowLabelForVisibilityMode(
                                visibilityMode,
                                worldObject,
                                square,
                                playerObj,
                                playerIndex,
                                hoveredObject,
                                labelDistanceSquared
                            )

                            local visibilityAlpha = 1

                            if useFade then
                                visibilityAlpha = self:updateVisibility(
                                    self.visibilityState,
                                    worldObject,
                                    shouldShow,
                                    fadeStep
                                )
                            else
                                visibilityAlpha = shouldShow and 1 or 0
                                self.visibilityState[worldObject] = shouldShow and 1 or nil
                            end

                            if visibilityAlpha > 0.001 then
                                local screenX = isoToScreenX(playerIndex, square:getX(), square:getY(), square:getZ())
                                local screenY = isoToScreenY(playerIndex, square:getX(), square:getY(), square:getZ())
                                local offsetY = (worldObject:getRenderYOffset() * tileScale) / zoomScale * 1.65
                                local appearance = labelData.appearance
                                local fontScale = getWorldLabelScale(
                                    appearance,
                                    consistentLabelSize,
                                    consistentSizeWithZoom,
                                    zoomScale
                                )

                                self:drawLabelText(
                                    screenX,
                                    screenY - offsetY,
                                    tagText,
                                    appearance,
                                    fontScale,
                                    zoomScale,
                                    visibilityAlpha
                                )
                            end
                        else
                            self.visibilityState[worldObject] = nil
                        end
                    else
                        self.visibilityState[worldObject] = nil
                    end
                end
            end
        end
    end
end

function ContainerLabelsOverlay:new()
    local o = ISPanel:new(0, 0, 0, 0)
    setmetatable(o, self)
    self.__index = self
    o.background = false
    o.backgroundColor = { r = 0, g = 0, b = 0, a = 0 }
    o.borderColor = { r = 0, g = 0, b = 0, a = 0 }
    o.moveWithMouse = false
    o.font = CCModOptions.getLabelFont()
    o.visibilityState = {}
    return o
end

function ContainerLabelsOverlay.openTagDialog(playerObj, worldObject)
    if ContainerLabelsOverlay.labelEditor then
        ContainerLabelsOverlay.labelEditor:close()
    end

    local initialVisibility = resolveLabelActionVisibility(worldObject, playerObj, true)
    local editor = ContainerLabelEditorDialog:new(
        playerObj,
        worldObject,
        initialVisibility,
        getLabelDataForVisibility(worldObject, playerObj, "personal"),
        getLabelDataForVisibility(worldObject, playerObj, "faction")
    )
    editor:initialise()
    editor:instantiate()
    editor:addToUIManager()
    editor:bringToTop()
    editor.entry:focus()
    editor.entry:setCursorPos(editor.entry:getInternalText():len())
    ContainerLabelsOverlay.labelEditor = editor

    if JoypadState.players[playerObj:getPlayerNum() + 1] then
        setJoypadFocus(playerObj:getPlayerNum(), editor)
    end
end

function ContainerLabelsOverlay.clearTag(playerObj, worldObject)
    applyLabelChanges(playerObj, worldObject, {
        setTag = true,
        tagText = nil,
        setAppearance = true,
        appearance = nil
    }, resolveLabelActionVisibility(worldObject, playerObj, true))
end

function ContainerLabelsOverlay.resetLabelAppearance(playerObj, worldObject)
    applyLabelChanges(playerObj, worldObject, {
        setAppearance = true,
        appearance = nil
    }, resolveLabelActionVisibility(worldObject, playerObj, true))
end

function ContainerLabelsOverlay.copyLabel(playerObj, worldObject)
    local labelData = getVisibleLabelData(worldObject, playerObj)
    if not worldObject or not labelData or not labelData.tagText then
        return false
    end

    copiedLabelData = {
        tagText = labelData.tagText,
        appearance = copyAppearance(labelData.appearance)
    }

    return true
end

function ContainerLabelsOverlay.pasteLabel(playerObj, worldObject)
    if not worldObject or not copiedLabelData or not copiedLabelData.tagText then
        return false
    end

    return applyLabelChanges(playerObj, worldObject, {
        setTag = true,
        tagText = copiedLabelData.tagText,
        setAppearance = true,
        appearance = copiedLabelData.appearance
    }, resolveLabelActionVisibility(worldObject, playerObj, false))
end

function ContainerLabelsOverlay.pasteLabelStyle(playerObj, worldObject)
    if not worldObject or not copiedLabelData or not copiedLabelData.appearance then
        return false
    end

    return applyLabelChanges(playerObj, worldObject, {
        setAppearance = true,
        appearance = copiedLabelData.appearance
    }, resolveLabelActionVisibility(worldObject, playerObj, false))
end

local function labelContextMenu(playerIndex, context, worldobjects, test)
    if test then
        return
    end

    local worldObject = getContextWorldObject(worldobjects)

    if not worldObject then
        return
    end

    local playerObj = getSpecificPlayer(playerIndex)

    if not playerObj then
        return
    end

    local _, subMenu = containerOptionsMenu(context, worldObject)

    if CCTieredStorage and CCTieredStorage.addUpgradeOptionsToContainerMenu then
        CCTieredStorage.addUpgradeOptionsToContainerMenu(playerIndex, context, playerObj, worldObject, subMenu)
    end

    if CCTieredStorage and CCTieredStorage.addPaintOptionsToContainerMenu then
        CCTieredStorage.addPaintOptionsToContainerMenu(playerIndex, context, playerObj, worldObject, subMenu)
    end

    local personalLabelData = getLabelDataForVisibility(worldObject, playerObj, "personal")
    local factionLabelData = getLabelDataForVisibility(worldObject, playerObj, "faction")
    local visibleLabelData = getVisibleLabelData(worldObject, playerObj)
    local hasAnyLabel = personalLabelData ~= nil or factionLabelData ~= nil
    local labelOption = subMenu:addOption("Label", worldObject, nil)
    local labelSubMenu = ISContextMenu:getNew(subMenu)
    subMenu:addSubMenu(labelOption, labelSubMenu)

    if hasAnyLabel then
        labelSubMenu:addOption("Edit", playerObj, ContainerLabelsOverlay.openTagDialog, worldObject)
        if visibleLabelData and visibleLabelData.tagText then
            labelSubMenu:addOption("Copy", playerObj, ContainerLabelsOverlay.copyLabel, worldObject)
        end
    end

    if copiedLabelData and copiedLabelData.tagText then
        local pasteOption = labelSubMenu:addOption("Paste", worldObject, nil)
        local pasteSubMenu = ISContextMenu:getNew(labelSubMenu)
        labelSubMenu:addSubMenu(pasteOption, pasteSubMenu)
        pasteSubMenu:addOption("Full Label", playerObj, ContainerLabelsOverlay.pasteLabel, worldObject)
        pasteSubMenu:addOption("Style Only", playerObj, ContainerLabelsOverlay.pasteLabelStyle, worldObject)
    end

    if hasAnyLabel then
        labelSubMenu:addOption("Reset", playerObj, ContainerLabelsOverlay.resetLabelAppearance, worldObject)
        labelSubMenu:addOption("Clear", playerObj, ContainerLabelsOverlay.clearTag, worldObject)
        return
    end

    labelSubMenu:addOption("Set", playerObj, ContainerLabelsOverlay.openTagDialog, worldObject)
end

local function ensureLabelsOverlay()
    if ContainerLabelsOverlay.instance then
        return
    end

    local overlay = ContainerLabelsOverlay:new()
    overlay:initialise()
    overlay:instantiate()
    overlay:addToUIManager()
    ContainerLabelsOverlay.instance = overlay
end

local function onGameStart()
    ensureLabelsOverlay()
    rebuildLoadedObjectRegistry()
end

local function onCreatePlayer()
    ensureLabelsOverlay()
    rebuildLoadedObjectRegistry()
end

local function onObjectAdded(worldObject)
    registerWorldObject(worldObject)
end

local function onLoadGridSquare(square)
    registerLoadedSquare(square)
end

local function onObjectAboutToBeRemoved(worldObject)
    labelRegistry[worldObject] = nil

    if ContainerLabelsOverlay.instance and ContainerLabelsOverlay.instance.visibilityState then
        ContainerLabelsOverlay.instance.visibilityState[worldObject] = nil
    end
end

local function onInitGlobalModData()
    ModData.request(CCLabelRegistry.FACTION_LABELS_KEY)
end

local function onReceiveGlobalModData(module, packet)
    if module ~= CCLabelRegistry.FACTION_LABELS_KEY or not packet then
        return
    end

    local affectedObjectKeys = {}
    collectFactionLabelKeys(ModData.getOrCreate(module), affectedObjectKeys)
    ModData.add(module, packet)
    refreshFactionLabelRegistry(affectedObjectKeys, packet)
end

Events.OnGameStart.Add(onGameStart)
Events.OnCreatePlayer.Add(onCreatePlayer)
Events.OnObjectAdded.Add(onObjectAdded)
Events.LoadGridsquare.Add(onLoadGridSquare)
Events.OnObjectAboutToBeRemoved.Add(onObjectAboutToBeRemoved)
Events.OnFillWorldObjectContextMenu.Add(labelContextMenu)
Events.OnInitGlobalModData.Add(onInitGlobalModData)
Events.OnReceiveGlobalModData.Add(onReceiveGlobalModData)
