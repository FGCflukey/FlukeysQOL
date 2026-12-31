-- ServerRules_UI.lua
-- On joining a multiplayer server, asks the server whether this player has accepted the current
-- rules. If not, shows a window that can't be closed: welcome text, one checkbox per rule, and
-- Accept (only clickable once every rule is ticked) / Decline. Declining once shows a warning;
-- declining again, or running out of time, leaves the server the same way vanilla's in-game
-- "Exit" button does (getCore():quit()).

require "ServerRules_Shared"
require "ServerRules_Editor"
require "ServerRules_Banner"
require "ISUI/ISPanel"
require "ISUI/ISRichTextPanel"
require "ISUI/ISTickBox"
require "ISUI/ISButton"
require "ISUI/ISLabel"

local DEBUG = false
local function dbg(msg) if DEBUG then print("[ServerRules:UI] " .. tostring(msg)) end end

local PAD = 15
local MAX_WIDTH = 640
local MAX_WELCOME_HEIGHT = 220
local MAX_BANNER_HEIGHT = 300
local BUTTON_W, BUTTON_H = 120, 28
local SCREEN_MARGIN = 10       -- gap kept between the window and the screen edges
local MIN_RULES_HEIGHT = 90    -- the rules box never shrinks below this, even on tiny screens

-- Buttons grow with the player's font size (Options > Display > font size)
local function buttonH()
    return math.max(BUTTON_H, getTextManager():getFontHeight(UIFont.Small) + 10)
end
local function buttonW(text)
    return math.max(BUTTON_W, getTextManager():MeasureStringX(UIFont.Small, text) + 24)
end
local LEAVE_DELAY_MS = 1500        -- give the Decline log message time to reach the server
local ACCEPT_TIMEOUT_MS = 10000    -- server should answer Accept well within this

-- Rules and info text is shown through ISRichTextPanel, which treats <...> as a formatting command
local function escapeRichText(t)
    t = t:gsub("<", "&lt;")
    t = t:gsub(">", "&gt;")
    return t
end

local function nowMs() return getTimestampMs() end

---------------------------------------------------------
-- Leaving the server (same steps as MainScreen's in-game "EXIT" option)
---------------------------------------------------------
local function quitToMenu()
    if isQuitCooldown() then return false end   -- vanilla refuses to quit during the cooldown; retry later
    setGameSpeed(1)
    pauseSoundAndMusic()
    setShowPausedMessage(true)
    getCore():quit()
    return true
end

---------------------------------------------------------
-- Protection while the must-accept window is open
---------------------------------------------------------
-- How it works (traced through the game's Java source):
--   * Zombie AI runs on the game of whichever player "owns" that zombie, normally the nearest
--     player. So a LOCAL-only invisible flag is enough: the zombies around this player don't
--     spot them, and any zombie already targeting them is cleared every tick.
--   * setInvisible(true, true) is the forced version: it skips the role-permission check (the
--     plain setInvisible / setGodMod do nothing for regular players) and only sets the flag on
--     this machine. During normal play the flag isn't sent to the server.
--   * The connection handshake DOES upload it, though, and the server would then broadcast it, so
--     other players would never see this player again. So nothing is written until the player
--     is fully in the world (getSpecificPlayer(n) == the player).
--   * Ending it: the plain, permission-gated setInvisible(false). An admin who was already
--     invisible on purpose is skipped entirely, so their own invisibility is never touched.
--   * 42.23+: the forced setInvisible(true, true) no longer exists, and every cheat setter
--     (invisible, god mode, zombies-don't-attack, ghost mode, invulnerable) now goes through a
--     role-capability check. So on 42.23+ only the zombie-target clearing below runs; the
--     invisible flag is never attempted. 42.22 keeps the full protection.
local protecting = false

local function canForceInvisible()
    local ok, minor = pcall(function()
        local v = getCore():getGameVersion()
        return v:getMajor() == 42 and v:getMinor() or nil
    end)
    return ok and minor ~= nil and minor < 23
end
local FORCE_INVISIBLE = canForceInvisible()
dbg("forced local invisibility " .. (FORCE_INVISIBLE and "available (42.22 or older)" or "unavailable (42.23+), zombie-target clearing only"))

local function hasInvisibleCapability(player)
    local role = player:getRole()
    return role ~= nil and role:hasCapability(Capability.ToggleInvisibleHimself)
end

local function protectTick()
    local player = getPlayer()
    if not player then return end
    if getSpecificPlayer(player:getPlayerNum()) ~= player then return end   -- still connecting

    if FORCE_INVISIBLE then
        pcall(function() player:setInvisible(true, true) end)
    end
    pcall(function()
        local cell = player:getCell()
        local zombies = cell and cell:getZombieList()
        if not zombies then return end
        for i = 0, zombies:size() - 1 do
            local zombie = zombies:get(i)
            if zombie and zombie:getTarget() == player then zombie:setTarget(nil) end
        end
    end)
end

local function startProtection()
    if protecting then return end
    local player = getPlayer()
    if not player then return end
    local ok, already = pcall(function() return player:isInvisible() and hasInvisibleCapability(player) end)
    if ok and already then
        dbg("protection: already invisible on purpose (admin), skipping")
        return
    end
    protecting = true
    Events.OnTick.Add(protectTick)
    dbg("protection: on")
end

local function stopProtection()
    if not protecting then return end
    protecting = false
    Events.OnTick.Remove(protectTick)
    local player = getPlayer()
    if player and FORCE_INVISIBLE then pcall(function() player:setInvisible(false) end) end
    dbg("protection: off")
end

Events.OnPlayerDeath.Add(function() stopProtection() end)

---------------------------------------------------------
-- Window
---------------------------------------------------------
ServerRules_Window = ISPanel:derive("ServerRules_Window")

-- A scrolling ISRichTextPanel's right margin defaults to 10px (left is 20px) and the scrollbar
-- sits inside that, so text runs right up against it. Match the left margin, plus the bar's width.
local function scrolledRightMargin(panel)
    local barW = (panel.vscroll and panel.vscroll:getWidth()) or 16
    return (panel.marginLeft or 20) + barW
end

function ServerRules_Window:createChildren()
    ISPanel.createChildren(self)

    local innerW = self.width - PAD * 2
    local y = PAD

    -- Banner picture, scaled to the window width keeping its shape (drawn in prerender)
    -- A picture sent by the server may still be on its way: its size is already known, so the
    -- space is kept and it's drawn as soon as it arrives.
    local file = self.data.bannerFile
    if file or (self.data.banner and self.data.banner ~= "") then
        local tex = nil
        if not file then tex = getTexture(self.data.banner) end
        local texW = file and file.w or (tex and tex:getWidth()) or 0
        local texH = file and file.h or (tex and tex:getHeight()) or 0
        if texW > 0 and texH > 0 then
            local w = innerW
            local h = w * texH / texW
            -- At most a quarter of the screen height, so the rules still fit on smaller screens
            local maxH = math.min(MAX_BANNER_HEIGHT, getCore():getScreenHeight() * 0.25)
            if h > maxH then
                h = maxH
                w = h * texW / texH
            end
            self.banner = { tex = tex, file = file, x = (self.width - w) / 2, y = y, w = w, h = h }
            y = y + h + PAD
        else
            dbg("banner not found: " .. tostring(self.data.banner))
        end
    end

    -- Title
    local titleFont = UIFont.Large
    self.titleY = y
    y = y + getTextManager():getFontHeight(titleFont) + PAD

    -- Info-News view: swap the welcome text + rules for the info sections
    if self.mode == "info" then
        self:createInfoChildren(y)
        return
    end

    -- Asked again because the rules changed since they last accepted
    if self.data.previousVersion ~= nil then
        local updated = ISLabel:new(PAD, y, getTextManager():getFontHeight(UIFont.Small),
            getText("UI_ServerRules_Updated", tostring(self.data.previousVersion), tostring(self.data.version)),
            1, 0.9, 0.2, 1, UIFont.Small, true)
        updated:initialise()
        self:addChild(updated)
        updated:setX((self.width - updated:getWidth()) / 2)
        y = y + updated:getHeight() + PAD
    end

    -- Welcome text (scrolls if it's long). Capped to a fifth of the screen too, so with a large
    -- font it doesn't push the rules and buttons off the bottom.
    if self.data.welcome and self.data.welcome ~= "" then
        local maxWelcome = math.max(60, math.min(MAX_WELCOME_HEIGHT, getCore():getScreenHeight() * 0.2))
        local welcome = ISRichTextPanel:new(PAD, y, innerW, maxWelcome)
        welcome:initialise()
        self:addChild(welcome)
        welcome:addScrollBars()
        welcome.marginRight = scrolledRightMargin(welcome)
        welcome.background = false
        welcome.clip = true
        welcome.autosetheight = false
        welcome.text = self.data.welcome
        welcome:paginate()
        welcome:setHeight(math.min(welcome:getScrollHeight(), maxWelcome))
        y = y + welcome:getHeight() + PAD
    end

    -- Rules header
    local header = ISLabel:new(PAD, y, getTextManager():getFontHeight(UIFont.Medium),
        getText(self.readOnly and "UI_ServerRules_RulesHeaderView" or "UI_ServerRules_RulesHeader"),
        1, 0.85, 0.4, 1, UIFont.Medium, true)
    header:initialise()
    self:addChild(header)
    y = y + header:getHeight() + 8

    -- Height of everything below the rules (status lines + buttons), worked out up front so the
    -- rules box can be sized to leave room for it on screen.
    local smallH = getTextManager():getFontHeight(UIFont.Small)
    local footerH
    if self.readOnly then
        footerH = PAD + buttonH() + PAD
    else
        footerH = 4 + smallH + 4 + smallH + PAD + buttonH() + PAD
    end

    -- Hint line shown above the box only when the rules don't all fit
    local hintH = smallH + 4

    -- The rules go in their own scrolling box, so the window never runs off the bottom of the
    -- screen and the buttons stay reachable whatever the font size (same scroll-children +
    -- stencil-clip setup vanilla's ISComponentsListPanel uses).
    local available = getCore():getScreenHeight() - SCREEN_MARGIN * 2 - y - footerH - hintH
    local box = ISPanel:new(PAD, y, innerW, math.max(MIN_RULES_HEIGHT, available))
    box.background = false
    box:initialise()
    box:instantiate()
    box:addScrollBars()
    box:setScrollChildren(true)
    box.prerender = function(p)
        p:setStencilRect(0, 0, p:getWidth(), p:getHeight())
        ISPanel.prerender(p)
    end
    box.render = function(p)
        ISPanel.render(p)
        p:clearStencilRect()
    end
    box.onMouseWheel = function(p, del)
        p:setYScroll(p:getYScroll() - del * 40)
        return true
    end
    self:addChild(box)
    self.rulesBox = box

    -- One checkbox + word-wrapped text per rule (ISTickBox rows can't wrap long text themselves).
    -- Read-only view: just the numbered rules, no checkboxes.
    self.ticks = {}
    self.ticked = {}
    local barW = (box.vscroll and box.vscroll:getWidth()) or 16
    local textX = self.readOnly and 0 or 30
    local textW = innerW - textX - barW - 4
    local tickH = math.max(20, smallH)
    local ry = 0
    for i, ruleText in ipairs(self.data.rules or {}) do
        local tick = nil
        if not self.readOnly then
            tick = ISTickBox:new(0, ry, 24, tickH, "", self, ServerRules_Window.onTick, i)
            tick:initialise()
            tick:addOption("")
            box:addChild(tick)
            self.ticks[i] = tick
            self.ticked[i] = false
        end

        local text = ISRichTextPanel:new(textX, ry - 2, textW, 20)
        text:initialise()
        text.background = false
        text.autosetheight = true
        text.marginTop = 2
        text.blockMouseWheel = true   -- let the wheel scroll the rules box, not this one line
        text.text = tostring(i) .. ". " .. escapeRichText(ruleText)
        box:addChild(text)
        text:paginate()

        ry = ry + math.max(text:getHeight(), tick and tick:getHeight() or 0) + 6
    end

    -- Shrink the box to fit when everything fits; otherwise keep it capped and scrollable
    local overflow = ry > box:getHeight()
    if not overflow then box:setHeight(ry) end
    box:setScrollHeight(ry)
    box:updateScrollbars()
    y = y + box:getHeight()

    if overflow then
        local hint = ISLabel:new(PAD, y + 2, smallH, getText("UI_ServerRules_ScrollHint"),
            0.7, 0.7, 0.7, 1, UIFont.Small, true)
        hint:initialise()
        self:addChild(hint)
        y = y + hintH
    end

    -- Read-only view: Edit (admins), Info-News (if the server has an info file) + Close, and done
    if self.readOnly then
        y = y + PAD
        local buttons = {}
        if self.data.hasInfo then
            table.insert(buttons, { "UI_ServerRules_InfoNews", ServerRules_Window.onInfoNews, "infoButton" })
        end
        if self.data.canEdit then
            table.insert(buttons, { "UI_ServerRules_Edit", ServerRules_Window.onEdit, "editButton" })
        end
        table.insert(buttons, { "UI_ServerRules_Close", ServerRules_Window.close, "closeButton" })
        y = self:addButtonRow(y, buttons)
        self:finishLayout(y)
        return
    end

    -- Warning (after the first Decline) and status / timer lines
    y = y + 4
    self.warningLabel = ISLabel:new(PAD, y, getTextManager():getFontHeight(UIFont.Small),
        "", 1, 0.3, 0.3, 1, UIFont.Small, true)
    self.warningLabel:initialise()
    self:addChild(self.warningLabel)
    y = y + self.warningLabel:getHeight() + 4

    self.statusLabel = ISLabel:new(PAD, y, getTextManager():getFontHeight(UIFont.Small),
        "", 0.8, 0.8, 0.8, 1, UIFont.Small, true)
    self.statusLabel:initialise()
    self:addChild(self.statusLabel)
    y = y + self.statusLabel:getHeight() + PAD

    -- Buttons
    y = self:addButtonRow(y, {
        { "UI_ServerRules_Accept", ServerRules_Window.onAccept, "acceptButton" },
        { "UI_ServerRules_Decline", ServerRules_Window.onDecline, "declineButton" },
    })

    self:finishLayout(y)
    self:updateAcceptButton()
end

-- A centred row of buttons. buttons = { { textKey, onClick, fieldName }, ... }; returns the new y.
function ServerRules_Window:addButtonRow(y, buttons)
    local gap = 20
    local h = buttonH()
    local widths, total = {}, -gap
    for i, b in ipairs(buttons) do
        widths[i] = buttonW(getText(b[1]))
        total = total + widths[i] + gap
    end
    local x = (self.width - total) / 2
    for i, b in ipairs(buttons) do
        local button = ISButton:new(x, y, widths[i], h, getText(b[1]), self, b[2])
        button:initialise()
        self:addChild(button)
        self[b[3]] = button
        x = x + widths[i] + gap
    end
    return y + h + PAD
end

-- Size the window to its content and centre it on screen
function ServerRules_Window:finishLayout(y)
    self:setHeight(y)
    self:setX((getCore():getScreenWidth() - self.width) / 2)
    self:setY(math.max(SCREEN_MARGIN, (getCore():getScreenHeight() - self.height) / 2))
end

---------------------------------------------------------
-- Info-News view
---------------------------------------------------------
-- Colours: section headings yellow (same as the rules header), [!alert] headings red,
-- body text white, and body lines starting with ">" highlighted in yellow.
local INFO_HEADING   = " <SIZE:medium> <RGB:1,0.85,0.4> "
local INFO_ALERT     = " <SIZE:medium> <RGB:1,0.35,0.3> "
local INFO_BODY      = " <SIZE:small> <RGB:1,1,1> "
local INFO_HIGHLIGHT = " <RGB:1,0.85,0.4> "

-- Turn the server's sections into one rich-text string. Each colour change comes right AFTER
-- a <LINE>, because ISRichTextPanel keeps one colour per line: changing it mid-line would
-- recolour the whole line.
local function buildInfoText(sections)
    local parts = {}
    for i, s in ipairs(sections or {}) do
        if i > 1 then table.insert(parts, " <BR> ") end
        if s.title and s.title ~= "" then
            table.insert(parts, (s.alert and INFO_ALERT or INFO_HEADING) .. escapeRichText(s.title) .. " <LINE> ")
        end
        table.insert(parts, INFO_BODY)
        for _, line in ipairs(s.lines or {}) do
            if line == "" then
                table.insert(parts, " <LINE> ")
            elseif line:sub(1, 1) == ">" then
                local text = line:sub(2):gsub("^%s+", "")
                table.insert(parts, INFO_HIGHLIGHT .. escapeRichText(text) .. " <LINE> " .. INFO_BODY)
            else
                table.insert(parts, escapeRichText(line) .. " <LINE> ")
            end
        end
    end
    return table.concat(parts)
end

function ServerRules_Window:createInfoChildren(y)
    local innerW = self.width - PAD * 2

    local header = ISLabel:new(PAD, y, getTextManager():getFontHeight(UIFont.Medium),
        getText("UI_ServerRules_InfoHeader"), 1, 0.85, 0.4, 1, UIFont.Medium, true)
    header:initialise()
    self:addChild(header)
    y = y + header:getHeight() + 8

    -- Scrolls if long. Leave room for the buttons below so the window still fits the screen.
    local maxH = math.max(150, getCore():getScreenHeight() - y - buttonH() - PAD * 4 - 20)
    local panel = ISRichTextPanel:new(PAD, y, innerW, maxH)
    panel:initialise()
    self:addChild(panel)
    panel:addScrollBars()
    panel.marginRight = scrolledRightMargin(panel)
    panel.background = false
    panel.clip = true
    panel.autosetheight = false
    panel.text = buildInfoText(self.info)
    panel:paginate()
    panel:setHeight(math.min(panel:getScrollHeight(), maxH))
    y = y + panel:getHeight() + PAD * 2

    y = self:addButtonRow(y, {
        { "UI_ServerRules_BackToRules", ServerRules_Window.onBackToRules, "backButton" },
        { "UI_ServerRules_Close", ServerRules_Window.close, "closeButton" },
    })
    self:finishLayout(y)
end

function ServerRules_Window:onInfoNews()
    if self.infoButton then self.infoButton:setEnable(false) end   -- until the server answers
    sendClientCommand(self.player, ServerRules.MODULE, ServerRules.CMD_INFO, {})
end

function ServerRules_Window:onEdit()
    self.editButton:setEnable(false)   -- until the server answers with the text to edit
    sendClientCommand(self.player, ServerRules.MODULE, ServerRules.CMD_EDIT, {})
end

function ServerRules_Window:onBackToRules()
    ServerRules.showWindow(self.data)
end

function ServerRules_Window:prerender()
    ISPanel.prerender(self)
    if self.banner then
        local b = self.banner
        if not b.tex then b.tex = ServerRules.getBannerTexture(b.file) end
        if b.tex then self:drawTextureScaled(b.tex, b.x, b.y, b.w, b.h, 1, 1, 1, 1) end
    end
    local title = (self.data.title and self.data.title ~= "") and self.data.title or getText("UI_ServerRules_DefaultTitle")
    self:drawTextCentre(title, self.width / 2, self.titleY, 1, 1, 1, 1, UIFont.Large)
end

function ServerRules_Window:allTicked()
    for i = 1, #self.ticks do
        if not self.ticked[i] then return false end
    end
    return true
end

function ServerRules_Window:updateAcceptButton()
    self.acceptButton:setEnable(self:allTicked() and not self.busy)
end

function ServerRules_Window:onTick(optionIndex, selected, ruleIndex)
    self.ticked[ruleIndex] = selected and true or false
    self:updateAcceptButton()
end

function ServerRules_Window:onAccept()
    if self.busy or not self:allTicked() then return end
    self.busy = true
    self.acceptSentAt = nowMs()
    self.statusLabel:setName(getText("UI_ServerRules_Saving"))
    self:updateAcceptButton()
    self.declineButton:setEnable(false)
    sendClientCommand(self.player, ServerRules.MODULE, ServerRules.CMD_ACCEPT, {
        version = self.data.version,
        steamId = tostring(getCurrentUserSteamID() or ""),
    })
end

function ServerRules_Window:startLeaving(reason)
    if self.leaving then return end
    self.leaving = true
    self.busy = true
    self:updateAcceptButton()
    self.declineButton:setEnable(false)
    for _, tick in ipairs(self.ticks) do tick.enable = false end
    self.statusLabel:setName(getText(reason == "timeout" and "UI_ServerRules_TimeUp" or "UI_ServerRules_Leaving"))
    sendClientCommand(self.player, ServerRules.MODULE, ServerRules.CMD_DECLINE, {
        reason = reason,
        steamId = tostring(getCurrentUserSteamID() or ""),
    })
    self.quitAt = nowMs() + LEAVE_DELAY_MS
    dbg("leaving: " .. reason)
end

function ServerRules_Window:onDecline()
    if self.busy then return end
    if not self.warned then
        self.warned = true
        self.warningLabel:setName(getText("UI_ServerRules_Warning"))
        return
    end
    self:startLeaving("declined")
end

function ServerRules_Window:update()
    ISPanel.update(self)
    local now = nowMs()

    -- Leaving: wait out the short delay, then quit (retrying while vanilla's quit cooldown is active)
    if self.quitAt then
        if now >= self.quitAt and quitToMenu() then self.quitAt = nil end
        return
    end

    -- Server didn't answer the Accept in time: let them try again
    if self.acceptSentAt and now - self.acceptSentAt > ACCEPT_TIMEOUT_MS then
        self.acceptSentAt = nil
        self.busy = false
        self.statusLabel:setName(getText("UI_ServerRules_NoResponse"))
        self.declineButton:setEnable(true)
        self:updateAcceptButton()
        return
    end

    -- Countdown
    if self.deadline and not self.acceptSentAt then
        local left = math.max(0, math.ceil((self.deadline - now) / 1000))
        self.statusLabel:setName(getText("UI_ServerRules_TimeLeft", string.format("%d:%02d", math.floor(left / 60), left % 60)))
        if left <= 0 then self:startLeaving("timeout") end
    end
end

function ServerRules_Window:close()
    if not self.readOnly then stopProtection() end
    self:setVisible(false)
    self:removeFromUIManager()
    if ServerRules.window == self then ServerRules.window = nil end
end

-- mode: "rules" (default) or "info" (Info-News view, read-only window only; info = its sections)
function ServerRules_Window:new(player, data, mode, info)
    local width = math.min(MAX_WIDTH, getCore():getScreenWidth() - 40)
    local o = ISPanel:new(0, 0, width, 200)
    setmetatable(o, self)
    self.__index = self
    o.player = player
    o.data = data
    o.mode = mode or "rules"
    o.info = info
    o.backgroundColor = { r = 0, g = 0, b = 0, a = 0.92 }
    o.borderColor = { r = 1, g = 0.85, b = 0.4, a = 0.8 }
    o.readOnly = data.readOnly == true      -- opened with the keybind after already accepting
    o.moveWithMouse = o.readOnly
    if not o.readOnly and (tonumber(data.timeLimit) or 0) > 0 then
        o.deadline = nowMs() + tonumber(data.timeLimit) * 1000
    end
    return o
end

---------------------------------------------------------
-- Showing / closing
---------------------------------------------------------
local function showWindow(data, mode, info)
    if ServerRules.window then ServerRules.window:close() end   -- e.g. rules changed while reading
    local w = ServerRules_Window:new(getPlayer(), data, mode, info)
    w:initialise()
    w:addToUIManager()
    w:setAlwaysOnTop(true)
    w:bringToTop()
    ServerRules.window = w
    if not w.readOnly and data.protect then startProtection() end
end
ServerRules.showWindow = showWindow   -- used by the window's "Back to Rules" button

---------------------------------------------------------
-- Asking the server on join (retried a few times in case the first message is too early)
---------------------------------------------------------
local FIRST_ASK_DELAY_MS = 3000
local RETRY_MS = 10000
local MAX_ASKS = 5

local asking = nil   -- { nextAt = ms, count = n } while waiting for the server's answer

local function onTickAsk()
    if not asking then
        Events.OnTick.Remove(onTickAsk)
        return
    end
    local player = getPlayer()
    if not player or nowMs() < asking.nextAt then return end
    -- Wait until fully in the world: messages sent before then never reach a dedicated server
    -- (same handshake check as the protection above)
    if getSpecificPlayer(player:getPlayerNum()) ~= player then return end
    if asking.count >= MAX_ASKS then
        dbg("no answer from server after " .. MAX_ASKS .. " tries (is ServerRules installed on the server?)")
        asking = nil
        return
    end
    asking.count = asking.count + 1
    asking.nextAt = nowMs() + RETRY_MS
    dbg("asking server, try " .. asking.count)
    sendClientCommand(player, ServerRules.MODULE, ServerRules.CMD_CHECK, {})
end

local function onGameStart()
    if not isClient() then return end   -- multiplayer only
    asking = { nextAt = nowMs() + FIRST_ASK_DELAY_MS, count = 0 }
    Events.OnTick.Add(onTickAsk)
end

local viewRequested = false   -- the player pressed the keybind and is waiting for the rules

local function onServerCommand(module, command, args)
    if module ~= ServerRules.MODULE then return end
    asking = nil   -- any answer means the server heard us
    dbg("server said: " .. tostring(command))

    if command == ServerRules.CMD_INFOSHOW then
        -- Only swap if the read-only rules window is still open (they may have closed it meanwhile)
        local w = ServerRules.window
        if w and w.readOnly then
            showWindow(w.data, "info", (args and args.sections) or {})
        end
    elseif command == ServerRules.CMD_BANNERPART then
        ServerRules.onBannerPart(args or {})
    elseif command == ServerRules.CMD_EDITDATA then
        viewRequested = false
        ServerRules.openEditor(args or {})
    elseif command == ServerRules.CMD_SAVED then
        if ServerRules.editor then ServerRules.editor:onSaved(args or {}) end
    elseif command == ServerRules.CMD_SHOW then
        viewRequested = false
        showWindow(args or {})
    elseif command == ServerRules.CMD_RECORDED or command == ServerRules.CMD_ACCEPTED or command == ServerRules.CMD_NONE then
        if command == ServerRules.CMD_NONE and viewRequested and getPlayer() then
            getPlayer():Say(getText("UI_ServerRules_NoRules"))
        elseif command == ServerRules.CMD_NONE and args and args.canSetup and getPlayer() then
            HaloTextHelper.addGoodText(getPlayer(), getText("UI_ServerRules_SetupHint", ServerRules.viewKeyName()))
        end
        viewRequested = false
        if ServerRules.window then ServerRules.window:close() end
    end
end

Events.OnGameStart.Add(onGameStart)
Events.OnServerCommand.Add(onServerCommand)

---------------------------------------------------------
-- Keybind: show the rules again (Options > Mod Options > Server Rules, default F9)
-- Same PZAPI.ModOptions approach as TraitRespec. Vanilla doesn't bind F9; TraitRespec uses F7
-- and F8 is commonly taken by other mods, so F9 is the first free one.
---------------------------------------------------------
local modOptions = PZAPI.ModOptions:create("ServerRules", "UI_ServerRules_ModOptionsTitle")
local viewKey = modOptions:addKeyBind("ViewRules", "UI_ServerRules_ViewKeybind", Keyboard.KEY_F9)

function ServerRules.viewKeyName() return getKeyName(viewKey:getValue()) end

local function onKeyStartPressed(key)
    if key ~= viewKey:getValue() then return end
    if not isClient() or not getPlayer() then return end

    if ServerRules.editor then return end   -- typing; closed with its own buttons

    local w = ServerRules.window
    if w then
        -- The read-only copy toggles closed; the must-accept window can't be closed this way
        if w.readOnly then w:close() end
        return
    end
    viewRequested = true
    sendClientCommand(getPlayer(), ServerRules.MODULE, ServerRules.CMD_VIEW, {})
end
Events.OnKeyStartPressed.Add(onKeyStartPressed)
