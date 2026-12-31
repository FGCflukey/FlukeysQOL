-- ServerRules_Editor.lua
-- The in-game editor for admins (F9 > Edit, or just F9 on a server with no rules yet).
-- Only collects text: the server checks the admin permission, writes the files and answers
-- (see ServerRules_Server.lua).

require "ServerRules_Shared"
require "ISUI/ISPanel"
require "ISUI/ISRichTextPanel"
require "ISUI/ISTextEntryBox"
require "ISUI/ISTickBox"
require "ISUI/ISButton"
require "ISUI/ISLabel"

local PAD = 15
local GAP = 6
local MAX_WIDTH, MAX_HEIGHT = 860, 820      -- at the normal font size, bigger with bigger fonts
local MAX_BOX_LINES = 5000          -- on-screen lines a text box accepts (the default is 1)
local SAVE_TIMEOUT_MS = 10000

local PAGES = {
    { id = "rules",    label = "UI_ServerRules_EditTabRules" },
    { id = "info",     label = "UI_ServerRules_EditTabInfo" },
    { id = "settings", label = "UI_ServerRules_EditTabSettings" },
}

-- What the server found when it looked for ServerRules_Banner.png
local BANNER_STATUS = {
    ok     = "UI_ServerRules_BannerOk",
    none   = "UI_ServerRules_BannerNone",
    toobig = "UI_ServerRules_BannerTooBig",
    notpng = "UI_ServerRules_BannerNotPng",
}

local function fontH(font) return getTextManager():getFontHeight(font) end

local function joinLines(list) return table.concat(list or {}, "\n") end

-- Pasted Windows text has \r\n line ends
local function splitLines(text)
    text = (text or ""):gsub("\r", "")
    local lines, from = {}, 1
    while true do
        local at = string.find(text, "\n", from, true)
        if not at then break end
        table.insert(lines, text:sub(from, at - 1))
        from = at + 1
    end
    table.insert(lines, text:sub(from))
    return lines
end

ServerRules_Editor = ISPanel:derive("ServerRules_Editor")

---------------------------------------------------------
-- Building blocks: each adds something to a page and returns the y below it
---------------------------------------------------------
function ServerRules_Editor:addToPage(page, element)
    self:addChild(element)
    table.insert(self.pages[page], element)
end

function ServerRules_Editor:addHeading(page, y, textKey)
    local label = ISLabel:new(PAD, y, fontH(UIFont.Small), getText(textKey), 1, 0.85, 0.4, 1, UIFont.Small, true)
    label:initialise()
    self:addToPage(page, label)
    return y + label:getHeight() + 2
end

-- Small grey explanation, wrapped to the window width
function ServerRules_Editor:addHint(page, y, textKey)
    local hint = ISRichTextPanel:new(PAD, y, self.innerW, 20)
    hint:initialise()
    hint.background = false
    hint.autosetheight = true
    hint.marginLeft, hint.marginRight, hint.marginTop, hint.marginBottom = 0, 0, 0, 0
    hint.text = " <RGB:0.7,0.7,0.7> " .. getText(textKey)
    self:addToPage(page, hint)
    hint:paginate()
    return y + hint:getHeight() + GAP
end

function ServerRules_Editor:addEntry(page, y, field, text, height)
    local multi = height ~= nil
    height = height or (fontH(UIFont.Small) + 8)
    local entry = ISTextEntryBox:new("", PAD, y, self.innerW, height)
    entry.font = UIFont.Small
    entry:initialise()
    entry:instantiate()
    if multi then
        entry:setMultipleLine(true)
        entry:setMaxLines(MAX_BOX_LINES)
        entry:addScrollBars()
    end
    self:addToPage(page, entry)
    entry:setText(text)
    self[field] = entry
    return y + height + PAD
end

function ServerRules_Editor:addTick(y, field, textKey, on)
    local tick = ISTickBox:new(PAD, y, self.innerW, math.max(18, fontH(UIFont.Small)), "", nil, nil)
    tick:initialise()
    tick:addOption(getText(textKey))
    tick:setSelected(1, on)
    self[field] = tick
    return tick, y + tick:getHeight() + PAD
end

---------------------------------------------------------
-- Layout
---------------------------------------------------------
function ServerRules_Editor:createChildren()
    ISPanel.createChildren(self)
    local d = self.data
    local small = fontH(UIFont.Small)
    local buttonH = math.max(28, small + 10)

    self.innerW = self.width - PAD * 2
    self.pages = { rules = {}, info = {}, settings = {} }
    self.titleY = PAD
    local y = PAD + fontH(UIFont.Medium) + PAD

    -- Page buttons
    self.tabs = {}
    local x = PAD
    for _, page in ipairs(PAGES) do
        local text = getText(page.label)
        local w = math.max(110, getTextManager():MeasureStringX(UIFont.Small, text) + 24)
        local button = ISButton:new(x, y, w, buttonH, text, self, ServerRules_Editor.onTab)
        button.internal = page.id
        button:initialise()
        self:addChild(button)
        self.tabs[page.id] = button
        x = x + w + GAP
    end
    local top = y + buttonH + PAD

    -- Footer, from the bottom up: Save / Cancel, status line, "ask again" tick
    local buttonY = self.height - PAD - buttonH
    local statusY = buttonY - GAP - small
    local askY = statusY - GAP - math.max(18, small)
    local bottom = askY - PAD          -- pages end here

    local askTick = self:addTick(askY, "askAgain", "UI_ServerRules_EditAskAgain", false)
    self:addChild(askTick)

    self.statusLabel = ISLabel:new(PAD, statusY, small, "", 1, 0.85, 0.4, 1, UIFont.Small, true)
    self.statusLabel:initialise()
    self:addChild(self.statusLabel)

    local buttonW = 120
    for _, key in ipairs({ "UI_ServerRules_EditSave", "UI_ServerRules_EditCancel" }) do
        buttonW = math.max(buttonW, getTextManager():MeasureStringX(UIFont.Small, getText(key)) + 24)
    end
    local bx = self.width / 2 - buttonW - 10
    self.saveButton = ISButton:new(bx, buttonY, buttonW, buttonH, getText("UI_ServerRules_EditSave"), self, ServerRules_Editor.onSave)
    self.saveButton:initialise()
    self:addChild(self.saveButton)
    self.cancelButton = ISButton:new(bx + buttonW + 20, buttonY, buttonW, buttonH, getText("UI_ServerRules_EditCancel"), self, ServerRules_Editor.onCancel)
    self.cancelButton:initialise()
    self:addChild(self.cancelButton)

    -- Page 1: title, welcome text, rules. The two boxes share what's left, rules get more.
    y = self:addHeading("rules", top, "UI_ServerRules_EditTitle")
    y = self:addEntry("rules", y, "titleEntry", d.title)
    y = self:addHeading("rules", y, "UI_ServerRules_EditWelcome")
    local welcomeH = math.max(50, (bottom - y) * 0.25)
    y = self:addEntry("rules", y, "welcomeEntry", joinLines(d.welcome), welcomeH)
    y = self:addHeading("rules", y, "UI_ServerRules_EditRules")
    y = self:addHint("rules", y, "UI_ServerRules_EditRulesHint")
    self:addEntry("rules", y, "rulesEntry", joinLines(d.rules), math.max(60, bottom - y))

    -- Page 2: the Info-News page
    y = self:addHint("info", top, "UI_ServerRules_EditInfoHint")
    self:addEntry("info", y, "infoEntry", joinLines(d.info), math.max(60, bottom - y))

    -- Page 3: settings
    y = self:addHeading("settings", top, "UI_ServerRules_EditTimeLimit")
    y = self:addEntry("settings", y, "timeEntry", tostring(math.floor(tonumber(d.timeLimit) or 300)))
    self.timeEntry:setOnlyNumbers(true)
    self.timeEntry:setWidth(120)
    local protectTick
    protectTick, y = self:addTick(y, "protect", "UI_ServerRules_EditProtect", d.protect == true)
    self:addToPage("settings", protectTick)
    y = self:addHeading("settings", y, "UI_ServerRules_EditBanner")
    y = self:addHint("settings", y, "UI_ServerRules_EditBannerHint")
    y = self:addHint("settings", y, BANNER_STATUS[d.bannerStatus] or BANNER_STATUS.none)
    y = self:addEntry("settings", y, "bannerEntry", d.banner)
    y = self:addHeading("settings", y, "UI_ServerRules_EditExempt")
    y = self:addHint("settings", y, "UI_ServerRules_EditExemptHint")
    self:addEntry("settings", y, "exemptEntry", joinLines(d.exempt), math.max(60, bottom - y))

    self:showPage("rules")
    self.original = self:fingerprint()
end

function ServerRules_Editor:showPage(id)
    for _, page in ipairs(PAGES) do
        for _, element in ipairs(self.pages[page.id]) do
            if element.unfocus then element:unfocus() end
            element:setVisible(page.id == id)
        end
        local on = page.id == id
        self.tabs[page.id].borderColor = on and { r = 1, g = 0.85, b = 0.4, a = 1 } or { r = 0.7, g = 0.7, b = 0.7, a = 0.5 }
    end
end

function ServerRules_Editor:onTab(button) self:showPage(button.internal) end

function ServerRules_Editor:prerender()
    ISPanel.prerender(self)
    self:drawTextCentre(getText("UI_ServerRules_EditHeader"), self.width / 2, self.titleY, 1, 1, 1, 1, UIFont.Medium)
end

---------------------------------------------------------
-- Saving / closing
---------------------------------------------------------
function ServerRules_Editor:collect()
    return {
        title     = self.titleEntry:getInternalText(),
        banner    = self.bannerEntry:getInternalText(),
        timeLimit = tonumber(self.timeEntry:getInternalText()) or 0,
        protect   = self.protect:isSelected(1),
        welcome   = splitLines(self.welcomeEntry:getInternalText()),
        rules     = splitLines(self.rulesEntry:getInternalText()),
        exempt    = splitLines(self.exemptEntry:getInternalText()),
        info      = splitLines(self.infoEntry:getInternalText()),
        askAgain  = self.askAgain:isSelected(1),
    }
end

-- Everything on the pages as one string, to notice unsaved changes
function ServerRules_Editor:fingerprint()
    local d = self:collect()
    return table.concat({ d.title, d.banner, tostring(d.timeLimit), tostring(d.protect),
        joinLines(d.welcome), joinLines(d.rules), joinLines(d.exempt), joinLines(d.info) }, "\n|\n")
end

function ServerRules_Editor:setBusy(busy)
    self.savedAt = busy and getTimestampMs() or nil
    self.saveButton:setEnable(not busy)
    self.cancelButton:setEnable(not busy)
end

function ServerRules_Editor:onSave()
    if self.savedAt then return end
    self:setBusy(true)
    self.statusLabel:setName(getText("UI_ServerRules_Saving"))
    local d = self:collect()
    d.steamId = tostring(getCurrentUserSteamID() or "")
    sendClientCommand(self.player, ServerRules.MODULE, ServerRules.CMD_SAVE, d)
end

function ServerRules_Editor:onCancel()
    if not self.warned and self:fingerprint() ~= self.original then
        self.warned = true
        self.statusLabel:setName(getText("UI_ServerRules_EditUnsaved"))
        return
    end
    self:close()
end

-- The server's answer to Save
function ServerRules_Editor:onSaved(args)
    if args.ok then
        self:close()
        return
    end
    self:setBusy(false)
    local key = "UI_ServerRules_EditFailed"
    if args.reason == "permission" then key = "UI_ServerRules_EditNoPermission" end
    if args.reason == "toolong" then key = "UI_ServerRules_EditTooLong" end
    self.statusLabel:setName(getText(key))
end

function ServerRules_Editor:update()
    ISPanel.update(self)
    if self.savedAt and getTimestampMs() - self.savedAt > SAVE_TIMEOUT_MS then
        self:setBusy(false)
        self.statusLabel:setName(getText("UI_ServerRules_EditNoResponse"))
    end
end

function ServerRules_Editor:close()
    for _, page in ipairs(PAGES) do
        for _, element in ipairs(self.pages[page.id]) do
            if element.unfocus then element:unfocus() end   -- give the keyboard back to the game
        end
    end
    self:setVisible(false)
    self:removeFromUIManager()
    if ServerRules.editor == self then ServerRules.editor = nil end
end

function ServerRules_Editor:new(player, data)
    local sw, sh = getCore():getScreenWidth(), getCore():getScreenHeight()
    local scale = math.max(1, fontH(UIFont.Small) / 18)
    local w, h = math.min(MAX_WIDTH * scale, sw - 40), math.min(MAX_HEIGHT * scale, sh - 20)
    local o = ISPanel:new((sw - w) / 2, (sh - h) / 2, w, h)
    setmetatable(o, self)
    self.__index = self
    o.player = player
    o.data = data
    o.backgroundColor = { r = 0, g = 0, b = 0, a = 0.95 }
    o.borderColor = { r = 1, g = 0.85, b = 0.4, a = 0.8 }
    o.moveWithMouse = true
    return o
end

function ServerRules.openEditor(data)
    if ServerRules.editor then return end   -- never throw away what's being typed
    if ServerRules.window then ServerRules.window:close() end
    local editor = ServerRules_Editor:new(getPlayer(), data)
    editor:initialise()
    editor:addToUIManager()
    editor:setAlwaysOnTop(true)
    editor:bringToTop()
    ServerRules.editor = editor
end
