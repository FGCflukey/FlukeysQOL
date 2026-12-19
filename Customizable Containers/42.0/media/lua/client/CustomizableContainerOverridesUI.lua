require "ISUI/ISPanelJoypad"
require "ISUI/ISButton"
require "ISUI/ISComboBox"
require "ISUI/ISLabel"
require "ISUI/ISScrollingListBox"
require "ISUI/ISTextEntryBox"
require "ISUI/ISTickBox"
require "ISUI/ISModalDialog"

local OVERRIDES_OPTION = "CustomizableContainers.ContainerOverrides"

local VALUE_OVERRIDE_OPTIONS = {
    Capacity = "CustomizableContainers.CapacityOverrides",
    WeightReduction = "CustomizableContainers.WeightReductionOverrides",
    Weight = "CustomizableContainers.WeightOverrides",
}

local ALL_OVERRIDE_OPTIONS = {
    OVERRIDES_OPTION,
    VALUE_OVERRIDE_OPTIONS.Capacity,
    VALUE_OVERRIDE_OPTIONS.WeightReduction,
    VALUE_OVERRIDE_OPTIONS.Weight,
}

local STAT_COLUMNS = {
    { key = "Capacity", text = "IGUI_CC_Overrides_Capacity", width = 180 },
    { key = "WeightReduction", text = "IGUI_CC_Overrides_WeightReduction", width = 180 },
    { key = "Weight", text = "IGUI_CC_Overrides_Weight", width = 180 },
}

local BLACKLIST_COLUMN = { key = "Blacklist", text = "IGUI_CC_Overrides_Blacklist", width = 120 }

local CONTAINER_PREVIEW_PRESETS = {
    { text = "IGUI_CC_Overrides_Preset_Vanilla", value = 1 },
    { text = "IGUI_CC_Overrides_Preset_WellBalanced", value = 2 },
    { text = "IGUI_CC_Overrides_Preset_Balanced", value = 3 },
}

local STATUS_FILTER_OPTIONS = {
    { text = "IGUI_CC_Overrides_Status_All", value = "All" },
    { text = "IGUI_CC_Overrides_Status_Unmodified", value = "Unmodified" },
    { text = "IGUI_CC_Overrides_Status_Blacklisted", value = "Blacklisted" },
    { text = "IGUI_CC_Overrides_Status_Custom", value = "Custom" },
    { text = "IGUI_CC_Overrides_Status_Configured", value = "Configured" },
}

local CONTAINER_TYPES = {
    { key = "backpack", name = "Backpacks" },
    { key = "bag", name = "Bags" },
    { key = "chestRig", name = "Chest Rigs" },
    { key = "fannyPack", name = "Fanny Packs" },
    { key = "satchel", name = "Satchels" },
    { key = "Misc", name = "Misc Containers" },
}

local VANILLA_ORIGIN = "__vanilla"

local function canonicalType(itemName)
    itemName = tostring(itemName or ""):match("^%s*(.-)%s*$")
    if itemName == "" then
        return nil
    end
    if itemName:find("%.") then
        return itemName
    end

    local scriptItem = ScriptManager.instance:getItem(itemName)
    return scriptItem and scriptItem:getFullName() or ("Base." .. itemName)
end

local function parseList(value)
    local result = {}
    for fullType in tostring(value or ""):gmatch("[^;]+") do
        fullType = fullType:match("^%s*(.-)%s*$")
        if fullType ~= "" then
            result[canonicalType(fullType)] = true
        end
    end
    return result
end

local function parseOverrides(value, stat)
    local result = {}
    for entry in tostring(value or ""):gmatch("[^;]+") do
        local itemName, rawValue = entry:match("^%s*([^=]+)%s*=%s*(.-)%s*$")
        local fullType = canonicalType(itemName)
        local number = rawValue and tonumber(rawValue) or nil
        if fullType and number ~= nil then
            if stat == "Capacity" or stat == "WeightReduction" then
                number = math.floor(number + 0.5)
            end
            result[fullType] = number
        end
    end
    return result
end

local function serializeList(values)
    local entries = {}
    for fullType, selected in pairs(values) do
        if selected then
            table.insert(entries, fullType)
        end
    end
    table.sort(entries)
    return table.concat(entries, ";")
end

local function formatNumber(value)
    if value == nil then
        return ""
    end
    if math.floor(value) == value then
        return tostring(math.floor(value))
    end

    local text = string.format("%.3f", value)
    text = text:gsub("0+$", ""):gsub("%.$", "")
    return text
end

local function serializeOverrides(values)
    local entries = {}
    for fullType, value in pairs(values) do
        if value ~= nil then
            table.insert(entries, fullType .. "=" .. formatNumber(value))
        end
    end
    table.sort(entries)
    return table.concat(entries, ";")
end

local LOCAL_OVERRIDE_PRESET_FILE = "CC_OverridePresets.json"

local JSON_NULL = {}
local JSON_ESCAPES = {
    ["\\"] = "\\\\",
    ["\""] = "\\\"",
    ["\b"] = "\\b",
    ["\f"] = "\\f",
    ["\n"] = "\\n",
    ["\r"] = "\\r",
    ["\t"] = "\\t",
}
local JSON_UNESCAPES = {
    ["\\"] = "\\",
    ["\""] = "\"",
    ["/"] = "/",
    b = "\b",
    f = "\f",
    n = "\n",
    r = "\r",
    t = "\t",
}

local function jsonSkipWhitespace(text, index)
    while index <= #text do
        local byte = text:byte(index)
        if byte == 32 or byte == 9 or byte == 10 or byte == 13 then
            index = index + 1
        else
            break
        end
    end
    return index
end

local function jsonCodepointToUtf8(codepoint)
    if codepoint < 0x80 then
        return string.char(codepoint)
    elseif codepoint < 0x800 then
        return string.char(
            0xC0 + math.floor(codepoint / 0x40),
            0x80 + (codepoint % 0x40)
        )
    elseif codepoint < 0x10000 then
        return string.char(
            0xE0 + math.floor(codepoint / 0x1000),
            0x80 + (math.floor(codepoint / 0x40) % 0x40),
            0x80 + (codepoint % 0x40)
        )
    end
    return string.char(
        0xF0 + math.floor(codepoint / 0x40000),
        0x80 + (math.floor(codepoint / 0x1000) % 0x40),
        0x80 + (math.floor(codepoint / 0x40) % 0x40),
        0x80 + (codepoint % 0x40)
    )
end

local function jsonParseString(text, index)
    if text:sub(index, index) ~= "\"" then
        return nil, index
    end

    index = index + 1
    local characters = {}
    while index <= #text do
        local character = text:sub(index, index)
        if character == "\"" then
            return table.concat(characters), index + 1
        end

        if character == "\\" then
            index = index + 1
            local escaped = text:sub(index, index)
            local replacement = JSON_UNESCAPES[escaped]
            if replacement then
                table.insert(characters, replacement)
                index = index + 1
            elseif escaped == "u" then
                local hex = text:sub(index + 1, index + 4)
                if #hex ~= 4 or not hex:match("^%x%x%x%x$") then
                    return nil, index
                end
                table.insert(characters, jsonCodepointToUtf8(tonumber(hex, 16)))
                index = index + 5
            else
                return nil, index
            end
        else
            if character:byte() < 32 then
                return nil, index
            end
            table.insert(characters, character)
            index = index + 1
        end
    end

    return nil, index
end

local jsonParseValue

local function jsonParseArray(text, index)
    if text:sub(index, index) ~= "[" then
        return nil, index
    end

    local result = {}
    index = jsonSkipWhitespace(text, index + 1)
    if text:sub(index, index) == "]" then
        return result, index + 1
    end

    while index <= #text do
        local value
        value, index = jsonParseValue(text, index)
        if value == nil then
            return nil, index
        end
        table.insert(result, value)

        index = jsonSkipWhitespace(text, index)
        local separator = text:sub(index, index)
        if separator == "]" then
            return result, index + 1
        elseif separator ~= "," then
            return nil, index
        end
        index = jsonSkipWhitespace(text, index + 1)
    end

    return nil, index
end

local function jsonParseObject(text, index)
    if text:sub(index, index) ~= "{" then
        return nil, index
    end

    local result = {}
    index = jsonSkipWhitespace(text, index + 1)
    if text:sub(index, index) == "}" then
        return result, index + 1
    end

    while index <= #text do
        local key
        key, index = jsonParseString(text, index)
        if key == nil then
            return nil, index
        end

        index = jsonSkipWhitespace(text, index)
        if text:sub(index, index) ~= ":" then
            return nil, index
        end
        index = jsonSkipWhitespace(text, index + 1)

        local value
        value, index = jsonParseValue(text, index)
        if value == nil then
            return nil, index
        end
        result[key] = value

        index = jsonSkipWhitespace(text, index)
        local separator = text:sub(index, index)
        if separator == "}" then
            return result, index + 1
        elseif separator ~= "," then
            return nil, index
        end
        index = jsonSkipWhitespace(text, index + 1)
    end

    return nil, index
end

jsonParseValue = function(text, index)
    index = jsonSkipWhitespace(text, index)
    local first = text:sub(index, index)
    if first == "\"" then
        return jsonParseString(text, index)
    elseif first == "{" then
        return jsonParseObject(text, index)
    elseif first == "[" then
        return jsonParseArray(text, index)
    elseif text:sub(index, index + 3) == "true" then
        return true, index + 4
    elseif text:sub(index, index + 4) == "false" then
        return false, index + 5
    elseif text:sub(index, index + 3) == "null" then
        return JSON_NULL, index + 4
    end

    local numberText = text:match("%-?%d+%.?%d*", index)
    if numberText and numberText ~= "" then
        return tonumber(numberText), index + #numberText
    end
    return nil, index
end

local function jsonDecode(text)
    local value, index = jsonParseValue(text, 1)
    if value == nil then
        return nil
    end
    index = jsonSkipWhitespace(text, index)
    if index <= #text then
        return nil
    end
    return value
end

local function jsonEncodeString(value)
    local text = tostring(value or "")
    text = text:gsub("[\\\"\b\f\n\r\t]", function(character)
        return JSON_ESCAPES[character]
    end)
    return "\"" .. text .. "\""
end

local function copyValues(values)
    local result = {}
    for fullType, value in pairs(values or {}) do
        result[fullType] = value
    end
    return result
end

local function normalizeOverridePresetName(name)
    name = tostring(name or ""):match("^%s*(.-)%s*$")
    if name == "" or #name > 48 or name:find("[\r\n\t]") then
        return nil
    end
    return name
end

local function findLocalOverridePreset(presets, presetName)
    local normalized = normalizeOverridePresetName(presetName)
    if not normalized then
        return nil
    end

    local wantedKey = string.lower(normalized)
    for existingName in pairs(presets or {}) do
        if string.lower(existingName) == wantedKey then
            return existingName
        end
    end
    return nil
end

local function readLocalOverridePresets()
    local presets = {}
    local reader = getFileReader(LOCAL_OVERRIDE_PRESET_FILE, false)
    if not reader then
        return presets
    end

    local lines = {}
    while true do
        local line = reader:readLine()
        if line == nil then
            break
        end
        table.insert(lines, line)
    end
    reader:close()

    local document = jsonDecode(table.concat(lines, "\n"))
    if type(document) ~= "table" or document.version ~= 1 or type(document.presets) ~= "table" then
        return presets
    end

    for name, storedPreset in pairs(document.presets) do
        name = normalizeOverridePresetName(name)
        if name and type(storedPreset) == "table" then
            local blacklist = {}
            for _, fullType in ipairs(storedPreset.blacklist or {}) do
                local canonical = type(fullType) == "string" and canonicalType(fullType) or nil
                if canonical then
                    blacklist[canonical] = true
                end
            end

            local function readValueMap(storedValues, stat)
                local values = {}
                if type(storedValues) ~= "table" then
                    return values
                end
                for fullType, rawValue in pairs(storedValues) do
                    local canonical = type(fullType) == "string" and canonicalType(fullType) or nil
                    local value = tonumber(rawValue)
                    if canonical and value ~= nil then
                        if stat == "Capacity" or stat == "WeightReduction" then
                            value = math.floor(value + 0.5)
                        end
                        values[canonical] = value
                    end
                end
                return values
            end

            presets[name] = {
                blacklist = blacklist,
                Capacity = readValueMap(storedPreset.capacity, "Capacity"),
                WeightReduction = readValueMap(storedPreset.weightReduction, "WeightReduction"),
                Weight = readValueMap(storedPreset.weight, "Weight"),
            }
        end
    end

    return presets
end

local function writeLocalOverridePresets(presets)
    local writer = getFileWriter(LOCAL_OVERRIDE_PRESET_FILE, false, false)
    if not writer then
        return false
    end

    local names = {}
    for name in pairs(presets or {}) do
        table.insert(names, name)
    end
    table.sort(names, function(a, b)
        local aLower = string.lower(a)
        local bLower = string.lower(b)
        if aLower == bLower then
            return a < b
        end
        return aLower < bLower
    end)

    local function encodeBlacklist(values)
        local entries = {}
        for fullType, selected in pairs(values or {}) do
            if selected then
                table.insert(entries, jsonEncodeString(fullType))
            end
        end
        table.sort(entries)
        return "[" .. table.concat(entries, ", ") .. "]"
    end

    local function encodeValues(values, indent)
        local keys = {}
        for fullType, value in pairs(values or {}) do
            if value ~= nil then
                table.insert(keys, fullType)
            end
        end
        table.sort(keys)
        if #keys == 0 then
            return "{}"
        end

        local entries = {}
        for _, fullType in ipairs(keys) do
            table.insert(entries, indent .. "  " .. jsonEncodeString(fullType) .. ": " .. formatNumber(values[fullType]))
        end
        return "{\r\n" .. table.concat(entries, ",\r\n") .. "\r\n" .. indent .. "}"
    end

    local lines = {
        "{",
        "  \"version\": 1,",
        "  \"presets\": {",
    }
    for index, name in ipairs(names) do
        local preset = presets[name]
        local suffix = index < #names and "," or ""
        table.insert(lines, "    " .. jsonEncodeString(name) .. ": {")
        table.insert(lines, "      \"blacklist\": " .. encodeBlacklist(preset.blacklist) .. ",")
        table.insert(lines, "      \"capacity\": " .. encodeValues(preset.Capacity, "      ") .. ",")
        table.insert(lines, "      \"weightReduction\": " .. encodeValues(preset.WeightReduction, "      ") .. ",")
        table.insert(lines, "      \"weight\": " .. encodeValues(preset.Weight, "      "))
        table.insert(lines, "    }" .. suffix)
    end
    table.insert(lines, "  }")
    table.insert(lines, "}")

    writer:write(table.concat(lines, "\r\n"))
    writer:close()
    return true
end

local function saveLocalOverridePreset(presetName, presetData)
    local name = normalizeOverridePresetName(presetName)
    if not name or type(presetData) ~= "table" then
        return false
    end

    local presets = readLocalOverridePresets()
    local existingName = findLocalOverridePreset(presets, name)
    if existingName then
        presets[existingName] = nil
    end

    presets[name] = {
        blacklist = copyValues(presetData.blacklist),
        Capacity = copyValues(presetData.Capacity),
        WeightReduction = copyValues(presetData.WeightReduction),
        Weight = copyValues(presetData.Weight),
    }
    return writeLocalOverridePresets(presets)
end

local function deleteLocalOverridePreset(presetName)
    local presets = readLocalOverridePresets()
    local existingName = findLocalOverridePreset(presets, presetName)
    if not existingName then
        return false
    end

    presets[existingName] = nil
    return writeLocalOverridePresets(presets)
end

local CCContainerOverridesWindow = ISPanelJoypad:derive("CCContainerOverridesWindow")

local CCContainerOverrideDialog = ISPanelJoypad:derive("CCContainerOverrideDialog")

local CCContainerOverridePresetDialog = ISPanelJoypad:derive("CCContainerOverridePresetDialog")
local CCContainerOverridePresetNameDialog = ISPanelJoypad:derive("CCContainerOverridePresetNameDialog")

function CCContainerOverridePresetDialog:createChildren()
    local padding = 12
    local buttonWidth = 100
    local listY = 38
    local footerGap = 8
    local listHeight = self.height - listY - padding - self.buttonHeight - footerGap

    self.presetList = ISScrollingListBox:new(padding, listY, self.width - padding * 2, listHeight)
    self.presetList:initialise()
    self.presetList:instantiate()
    self.presetList:setFont(UIFont.Small, 2)
    self.presetList.itemheight = math.max(self.presetList.itemheight, getTextManager():getFontHeight(UIFont.Small) + 10)
    self.presetList.drawBorder = true
    self.presetList.ownerDialog = self
    self.presetList:setOnMouseDownFunction(self, CCContainerOverridePresetDialog.onPresetListSelectionChanged)
    self.presetList:setOnMouseDoubleClick(self, CCContainerOverridePresetDialog.onPresetListDoubleClick)
    self:addChild(self.presetList)

    local buttonY = self.height - padding - self.buttonHeight
    local buttonX = padding
    local buttons = {
        { internal = "SAVE", text = "IGUI_CC_Overrides_Preset_Save" },
        { internal = "LOAD", text = "IGUI_CC_Overrides_Preset_Load" },
        { internal = "RENAME", text = "IGUI_CC_Overrides_Preset_Rename" },
        { internal = "DELETE", text = "IGUI_CC_Overrides_Preset_Delete" },
        { internal = "CLOSE", text = "UI_btn_close" },
    }
    for _, definition in ipairs(buttons) do
        local button = ISButton:new(buttonX, buttonY, buttonWidth, self.buttonHeight, getText(definition.text), self, CCContainerOverridePresetDialog.onButtonClick)
        button.internal = definition.internal
        button:initialise()
        button:instantiate()
        if definition.internal == "CLOSE" or definition.internal == "DELETE" then
            button:enableCancelColor()
        end
        self:addChild(button)
        buttonX = buttonX + buttonWidth + 8
    end

    self:refreshPresetList()
end

function CCContainerOverridePresetDialog:getSelectedPresetName()
    if not self.presetList or self.presetList.selected < 1 then
        return nil
    end

    local item = self.presetList.items[self.presetList.selected]
    return item and item.item or nil
end

function CCContainerOverridePresetDialog:refreshPresetList(selectedName)
    self.overridePresets = readLocalOverridePresets()
    local names = {}
    for name in pairs(self.overridePresets) do
        table.insert(names, name)
    end
    table.sort(names, function(a, b)
        local aLower = string.lower(a)
        local bLower = string.lower(b)
        if aLower == bLower then
            return a < b
        end
        return aLower < bLower
    end)

    local resolvedSelection = findLocalOverridePreset(self.overridePresets, selectedName)
    self.presetList:clear()
    self.presetList.selected = -1
    for _, name in ipairs(names) do
        self.presetList:addItem(name, name)
    end

    if #names > 0 then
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

function CCContainerOverridePresetDialog:openNameDialog(mode)
    if self.nameDialog then
        self.nameDialog:close()
    end

    local originalName = mode == "RENAME" and self:getSelectedPresetName() or nil
    if mode == "RENAME" and not originalName then
        return
    end

    local dialog = CCContainerOverridePresetNameDialog:new(self, mode, originalName)
    dialog:initialise()
    dialog:instantiate()
    dialog:setCapture(true)
    dialog:addToUIManager()
    dialog:setAlwaysOnTop(true)
    dialog:bringToTop()
    self.nameDialog = dialog
    if dialog.nameEntry then
        dialog.nameEntry:focus()
    end
end

function CCContainerOverridePresetDialog:confirmLoadPreset()
    local presetName = self:getSelectedPresetName()
    if not presetName then
        return
    end

    self.pendingLoadPresetName = presetName
    local modal = ISModalDialog:new(
        self.x + (self.width / 2) - 200,
        self.y + (self.height / 2) - 60,
        400,
        120,
        getText("IGUI_CC_Overrides_Preset_LoadConfirm", presetName),
        true,
        self,
        CCContainerOverridePresetDialog.onLoadConfirmed
    )
    modal:initialise()
    modal:setAlwaysOnTop(true)
    modal:addToUIManager()
    modal:bringToTop()
end

function CCContainerOverridePresetDialog:onLoadConfirmed(button)
    local presetName = self.pendingLoadPresetName
    self.pendingLoadPresetName = nil
    if button.internal ~= "YES" or not presetName then
        return
    end

    local preset = self.overridePresets and self.overridePresets[presetName] or nil
    if preset then
        self.owner:applyOverridePresetData(preset)
        self:close()
    end
end

function CCContainerOverridePresetDialog:confirmDeletePreset()
    local presetName = self:getSelectedPresetName()
    if not presetName then
        return
    end

    self.pendingDeletePresetName = presetName
    local modal = ISModalDialog:new(
        self.x + (self.width / 2) - 190,
        self.y + (self.height / 2) - 60,
        380,
        120,
        getText("IGUI_CC_Overrides_Preset_DeleteConfirm", presetName),
        true,
        self,
        CCContainerOverridePresetDialog.onDeleteConfirmed
    )
    modal:initialise()
    modal:setAlwaysOnTop(true)
    modal:addToUIManager()
    modal:bringToTop()
end

function CCContainerOverridePresetDialog:onDeleteConfirmed(button)
    local presetName = self.pendingDeletePresetName
    self.pendingDeletePresetName = nil
    if button.internal ~= "YES" or not presetName then
        return
    end

    if deleteLocalOverridePreset(presetName) then
        self:refreshPresetList()
    end
end

function CCContainerOverridePresetDialog:onButtonPress(button)
    if button.internal == "SAVE" then
        self:openNameDialog("SAVE")
    elseif button.internal == "LOAD" then
        self:confirmLoadPreset()
    elseif button.internal == "RENAME" then
        self:openNameDialog("RENAME")
    elseif button.internal == "DELETE" then
        self:confirmDeletePreset()
    elseif button.internal == "CLOSE" then
        self:close()
    end
end

function CCContainerOverridePresetDialog:onPresetListDoubleClicked()
    self:confirmLoadPreset()
end

function CCContainerOverridePresetDialog.onPresetListDoubleClick(target)
    target:onPresetListDoubleClicked()
end

function CCContainerOverridePresetDialog.onPresetListSelectionChanged()
end

function CCContainerOverridePresetDialog.onButtonClick(target, button)
    target:onButtonPress(button)
end

function CCContainerOverridePresetDialog:prerender()
    self:drawRect(0, 0, self.width, self.height, self.backgroundColor.a, self.backgroundColor.r, self.backgroundColor.g, self.backgroundColor.b)
    self:drawRectBorder(0, 0, self.width, self.height, self.borderColor.a, self.borderColor.r, self.borderColor.g, self.borderColor.b)
    self:drawTextCentre(getText("IGUI_CC_Overrides_Preset_Title"), self.width / 2, 8, 1, 1, 1, 1, UIFont.Small)
end

function CCContainerOverridePresetDialog:close()
    if self.nameDialog then
        self.nameDialog:close()
        self.nameDialog = nil
    end
    if self.owner and self.owner.presetDialog == self then
        self.owner.presetDialog = nil
    end
    self:setCapture(false)
    self:setVisible(false)
    self:removeFromUIManager()
end

function CCContainerOverridePresetDialog:new(owner)
    local width = 560
    local height = 340
    local screenWidth = getCore():getScreenWidth()
    local screenHeight = getCore():getScreenHeight()
    local x = math.floor((screenWidth - width) / 2)
    local y = math.floor((screenHeight - height) / 2)
    if owner then
        x = math.max(8, math.min(screenWidth - width - 8, owner.x + math.floor((owner.width - width) / 2)))
        y = math.max(8, math.min(screenHeight - height - 8, owner.y + math.floor((owner.height - height) / 2)))
    end

    local o = ISPanelJoypad.new(self, x, y, width, height)
    o.backgroundColor = { r = 0, g = 0, b = 0, a = 0.97 }
    o.borderColor = { r = 0.4, g = 0.4, b = 0.4, a = 1 }
    o.moveWithMouse = true
    o.owner = owner
    o.buttonHeight = getTextManager():getFontHeight(UIFont.Small) + 8
    o.nameDialog = nil
    o.pendingLoadPresetName = nil
    o.pendingDeletePresetName = nil
    return o
end

function CCContainerOverridePresetNameDialog:createChildren()
    local padding = 12
    local buttonWidth = 92
    local rowWidth = self.width - padding * 2

    self.nameEntry = ISTextEntryBox:new(self.originalPresetName or "", padding, 48, rowWidth, self.entryHeight)
    self.nameEntry:initialise()
    self.nameEntry:instantiate()
    self.nameEntry:setPlaceholderText(getText("IGUI_CC_Overrides_Preset_NamePlaceholder"))
    self.nameEntry.onTextChangeFunction = CCContainerOverridePresetNameDialog.onNameEntryTextChanged
    self.nameEntry.target = self
    self:addChild(self.nameEntry)

    self.primaryButton = ISButton:new(self.width - padding - buttonWidth * 2 - 8, self.buttonY, buttonWidth, self.buttonHeight, "", self, CCContainerOverridePresetNameDialog.onButtonClick)
    self.primaryButton.internal = "PRIMARY"
    self.primaryButton:initialise()
    self.primaryButton:instantiate()
    self:addChild(self.primaryButton)

    self.cancelButton = ISButton:new(self.width - padding - buttonWidth, self.buttonY, buttonWidth, self.buttonHeight, getText("UI_btn_cancel"), self, CCContainerOverridePresetNameDialog.onButtonClick)
    self.cancelButton.internal = "CANCEL"
    self.cancelButton:initialise()
    self.cancelButton:instantiate()
    self.cancelButton:enableCancelColor()
    self:addChild(self.cancelButton)

    self:updatePrimaryButtonState()
end

function CCContainerOverridePresetNameDialog:updatePrimaryButtonState()
    local currentText = self.nameEntry:getInternalText() or ""
    local name = normalizeOverridePresetName(currentText)
    local existingName = findLocalOverridePreset(readLocalOverridePresets(), name)
    local originalName = self.originalPresetName
    local samePreset = existingName and originalName and string.lower(existingName) == string.lower(originalName)
    local hasName = name ~= nil

    self.nameEntry:setValid(hasName or currentText == "")
    self.primaryButton:setEnable(hasName)
    if existingName and not samePreset then
        self.primaryButton:setTitle(getText("IGUI_CC_Overrides_Preset_Overwrite"))
        self.primaryButton:enableCancelColor()
        self.showOverwriteWarning = true
    else
        self.primaryButton:setTitle(getText(self.mode == "SAVE" and "IGUI_CC_Overrides_Preset_Save" or "IGUI_CC_Overrides_Preset_Rename"))
        self.primaryButton:enableAcceptColor()
        self.showOverwriteWarning = false
    end
end

function CCContainerOverridePresetNameDialog:onNameEntryChanged()
    self:updatePrimaryButtonState()
end

function CCContainerOverridePresetNameDialog:onButtonPress(button)
    if button.internal == "CANCEL" then
        self:close()
        return
    end

    local name = normalizeOverridePresetName(self.nameEntry:getInternalText() or "")
    if not name then
        self.nameEntry:setValid(false)
        return
    end

    if self.mode == "SAVE" then
        if not saveLocalOverridePreset(name, self.owner:makeOverridePresetData()) then
            self.nameEntry:setValid(false)
            return
        end
        self.manager:refreshPresetList(name)
    else
        local presets = readLocalOverridePresets()
        local originalName = findLocalOverridePreset(presets, self.originalPresetName)
        local originalData = originalName and presets[originalName] or nil
        if not originalData or not saveLocalOverridePreset(name, originalData) then
            self.nameEntry:setValid(false)
            return
        end
        if not originalName or string.lower(originalName) ~= string.lower(name) then
            deleteLocalOverridePreset(originalName)
        end
        self.manager:refreshPresetList(name)
    end
    self:close()
end

function CCContainerOverridePresetNameDialog:prerender()
    self:drawRect(0, 0, self.width, self.height, self.backgroundColor.a, self.backgroundColor.r, self.backgroundColor.g, self.backgroundColor.b)
    self:drawRectBorder(0, 0, self.width, self.height, self.borderColor.a, self.borderColor.r, self.borderColor.g, self.borderColor.b)
    self:drawTextCentre(getText(self.mode == "SAVE" and "IGUI_CC_Overrides_Preset_SaveTitle" or "IGUI_CC_Overrides_Preset_RenameTitle"), self.width / 2, 8, 1, 1, 1, 1, UIFont.Small)
    self:drawText(getText("IGUI_CC_Overrides_Preset_Name"), 12, 30, 1, 1, 1, 1, UIFont.Small)
    if self.showOverwriteWarning then
        self:drawText(getText("IGUI_CC_Overrides_Preset_OverwriteWarning"), 12, 82, 0.95, 0.4, 0.4, 1, UIFont.Small)
    end
end

function CCContainerOverridePresetNameDialog:close()
    if self.manager and self.manager.nameDialog == self then
        self.manager.nameDialog = nil
    end
    if self.nameEntry then
        self.nameEntry:unfocus()
    end
    self:setCapture(false)
    self:setVisible(false)
    self:removeFromUIManager()
end

function CCContainerOverridePresetNameDialog.onNameEntryTextChanged(target)
    target:onNameEntryChanged()
end

function CCContainerOverridePresetNameDialog.onButtonClick(target, button)
    target:onButtonPress(button)
end

function CCContainerOverridePresetNameDialog:new(manager, mode, originalPresetName)
    local width = 360
    local height = 150
    local screenWidth = getCore():getScreenWidth()
    local screenHeight = getCore():getScreenHeight()
    local x = math.floor((screenWidth - width) / 2)
    local y = math.floor((screenHeight - height) / 2)
    if manager then
        x = math.max(8, math.min(screenWidth - width - 8, manager.x + math.floor((manager.width - width) / 2)))
        y = math.max(8, math.min(screenHeight - height - 8, manager.y + math.floor((manager.height - height) / 2)))
    end

    local o = ISPanelJoypad.new(self, x, y, width, height)
    o.backgroundColor = { r = 0, g = 0, b = 0, a = 0.97 }
    o.borderColor = { r = 0.4, g = 0.4, b = 0.4, a = 1 }
    o.moveWithMouse = true
    o.manager = manager
    o.owner = manager and manager.owner or nil
    o.mode = mode
    o.originalPresetName = originalPresetName
    o.entryHeight = getTextManager():getFontHeight(UIFont.Small) + 10
    o.buttonHeight = getTextManager():getFontHeight(UIFont.Small) + 8
    o.buttonY = height - o.buttonHeight - 12
    o.showOverwriteWarning = false
    return o
end

function CCContainerOverrideDialog:createChildren()
    local padding = 16
    local controlHeight = 28
    local labelHeight = getTextManager():getFontHeight(UIFont.Small)
    local rowHeight = 42
    local rowY = 58
    local valueX = self.width - padding - 110
    local originalX = 250

    self.rows = {}
    for _, stat in ipairs(STAT_COLUMNS) do
        local override = self.item.valueOverrides[stat.key]
        local row = {}

        row.label = ISLabel:new(padding, rowY + 4, labelHeight, getText(stat.text), 1, 1, 1, 1, UIFont.Small, true)
        row.label:initialise()
        self:addChild(row.label)

        local referenceText = self.owner:getReferenceLabel(self.item, stat.key)
        row.reference = ISLabel:new(originalX, rowY + 4, labelHeight,
            referenceText,
            0.7, 0.7, 0.7, 1, UIFont.Small, true)
        row.reference:initialise()
        row.reference:setVisible(referenceText ~= "")
        self:addChild(row.reference)

        row.checkbox = ISTickBox:new(132, rowY, 104, controlHeight, "", self, self.onOverrideChanged, stat.key)
        row.checkbox:initialise()
        row.checkbox:addOption(getText("IGUI_CC_Overrides_Override"))
        row.checkbox:setSelected(1, override ~= nil)
        self:addChild(row.checkbox)

        local previewValue = self.owner:getPreviewValue(self.item, stat.key)
        row.entry = ISTextEntryBox:new(
            formatNumber(override ~= nil and override or previewValue),
            valueX,
            rowY,
            self.width - padding - valueX,
            controlHeight
        )
        row.entry:initialise()
        row.entry:instantiate()
        row.entry:setOnlyNumbers(false)
        row.entry:setEditable(override ~= nil)
        row.entry.onCommandEntered = function()
            self:onApply()
        end
        self:addChild(row.entry)

        self.rows[stat.key] = row
        rowY = rowY + rowHeight
    end

    self.error = ISLabel:new(padding, rowY + 2, labelHeight, getText("IGUI_CC_Overrides_InvalidValue"), 1, 0.35, 0.35, 1, UIFont.Small, true)
    self.error:initialise()
    self.error:setVisible(false)
    self:addChild(self.error)

    local buttonY = self.height - padding - controlHeight
    self.accept = ISButton:new(self.width - padding - 92, buttonY, 92, controlHeight, getText("UI_btn_accept"), self, self.onApply)
    self.accept:initialise()
    self.accept:instantiate()
    self.accept:enableAcceptColor()
    self:addChild(self.accept)

    self.cancel = ISButton:new(self.accept:getX() - 100, buttonY, 92, controlHeight, getText("UI_btn_cancel"), self, self.onCancel)
    self.cancel:initialise()
    self.cancel:instantiate()
    self.cancel:enableCancelColor()
    self:addChild(self.cancel)

    self.reset = ISButton:new(padding, buttonY, 150, controlHeight, getText("IGUI_CC_Overrides_ResetThis"), self, self.onResetThisContainer)
    self.reset:initialise()
    self.reset:instantiate()
    self.reset:enableCancelColor()
    self:addChild(self.reset)
end

function CCContainerOverrideDialog:onOverrideChanged(index, selected, stat)
    local row = self.rows[stat]
    if not row then
        return
    end

    local enabled = row.checkbox:isSelected(1)
    row.entry:setEditable(enabled)
    if enabled and row.entry:getInternalText() == "" then
        row.entry:setText(formatNumber(self.owner:getPreviewValue(self.item, stat)))
    end
end

function CCContainerOverrideDialog:onApply()
    local fullType = self.item.fullType

    local pending = {}
    for _, stat in ipairs(STAT_COLUMNS) do
        local row = self.rows[stat.key]
        if row.checkbox:isSelected(1) then
            local value = tonumber(row.entry:getInternalText())
            if value == nil then
                self.error:setVisible(true)
                return
            end
            if stat.key == "Capacity" or stat.key == "WeightReduction" then
                value = math.floor(value + 0.5)
            end
            pending[stat.key] = value
        end
    end

    for _, stat in ipairs(STAT_COLUMNS) do
        local value = pending[stat.key]
        if value ~= nil then
            self.owner.valueOverrides[stat.key][fullType] = value
            self.owner.blacklist[fullType] = nil
        else
            self.owner.valueOverrides[stat.key][fullType] = nil
        end
    end

    self.owner:syncItemState(self.item)
    self.owner:refreshList()
    self:close()
end

function CCContainerOverrideDialog:onCancel()
    self:close()
end

function CCContainerOverrideDialog:onResetThisContainer()
    local modal = ISModalDialog:new(
        self.x + (self.width / 2) - 190,
        self.y + (self.height / 2) - 60,
        380,
        120,
        getText("IGUI_CC_Overrides_ResetThisConfirm"),
        true,
        self,
        CCContainerOverrideDialog.onResetThisContainerConfirmed
    )
    modal:initialise()
    modal:setAlwaysOnTop(true)
    modal:addToUIManager()
    modal:bringToTop()
end

function CCContainerOverrideDialog:onResetThisContainerConfirmed(button)
    if button.internal ~= "YES" then
        return
    end

    local fullType = self.item.fullType
    self.owner.blacklist[fullType] = nil
    for _, stat in ipairs(STAT_COLUMNS) do
        self.owner.valueOverrides[stat.key][fullType] = nil
    end
    self.owner:syncItemState(self.item)
    self.owner:refreshList()
    self:close()
end

function CCContainerOverrideDialog:close()
    self:setCapture(false)
    self:setVisible(false)
    self:removeFromUIManager()
end

function CCContainerOverrideDialog:prerender()
    ISPanelJoypad.prerender(self)
    self:drawTextCentre(getText("IGUI_CC_Overrides_Edit", self.item.displayName or self.item.fullType), self.width / 2, 10, 1, 1, 1, 1, UIFont.Large)
    local sourceText
    if self.item.originID == VANILLA_ORIGIN then
        sourceText = getText("IGUI_CC_Overrides_VanillaItem")
    else
        sourceText = getText("IGUI_CC_Overrides_FromMod", self.item.originName or self.item.originID)
    end
    self:drawTextCentre(sourceText, self.width / 2, 32, 0.75, 0.75, 0.75, 1, UIFont.Small)
end

function CCContainerOverrideDialog:new(x, y, width, height, owner, item)
    local o = ISPanelJoypad.new(self, x, y, width, height)
    o.backgroundColor = { r = 0, g = 0, b = 0, a = 0.97 }
    o.borderColor = { r = 0.4, g = 0.4, b = 0.4, a = 1 }
    o.moveWithMouse = false
    o.owner = owner
    o.item = item
    return o
end

function CCContainerOverridesWindow:buildItems()
    local activeMods = {}
    local activated = getActivatedMods()
    for i = 0, activated:size() - 1 do
        activeMods[activated:get(i)] = true
    end

    local seen = {}
    local origins = {}
    local items = {}

    for _, source in ipairs(_CCSupportedContainerSources or {}) do
        if not source.modID or activeMods[source.modID] then
            local originID = source.modID or VANILLA_ORIGIN
            local modInfo = source.modID and getModInfoByID(source.modID) or nil
            local originName = modInfo and modInfo:getName() or (source.modID or getText("IGUI_CC_Overrides_Vanilla"))

            for _, containerType in ipairs(CONTAINER_TYPES) do
                local containerTable = source[containerType.key]
                if containerTable then
                    for _, container in ipairs(containerTable) do
                        local scriptItem = ScriptManager.instance:getItem(container.ItemName)
                        if scriptItem then
                            local fullType = scriptItem:getFullName()
                            if not seen[fullType] then
                                local definition = CCGetContainerDefinition and CCGetContainerDefinition(fullType) or nil
                                if not definition and CCRegisterContainerDefinition then
                                    definition = CCRegisterContainerDefinition(container)
                                end
                                seen[fullType] = true
                                origins[originID] = originName
                                local original = {
                                    Capacity = definition and definition.Capacity or tonumber(scriptItem.capacity),
                                    WeightReduction = definition and definition.WeightReduction or tonumber(scriptItem.weightReduction),
                                    Weight = definition and definition.Weight or tonumber(scriptItem.actualWeight),
                                }
                                table.insert(items, {
                                    displayName = scriptItem:getDisplayName(),
                                    fullType = fullType,
                                    containerType = containerType.name,
                                    originID = originID,
                                    originName = originName,
                                    original = original,
                                    presets = {
                                        Capacity = {
                                            [1] = tonumber(container.Capacity) or original.Capacity,
                                            [2] = tonumber(container.CapacityWB) or original.Capacity,
                                            [3] = tonumber(container.CapacityB) or original.Capacity,
                                        },
                                        WeightReduction = {
                                            [1] = tonumber(container.WeightReduction) or original.WeightReduction,
                                            [2] = tonumber(container.WeightReductionWB) or original.WeightReduction,
                                            [3] = tonumber(container.WeightReductionB) or original.WeightReduction,
                                        },
                                    },
                                    blacklisted = self.blacklist[fullType] == true,
                                    valueOverrides = {
                                        Capacity = self.valueOverrides.Capacity[fullType],
                                        WeightReduction = self.valueOverrides.WeightReduction[fullType],
                                        Weight = self.valueOverrides.Weight[fullType],
                                    },
                                })
                            end
                        end
                    end
                end
            end
        end
    end

    table.sort(items, function(a, b)
        local aName = string.lower(a.displayName or a.fullType)
        local bName = string.lower(b.displayName or b.fullType)
        if aName == bName then
            return a.fullType < b.fullType
        end
        return aName < bName
    end)

    self.allItems = items
    self.origins = {}
    if origins[VANILLA_ORIGIN] then
        table.insert(self.origins, { id = VANILLA_ORIGIN, name = origins[VANILLA_ORIGIN] })
        origins[VANILLA_ORIGIN] = nil
    end
    local modOrigins = {}
    for originID, originName in pairs(origins) do
        table.insert(modOrigins, { id = originID, name = originName })
    end
    table.sort(modOrigins, function(a, b)
        return string.lower(a.name) < string.lower(b.name)
    end)
    for _, origin in ipairs(modOrigins) do
        table.insert(self.origins, origin)
    end
end

function CCContainerOverridesWindow:syncItemState(item)
    item.blacklisted = self.blacklist[item.fullType] == true
    for _, stat in ipairs(STAT_COLUMNS) do
        item.valueOverrides[stat.key] = self.valueOverrides[stat.key][item.fullType]
    end
end

function CCContainerOverridesWindow:getPreviewValue(item, stat)
    if stat == "Weight" then
        return item.original.Weight
    end

    local presetValues = item.presets[stat]
    return presetValues and (presetValues[self.previewPreset] or presetValues[1]) or item.original[stat]
end

function CCContainerOverridesWindow:getReferenceLabel(item, stat)
    if self.previewPreset == 1 and item.valueOverrides[stat] == nil then
        return ""
    end

    return getText("IGUI_CC_Overrides_VanillaValue", formatNumber(item.original[stat]))
end

function CCContainerOverridesWindow:getStatDisplay(item, stat)
    local override = item.valueOverrides[stat.key]
    if override ~= nil then
        return getText("IGUI_CC_Overrides_Custom", formatNumber(override)), 0.35, 0.95, 0.45
    end
    return formatNumber(self:getPreviewValue(item, stat.key)), 0.85, 0.85, 0.85
end

function CCContainerOverridesWindow:makeOverridePresetData()
    return {
        blacklist = copyValues(self.blacklist),
        Capacity = copyValues(self.valueOverrides.Capacity),
        WeightReduction = copyValues(self.valueOverrides.WeightReduction),
        Weight = copyValues(self.valueOverrides.Weight),
    }
end

function CCContainerOverridesWindow:applyOverridePresetData(presetData)
    if type(presetData) ~= "table" then
        return
    end

    self.blacklist = copyValues(presetData.blacklist)
    self.valueOverrides = {
        Capacity = copyValues(presetData.Capacity),
        WeightReduction = copyValues(presetData.WeightReduction),
        Weight = copyValues(presetData.Weight),
    }
    for _, item in ipairs(self.allItems) do
        self:syncItemState(item)
    end
    self:refreshList()
end

function CCContainerOverridesWindow:openSavedPresets()
    if self.presetDialog then
        self.presetDialog:bringToTop()
        return
    end

    local dialog = CCContainerOverridePresetDialog:new(self)
    dialog:initialise()
    dialog:instantiate()
    dialog:setCapture(true)
    dialog:addToUIManager()
    dialog:setAlwaysOnTop(true)
    dialog:bringToTop()
    self.presetDialog = dialog
end

function CCContainerOverridesWindow:openOverrideEditor(item)
    local width = 500
    local height = 260
    local dialog = CCContainerOverrideDialog:new(
        math.floor((getCore():getScreenWidth() - width) / 2),
        math.floor((getCore():getScreenHeight() - height) / 2),
        width,
        height,
        self,
        item
    )
    dialog:initialise()
    dialog:instantiate()
    dialog:setCapture(true)
    dialog:addToUIManager()
    dialog:setAlwaysOnTop(true)
end

function CCContainerOverridesWindow:createChildren()
    local padding = 16
    local filterY = 53
    local controlHeight = 28
    local searchHeight = getTextManager():getFontHeight(UIFont.Medium) + 6
    local searchWidth = math.floor((self.width - padding * 5) * 0.34)
    local containerTypeWidth = 165
    local previewWidth = 160
    local sourceWidth = self.width - padding * 5 - searchWidth - containerTypeWidth - previewWidth
    local filterLabelHeight = getTextManager():getFontHeight(UIFont.Small)
    local function addFilterLabel(x, translation)
        local label = ISLabel:new(x, filterY - filterLabelHeight - 4, filterLabelHeight, getText(translation), 0.8, 0.8, 0.8, 1, UIFont.Small, true)
        label:initialise()
        self:addChild(label)
    end

    addFilterLabel(padding, "IGUI_CC_Overrides_Filter_Search")
    self.searchEntry = ISTextEntryBox:new("", padding, filterY + math.floor((controlHeight - searchHeight) / 2), searchWidth, searchHeight)
    self.searchEntry:setFont(UIFont.Medium)
    self.searchEntry:initialise()
    self.searchEntry:instantiate()
    self.searchEntry:setClearButton(true)
    self.searchEntry:setPlaceholderText(getText("IGUI_CC_Overrides_Search"))
    self.searchEntry.onTextChange = function()
        self:refreshList()
    end
    self:addChild(self.searchEntry)

    addFilterLabel(self.searchEntry:getRight() + padding, "IGUI_CC_Overrides_Filter_ContainerType")
    self.containerTypeCombo = ISComboBox:new(self.searchEntry:getRight() + padding, filterY, containerTypeWidth, controlHeight, self, self.onFilterChanged)
    self.containerTypeCombo:initialise()
    self.containerTypeCombo:addOptionWithData(getText("IGUI_CC_Overrides_AllContainerTypes"), "*")
    for _, containerType in ipairs(CONTAINER_TYPES) do
        self.containerTypeCombo:addOptionWithData(containerType.name, containerType.name)
    end
    self:addChild(self.containerTypeCombo)

    addFilterLabel(self.containerTypeCombo:getRight() + padding, "IGUI_CC_Overrides_Filter_Presets")
    self.previewCombo = ISComboBox:new(self.containerTypeCombo:getRight() + padding, filterY, previewWidth, controlHeight, self, self.onPreviewChanged)
    for _, option in ipairs(CONTAINER_PREVIEW_PRESETS) do
        self.previewCombo:addOptionWithData(getText(option.text), option.value)
    end
    self.previewCombo.selected = 1
    self:addChild(self.previewCombo)

    addFilterLabel(self.previewCombo:getRight() + padding, "IGUI_CC_Overrides_Filter_Sources")
    self.sourceCombo = ISComboBox:new(self.previewCombo:getRight() + padding, filterY, sourceWidth, controlHeight, self, self.onFilterChanged)
    self.sourceCombo:initialise()
    self.sourceCombo:addOptionWithData(getText("IGUI_CC_Overrides_All"), "*")
    for _, origin in ipairs(self.origins) do
        self.sourceCombo:addOptionWithData(origin.name, origin.id)
    end
    self:addChild(self.sourceCombo)

    local listY = self.searchEntry:getBottom() + 30
    local footerY = self.height - 42
    self.list = ISScrollingListBox:new(padding, listY, self.width - padding * 2, footerY - listY - 10)
    self.list:initialise()
    self.list:instantiate()
    self.list.itemheight = 42
    self.list.drawBorder = true
    self.list.tickTexture = getTexture("media/ui/inventoryPanes/Tickbox_Tick.png")
    self.list.statColumns = STAT_COLUMNS
    self.list.owner = self

    local totalStatWidth = BLACKLIST_COLUMN.width
    for _, stat in ipairs(STAT_COLUMNS) do
        totalStatWidth = totalStatWidth + stat.width
    end
    local currentX = self.list.width - totalStatWidth - 14
    BLACKLIST_COLUMN.x = currentX
    currentX = currentX + BLACKLIST_COLUMN.width
    for _, stat in ipairs(STAT_COLUMNS) do
        stat.x = currentX
        currentX = currentX + stat.width
    end

    self.explanation = ISLabel:new(self.list:getX(), self.list:getY() - 20, 18, getText("IGUI_CC_Overrides_Explanation"), 0.8, 0.8, 0.8, 1, UIFont.Small, true)
    self.explanation:initialise()
    self:addChild(self.explanation)

    self.list.doDrawItem = self.drawListItem
    self.list:setOnMouseDownFunction(self, self.onListClick)
    self.list:setOnMouseDoubleClick(self, self.onListDoubleClick)
    self:addChild(self.list)

    self.emptyLabel = ISLabel:new(0, 0, 20, getText("IGUI_CC_Overrides_NoResults"), 0.75, 0.75, 0.75, 1, UIFont.Medium, true)
    self.emptyLabel:initialise()
    self.emptyLabel:setX(self.list:getX() + math.floor((self.list:getWidth() - self.emptyLabel:getWidth()) / 2))
    self.emptyLabel:setY(self.list:getY() + math.floor((self.list:getHeight() - self.emptyLabel:getHeight()) / 2))
    self:addChild(self.emptyLabel)

    self.statusCombo = ISComboBox:new(padding, footerY, 150, controlHeight, self, self.onStatusChanged)
    self.statusCombo:initialise()
    for _, option in ipairs(STATUS_FILTER_OPTIONS) do
        self.statusCombo:addOptionWithData(getText(option.text), option.value)
    end
    self.statusCombo.selected = 1
    self.statusFilter = "All"
    self:addChild(self.statusCombo)

    self.selectVisible = ISButton:new(self.statusCombo:getRight() + 8, footerY, 120, controlHeight, getText("IGUI_CC_Overrides_SelectAll"), self, self.onSelectVisible)
    self.selectVisible:initialise()
    self.selectVisible:instantiate()
    self:addChild(self.selectVisible)

    self.clearVisible = ISButton:new(self.selectVisible:getRight() + 8, footerY, 120, controlHeight, getText("IGUI_CC_Overrides_ClearBlacklist"), self, self.onClearVisible)
    self.clearVisible:initialise()
    self.clearVisible:instantiate()
    self:addChild(self.clearVisible)

    self.resetAll = ISButton:new(self.clearVisible:getRight() + 8, footerY, 150, controlHeight, getText("IGUI_CC_Overrides_ResetAll"), self, self.onResetAllOverrides)
    self.resetAll:initialise()
    self.resetAll:instantiate()
    self:addChild(self.resetAll)

    self.accept = ISButton:new(self.width - padding - 92, footerY, 92, controlHeight, getText("UI_btn_accept"), self, self.onAccept)
    self.accept:initialise()
    self.accept:instantiate()
    self.accept:enableAcceptColor()
    self:addChild(self.accept)

    self.cancel = ISButton:new(self.accept:getX() - 100, footerY, 92, controlHeight, getText("UI_btn_cancel"), self, self.onCancel)
    self.cancel:initialise()
    self.cancel:instantiate()
    self.cancel:enableCancelColor()
    self:addChild(self.cancel)

    self.savedPresets = ISButton:new(self.cancel:getX() - 128, footerY, 120, controlHeight, getText("IGUI_CC_Overrides_Preset_Saved"), self, self.openSavedPresets)
    self.savedPresets:initialise()
    self.savedPresets:instantiate()
    self:addChild(self.savedPresets)

    self:refreshList()
end

function CCContainerOverridesWindow:onFilterChanged()
    self:refreshList()
end

function CCContainerOverridesWindow:onPreviewChanged()
    local value = self.previewCombo:getOptionData(self.previewCombo.selected)
    self.previewPreset = tonumber(value) or 1
    self:refreshList()
end

function CCContainerOverridesWindow:onStatusChanged()
    self.statusFilter = self.statusCombo:getOptionData(self.statusCombo.selected) or "All"
    self:refreshList()
end

function CCContainerOverridesWindow:isVisibleItem(item)
    local search = string.lower(self.searchEntry:getInternalText() or "")
    local containerType = self.containerTypeCombo:getOptionData(self.containerTypeCombo.selected)
    local origin = self.sourceCombo:getOptionData(self.sourceCombo.selected)

    if containerType ~= "*" and item.containerType ~= containerType then
        return false
    end
    if origin ~= "*" and item.originID ~= origin then
        return false
    end
    local hasCustomValues = item.valueOverrides.Capacity ~= nil
        or item.valueOverrides.WeightReduction ~= nil
        or item.valueOverrides.Weight ~= nil
    if self.statusFilter == "Unmodified" and (item.blacklisted or hasCustomValues) then
        return false
    end
    if self.statusFilter == "Blacklisted" and not item.blacklisted then
        return false
    end
    if self.statusFilter == "Custom" and not hasCustomValues then
        return false
    end
    if self.statusFilter == "Configured" and not (item.blacklisted or hasCustomValues) then
        return false
    end
    if search ~= "" then
        local haystack = string.lower((item.displayName or "") .. " " .. item.fullType .. " " .. item.originName .. " " .. item.originID)
        if not string.find(haystack, search, 1, true) then
            return false
        end
    end

    return true
end

function CCContainerOverridesWindow:refreshList()
    if not self.list then
        return
    end

    self.list:clear()
    for _, item in ipairs(self.allItems) do
        if self:isVisibleItem(item) then
            self.list:addItem(item.displayName, item)
        end
    end
    self.emptyLabel:setVisible(#self.list.items == 0)
end

function CCContainerOverridesWindow.drawListItem(list, y, entry, alt)
    local item = entry.item
    local height = entry.height or list.itemheight

    if list.selected == entry.itemindex then
        list:drawRect(0, y, list.width, height, 0.25, 0.30, 0.50, 0.70)
    elseif alt then
        list:drawRect(0, y, list.width, height, 0.10, 0.10, 0.10, 0.10)
    end

    local function fitText(text, maxWidth)
        if getTextManager():MeasureStringX(UIFont.Small, text) <= maxWidth then
            return text
        end
        while #text > 3 and getTextManager():MeasureStringX(UIFont.Small, text .. "...") > maxWidth do
            text = text:sub(1, -2)
        end
        return text .. "..."
    end

    local textWidth = BLACKLIST_COLUMN.x - 18
    list:drawText(fitText(item.displayName or item.fullType, textWidth), 8, y + 4, 1, 1, 1, 1, UIFont.Small)
    local details = item.fullType .. "  |  " .. item.containerType .. "  |  " .. item.originName
    list:drawText(fitText(details, textWidth), 8, y + 22, 0.65, 0.65, 0.65, 1, UIFont.Small)

    local boxSize = 18
    local boxX = BLACKLIST_COLUMN.x + math.floor((BLACKLIST_COLUMN.width - boxSize) / 2)
    local boxY = y + math.floor((height - boxSize) / 2)
    list:drawRectBorder(boxX, boxY, boxSize, boxSize, 0.75, 0.75, 0.75, 0.75)
    if item.blacklisted then
        list:drawTextureScaled(list.tickTexture, boxX + 2, boxY + 2, boxSize - 4, boxSize - 4, 1,
            getCore():getGoodHighlitedColor():getR(),
            getCore():getGoodHighlitedColor():getG(),
            getCore():getGoodHighlitedColor():getB())
    end
    for _, stat in ipairs(list.statColumns) do
        local display, red, green, blue = CCContainerOverridesWindow.getStatDisplay(list.owner, item, stat)
        local displayX = stat.x + math.floor((stat.width - getTextManager():MeasureStringX(UIFont.Small, display)) / 2)
        list:drawText(display, displayX, y + 4, red, green, blue, 1, UIFont.Small)
        local referenceText = list.owner:getReferenceLabel(item, stat.key)
        if referenceText ~= "" then
            local referenceWidth = math.min(stat.width - 10, getTextManager():MeasureStringX(UIFont.Small, referenceText))
            local referenceX = stat.x + math.floor((stat.width - referenceWidth) / 2)
            list:drawText(referenceText, referenceX, y + 22, 0.65, 0.65, 0.65, 1, UIFont.Small)
        end
    end

    return y + height
end

function CCContainerOverridesWindow:onListClick()
    local entry = self.list.items[self.list.selected]
    if not entry then
        return
    end

    local mouseX = self.list:getMouseX()
    if mouseX >= BLACKLIST_COLUMN.x and mouseX < BLACKLIST_COLUMN.x + BLACKLIST_COLUMN.width then
        local value = not entry.item.blacklisted
        self.blacklist[entry.item.fullType] = value or nil
        if value then
            for _, stat in ipairs(STAT_COLUMNS) do
                self.valueOverrides[stat.key][entry.item.fullType] = nil
            end
        end
        self:syncItemState(entry.item)
        getSoundManager():playUISound("UIToggleTickBox")
        self:refreshList()
        return
    end
end

function CCContainerOverridesWindow:onListDoubleClick(item)
    local mouseX = self.list:getMouseX()
    if item and (mouseX < BLACKLIST_COLUMN.x or mouseX >= BLACKLIST_COLUMN.x + BLACKLIST_COLUMN.width) then
        self:openOverrideEditor(item)
    end
end

function CCContainerOverridesWindow:setVisibleBlacklist(value)
    for _, entry in ipairs(self.list.items) do
        entry.item.blacklisted = value
        self.blacklist[entry.item.fullType] = value or nil
        if value then
            for _, stat in ipairs(STAT_COLUMNS) do
                entry.item.valueOverrides[stat.key] = nil
                self.valueOverrides[stat.key][entry.item.fullType] = nil
            end
        end
    end
    self:refreshList()
end

function CCContainerOverridesWindow:onSelectVisible()
    self:setVisibleBlacklist(true)
end

function CCContainerOverridesWindow:onClearVisible()
    local modal = ISModalDialog:new(
        self.x + (self.width / 2) - 190,
        self.y + (self.height / 2) - 60,
        380,
        120,
        getText("IGUI_CC_Overrides_ClearBlacklistConfirm"),
        true,
        self,
        CCContainerOverridesWindow.onClearBlacklistConfirmed
    )
    modal:initialise()
    modal:setAlwaysOnTop(true)
    modal:addToUIManager()
    modal:bringToTop()
end

function CCContainerOverridesWindow:onClearBlacklistConfirmed(button)
    if button.internal ~= "YES" then
        return
    end
    self:setVisibleBlacklist(false)
end

function CCContainerOverridesWindow:onResetAllOverrides()
    local modal = ISModalDialog:new(
        self.x + (self.width / 2) - 190,
        self.y + (self.height / 2) - 60,
        380,
        120,
        getText("IGUI_CC_Overrides_ResetAllConfirm"),
        true,
        self,
        CCContainerOverridesWindow.onResetAllOverridesConfirmed
    )
    modal:initialise()
    modal:setAlwaysOnTop(true)
    modal:addToUIManager()
    modal:bringToTop()
end

function CCContainerOverridesWindow:onResetAllOverridesConfirmed(button)
    if button.internal ~= "YES" then
        return
    end

    self.blacklist = {}
    self.valueOverrides = {
        Capacity = {},
        WeightReduction = {},
        Weight = {},
    }
    for _, item in ipairs(self.allItems) do
        self:syncItemState(item)
    end
    self:refreshList()
end

function CCContainerOverridesWindow:onAccept()
    self.controls[OVERRIDES_OPTION]:setText(serializeList(self.blacklist))

    for stat, optionName in pairs(VALUE_OVERRIDE_OPTIONS) do
        self.controls[optionName]:setText(serializeOverrides(self.valueOverrides[stat]))
    end

    self:close()
end

function CCContainerOverridesWindow:onCancel()
    self:close()
end

function CCContainerOverridesWindow:close()
    if self.presetDialog then
        self.presetDialog:close()
        self.presetDialog = nil
    end
    self:setCapture(false)
    self:setVisible(false)
    self:removeFromUIManager()
end

function CCContainerOverridesWindow:prerender()
    ISPanelJoypad.prerender(self)
    self:drawTextCentre(getText("IGUI_CC_Overrides_Title"), self.width / 2, 10, 1, 1, 1, 1, UIFont.Large)

    local itemCount = 0
    local customCounts = {
        Capacity = 0,
        WeightReduction = 0,
        Weight = 0,
    }
    local uniqueItems = {}
    local blacklistCount = 0
    for fullType in pairs(self.blacklist) do
        uniqueItems[fullType] = true
        blacklistCount = blacklistCount + 1
    end
    for stat, values in pairs(self.valueOverrides) do
        for fullType in pairs(values) do
            uniqueItems[fullType] = true
            customCounts[stat] = customCounts[stat] + 1
        end
    end
    for _ in pairs(uniqueItems) do
        itemCount = itemCount + 1
    end
    local countY = 10 + math.floor((getTextManager():getFontHeight(UIFont.Large) - getTextManager():getFontHeight(UIFont.Small)) / 2)
    self:drawText(getText("IGUI_CC_Overrides_Counts", itemCount, blacklistCount, customCounts.Capacity, customCounts.WeightReduction, customCounts.Weight), 16, countY, 0.75, 0.75, 0.75, 1, UIFont.Small)

    local blacklistText = getText(BLACKLIST_COLUMN.text)
    local blacklistX = self.list:getX() + BLACKLIST_COLUMN.x + (BLACKLIST_COLUMN.width - getTextManager():MeasureStringX(UIFont.Small, blacklistText)) / 2
    self:drawText(blacklistText, blacklistX, self.list:getY() - 20, 0.9, 0.9, 0.9, 1, UIFont.Small)

    for _, stat in ipairs(STAT_COLUMNS) do
        local text = getText(stat.text)
        local x = self.list:getX() + stat.x + (stat.width - getTextManager():MeasureStringX(UIFont.Small, text)) / 2
        self:drawText(text, x, self.list:getY() - 20, 0.9, 0.9, 0.9, 1, UIFont.Small)
    end
end

function CCContainerOverridesWindow:new(x, y, width, height, controls)
    local o = ISPanelJoypad.new(self, x, y, width, height)
    o.backgroundColor = { r = 0, g = 0, b = 0, a = 0.95 }
    o.borderColor = { r = 0.4, g = 0.4, b = 0.4, a = 1 }
    o.moveWithMouse = false
    o.controls = controls
    o.previewPreset = 1
    local overridesControl = controls[OVERRIDES_OPTION]
    local blacklistValues = parseList(overridesControl and overridesControl:getText() or "")
    o.blacklist = blacklistValues
    o.valueOverrides = {
        Capacity = parseOverrides(controls[VALUE_OVERRIDE_OPTIONS.Capacity]:getText(), "Capacity"),
        WeightReduction = parseOverrides(controls[VALUE_OVERRIDE_OPTIONS.WeightReduction]:getText(), "WeightReduction"),
        Weight = parseOverrides(controls[VALUE_OVERRIDE_OPTIONS.Weight]:getText(), "Weight"),
    }
    o:buildItems()
    return o
end

local function openContainerOverrides(controls)
    local width = math.min(1210, getCore():getScreenWidth() - 40)
    local height = math.min(920, getCore():getScreenHeight() - 40)
    local window = CCContainerOverridesWindow:new(
        math.floor((getCore():getScreenWidth() - width) / 2),
        math.floor((getCore():getScreenHeight() - height) / 2),
        width,
        height,
        controls
    )
    window:initialise()
    window:instantiate()
    window:setCapture(true)
    window:addToUIManager()
    window:setAlwaysOnTop(true)
end

local function shiftRowsAfter(panel, rowY, amount)
    for _, settingName in ipairs(panel.settingNames) do
        local label = panel.labels[settingName]
        local control = panel.controls[settingName]
        if label and label:getY() > rowY then
            label:setY(label:getY() + amount)
        end
        if control and control:getY() > rowY then
            control:setY(control:getY() + amount)
        end
    end

    for _, title in ipairs(panel.titles or {}) do
        if title and title:getY() > rowY then
            title:setY(title:getY() + amount)
        end
    end
    for _, title in ipairs(panel.daneLibrarySandboxHeaderTitles or {}) do
        if title and title:getY() > rowY then
            title:setY(title:getY() + amount)
        end
    end
end

local function ensurePanelLabels(panel)
    if panel.labels then
        return panel.labels
    end

    local labels = {}
    panel.labels = labels
    local container = panel.contents or panel
    local children = container.getChildren and container:getChildren() or {}

    for _, child in ipairs(children) do
        if child and child.Type == "ISLabel" then
            local closestName = nil
            local closestDistance = nil
            for _, settingName in ipairs(panel.settingNames or {}) do
                if not labels[settingName] then
                    local control = panel.controls and panel.controls[settingName]
                    if control then
                        local distance = math.abs(control:getY() - child:getY())
                        if distance <= 1 and (not closestDistance or distance < closestDistance) then
                            closestName = settingName
                            closestDistance = distance
                        end
                    end
                end
            end
            if closestName then
                labels[closestName] = child
            end
        end
    end

    return labels
end

local function removeJoypadControls(panel, controls, button)
    local targetLine = nil
    for lineIndex = #panel.joypadButtonsY, 1, -1 do
        local line = panel.joypadButtonsY[lineIndex]
        for buttonIndex = #line, 1, -1 do
            local control = line[buttonIndex]
            local isOverrideControl = false
            for _, optionName in ipairs(ALL_OVERRIDE_OPTIONS) do
                if control == controls[optionName] then
                    isOverrideControl = true
                    break
                end
            end
            if control == controls[OVERRIDES_OPTION] then
                targetLine = line
                table.remove(line, buttonIndex)
            elseif isOverrideControl then
                table.remove(line, buttonIndex)
            end
        end
        if #line == 0 then
            table.remove(panel.joypadButtonsY, lineIndex)
        end
    end

    if targetLine then
        table.insert(targetLine, button)
    else
        panel:insertNewLineOfButtons(button)
    end
end

local function applyToPanel(panel)
    if not panel or panel.ccContainerOverridesButton then
        return
    end

    local controls = panel.controls
    local overridesControl = controls and controls[OVERRIDES_OPTION] or nil
    if not overridesControl then
        return
    end

    ensurePanelLabels(panel)

    local removedHeight = 0
    local rows = {}
    for _, optionName in ipairs(ALL_OVERRIDE_OPTIONS) do
        local control = controls[optionName]
        if control then
            table.insert(rows, { name = optionName, control = control })
        end
    end
    table.sort(rows, function(a, b) return a.control:getY() > b.control:getY() end)

    for _, row in ipairs(rows) do
        local label = panel.labels[row.name]
        local rowY = row.control:getY()
        local rowHeight = math.max(row.control:getHeight(), label and label:getHeight() or 0) + 10
        row.control:setVisible(false)
        if label then
            label:setVisible(false)
        end
        shiftRowsAfter(panel, rowY, -rowHeight)
        removedHeight = removedHeight + rowHeight
    end

    overridesControl:setVisible(false)
    local overridesLabel = panel.labels[OVERRIDES_OPTION]
    if overridesLabel then
        overridesLabel:setVisible(false)
    end
    local buttonX = overridesLabel and overridesLabel:getX() or overridesControl:getX()
    local buttonWidth = overridesControl:getRight() - buttonX
    local buttonY = overridesControl:getY()
    local button = ISButton:new(buttonX, buttonY, buttonWidth, overridesControl:getHeight(), getText("IGUI_CC_Overrides_Open"), controls, openContainerOverrides)
    button:initialise()
    button:instantiate()
    button.autoAddJoypadButton = false
    panel:addChild(button)
    panel.ccContainerOverridesButton = button

    if panel.joypadButtonsY then
        removeJoypadControls(panel, controls, button)
    end
    if removedHeight > 0 then
        local spacingAfterButton = 36
        shiftRowsAfter(panel, buttonY, spacingAfterButton)
        panel:setScrollHeight(math.max(0, panel:getScrollHeight() - removedHeight + spacingAfterButton))
    end
end

local function applyToScreen(screen)
    if not screen or not screen.listbox or not screen.listbox.items then
        return
    end
    for _, item in ipairs(screen.listbox.items) do
        local panel = item.item and item.item.panel or nil
        applyToPanel(panel)
    end
end

local function install()
    if not ServerSettingsScreen then
        require "OptionScreens/ServerSettingsScreen"
    end
    if ServerSettingsScreen and not ServerSettingsScreen.ccContainerOverridesInstalled then
        ServerSettingsScreen.ccContainerOverridesInstalled = true
        local originalCreate = ServerSettingsScreen.create
        function ServerSettingsScreen:create()
            originalCreate(self)
            applyToScreen(self.pageEdit)
        end
    end
    if ServerSettingsScreen and ServerSettingsScreen.instance and ServerSettingsScreen.instance.pageEdit then
        applyToScreen(ServerSettingsScreen.instance.pageEdit)
    end

    if not SandboxOptionsScreen then
        require "OptionScreens/SandboxOptions"
    end
    if SandboxOptionsScreen and not SandboxOptionsScreen.ccContainerOverridesInstalled then
        SandboxOptionsScreen.ccContainerOverridesInstalled = true
        local originalCreate = SandboxOptionsScreen.create
        function SandboxOptionsScreen:create()
            originalCreate(self)
            applyToScreen(self)
        end
    end
    if SandboxOptionsScreen and SandboxOptionsScreen.instance then
        applyToScreen(SandboxOptionsScreen.instance)
    end

    if not ISServerSandboxOptionsUI then
        require "ISUI/AdminPanel/ISServerSandboxOptionsUI"
    end
    if ISServerSandboxOptionsUI and not ISServerSandboxOptionsUI.ccContainerOverridesInstalled then
        ISServerSandboxOptionsUI.ccContainerOverridesInstalled = true
        local originalCreateChildren = ISServerSandboxOptionsUI.createChildren
        function ISServerSandboxOptionsUI:createChildren(...)
            originalCreateChildren(self, ...)
            applyToScreen(self)
        end
    end
    if ISServerSandboxOptionsUI and ISServerSandboxOptionsUI.instance then
        applyToScreen(ISServerSandboxOptionsUI.instance)
    end
end

install()
Events.OnGameBoot.Add(install)
Events.OnMainMenuEnter.Add(install)
