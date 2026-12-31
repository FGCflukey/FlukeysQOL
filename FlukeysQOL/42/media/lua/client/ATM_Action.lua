-- ATM_Action.lua
-- Timed action for cashing out credit cards at ATMs

require "TimedActions/ISBaseTimedAction"

CashOutATMAction = ISBaseTimedAction:derive("CashOutATMAction")

local DEBUG = false
local function dbg(msg) if DEBUG then print("[ATM-Step] " .. tostring(msg)) end end

-----------------------------------------------------
-- STEP IN / STEP OUT
-- Normal play leaves the player standing in the middle of
-- the next tile, a long reach from the ATM. On start we
-- slide them up to a fixed distance from the ATM's centre.
-- The ATM's front face sits inside its own tile, so this
-- crosses a little way past the tile edge -- positions are
-- set directly (no walking), so the ATM's collision never
-- gets a say. They're put back where they were when done.
--
-- The local client owns its player's position in MP, so
-- these small moves sync to others like normal walking.
--
-- stepState[character] survives between queued actions, so
-- "Cash out ALL" steps in once and steps back once at the
-- very end instead of bobbing in and out per card.
-----------------------------------------------------
local STOP_GAP    = 0.42   -- end this far from the ATM tile's centre (smaller = closer)
local MAX_SLIDE   = 0.9    -- never slide further than this in total
local SLIDE_SPEED = 0.03   -- tiles per update while sliding (in and back out)
local NEAR        = 0.15   -- "still standing where we put them" tolerance

local stepState = {}
-- Players currently sliding back out after the action ended.
-- Driven by OnPlayerUpdate (below) because the timed action
-- is already finished by then. { x, y = destination,
-- lx, ly = where we last put them }
local slidingBack = {}

local function placeAt(chr, x, y)
    -- Set current, last and next together so the engine
    -- sees no movement delta (no walk anim, no collision pass).
    chr:setX(x); chr:setY(y)
    chr:setLastX(x); chr:setLastY(y)
    chr:setNextX(x); chr:setNextY(y)
end

local function dist2(ax, ay, bx, by)
    local dx, dy = ax - bx, ay - by
    return dx * dx + dy * dy
end

local function computeStepTarget(chr, atm)
    local asq = atm and atm:getSquare()
    local psq = chr:getSquare()
    if not asq or not psq then return nil end
    if asq == psq then return nil end

    local px, py = chr:getX(), chr:getY()
    local dx = (asq:getX() + 0.5) - px
    local dy = (asq:getY() + 0.5) - py
    local len = math.sqrt(dx * dx + dy * dy)
    if len <= STOP_GAP then return nil end   -- already close enough

    local slide = math.min(len - STOP_GAP, MAX_SLIDE)
    return px + dx / len * slide, py + dy / len * slide
end

-- Straight N/S/E/W facing from the player toward the ATM
-- tile's centre, picked by whichever axis the ATM is mostly
-- along. Worked out once from the original standing spot and
-- reused for every card: re-aiming from the stepped-in spot
-- (right up against the ATM) swings to odd angles because
-- any small sideways offset becomes a big angle up close.
local function cardinalFacing(chr, atm)
    local asq = atm and atm:getSquare()
    if not asq then return nil end
    local dx = (asq:getX() + 0.5) - chr:getX()
    local dy = (asq:getY() + 0.5) - chr:getY()
    if math.abs(dx) < 0.01 and math.abs(dy) < 0.01 then return nil end
    if math.abs(dx) >= math.abs(dy) then
        return (dx > 0 and 1 or -1), 0
    end
    return 0, (dy > 0 and 1 or -1)
end

local function applyFacing(chr, fx, fy, atm)
    if fx then
        chr:faceLocationF(chr:getX() + fx * 5, chr:getY() + fy * 5)
    elseif atm then
        chr:faceThisObject(atm)
    end
end

-- True if another ATM cash-out is queued right after this one.
local function nextIsCashOut(chr)
    local q = ISTimedActionQueue.getTimedActionQueue(chr)
    local nxt = q and q.queue and q.queue[2]
    return nxt ~= nil and nxt.Type == "CashOutATMAction"
end

-- Put the player back where they stood before stepping in,
-- but only if they're still at the stepped-in spot (if they
-- walked off to cancel, leave them be).
local function stepBack(chr)
    local st = stepState[chr]
    stepState[chr] = nil
    if not st or chr:isDead() then return end

    local cx, cy = chr:getX(), chr:getY()
    if dist2(cx, cy, st.tx, st.ty) < NEAR * NEAR then
        -- Slide back over a few frames instead of snapping,
        -- which caused a visible stutter.
        slidingBack[chr] = { x = st.ox, y = st.oy, lx = cx, ly = cy }
        dbg(string.format("sliding back to %.2f,%.2f", st.ox, st.oy))
    else
        dbg(string.format("not stepping back, player moved (%.2f,%.2f)", cx, cy))
    end
end

local function OnPlayerUpdate_ATMSlideBack(chr)
    local sb = slidingBack[chr]
    if not sb then return end

    -- Player took control (walked, or got moved by something
    -- else) -- stop steering them.
    local cx, cy = chr:getX(), chr:getY()
    if chr:isDead() or chr:isPlayerMoving() or dist2(cx, cy, sb.lx, sb.ly) > 0.05 * 0.05 then
        slidingBack[chr] = nil
        dbg(string.format("slide back interrupted at %.2f,%.2f", cx, cy))
        return
    end

    local dx, dy = sb.x - cx, sb.y - cy
    local d = math.sqrt(dx * dx + dy * dy)
    if d <= SLIDE_SPEED then
        placeAt(chr, sb.x, sb.y)
        slidingBack[chr] = nil
        dbg(string.format("stepped back to %.2f,%.2f", sb.x, sb.y))
    else
        local nx, ny = cx + dx / d * SLIDE_SPEED, cy + dy / d * SLIDE_SPEED
        placeAt(chr, nx, ny)
        sb.lx, sb.ly = nx, ny
    end
end
Events.OnPlayerUpdate.Add(OnPlayerUpdate_ATMSlideBack)

-----------------------------------------------------
-- ACTION VALIDITY
-----------------------------------------------------
function CashOutATMAction:isValid()
    return self.character and not self.character:isDead()
end

-----------------------------------------------------
-- START
-----------------------------------------------------
function CashOutATMAction:start()
    -- Step in (or keep the existing step from a previous card).
    -- If they start again while still sliding back out, keep
    -- the original standing spot as the place to return to.
    local chr = self.character
    local back = slidingBack[chr]
    slidingBack[chr] = nil
    local st = stepState[chr]
    if st and dist2(chr:getX(), chr:getY(), st.tx, st.ty) < NEAR * NEAR then
        dbg("continuing from previous card's step")
    else
        local tx, ty = computeStepTarget(chr, self.atm)
        if tx then
            local fx, fy = cardinalFacing(chr, self.atm)
            stepState[chr] = {
                ox = back and back.x or chr:getX(),
                oy = back and back.y or chr:getY(),
                tx = tx, ty = ty,
                fx = fx, fy = fy,
            }
            dbg(string.format("step in from %.2f,%.2f to %.2f,%.2f",
                chr:getX(), chr:getY(), tx, ty))
        else
            stepState[chr] = nil
            dbg("no step target (already close, same tile or no square)")
        end
    end

    -- Face the ATM once per card (not in update, which fought
    -- the animation). Uses the facing stored at step-in so every
    -- card in a "Cash out ALL" faces the same, correct way.
    local cur = stepState[chr]
    local fx, fy
    if cur then
        fx, fy = cur.fx, cur.fy
    else
        fx, fy = cardinalFacing(chr, self.atm)
    end
    applyFacing(chr, fx, fy, self.atm)
    dbg("facing " .. tostring(fx) .. "," .. tostring(fy))

    -- Use looting animation instead of crafting
    if self.setActionAnim then
        self:setActionAnim("Loot")
    end
    if self.setAnimVariable then
        self:setAnimVariable("LootPosition", "Mid")
    end

    -- Save & unequip primary
    if not self.originalPrimary then
        self.originalPrimary = self.character:getPrimaryHandItem()
    end

    if self.originalPrimary then
        self.character:removeFromHands(self.originalPrimary)
    end

    -- Play ATM sound
    local emitter = self.character:getEmitter()
    if emitter then
        self.atmSound = emitter:playSound("ATM_Machine")
    end
end

-----------------------------------------------------
-- UPDATE
-----------------------------------------------------
function CashOutATMAction:update()
    -- Slide toward the step-in spot
    local st = stepState[self.character]
    if st and not st.arrived then
        local cx, cy = self.character:getX(), self.character:getY()
        local dx, dy = st.tx - cx, st.ty - cy
        local d = math.sqrt(dx * dx + dy * dy)
        if d <= SLIDE_SPEED then
            placeAt(self.character, st.tx, st.ty)
            st.arrived = true
            local sq = self.character:getSquare()
            dbg(string.format("arrived at step-in spot, engine square now %s,%s",
                tostring(sq and sq:getX()), tostring(sq and sq:getY())))
        else
            placeAt(self.character, cx + dx / d * SLIDE_SPEED, cy + dy / d * SLIDE_SPEED)
        end
    end

    -- No more forced facing here (prevents turning away)
    -- Sound loop safety
    local emitter = self.character:getEmitter()
    if emitter and self.atmSound and not emitter:isPlaying(self.atmSound) then
        self.atmSound = emitter:playSound("ATM_Machine")
    end
end

-----------------------------------------------------
-- RESTORE PRIMARY HAND
-----------------------------------------------------
local function restorePrimary(self)
    if self.originalPrimary and not self.character:isDead() then
        self.character:setPrimaryHandItem(self.originalPrimary)
    end
end

-----------------------------------------------------
-- STOP
-----------------------------------------------------
function CashOutATMAction:stop()
    local emitter = self.character:getEmitter()
    if emitter and self.atmSound then
        emitter:stopSound(self.atmSound)
    end

    restorePrimary(self)
    stepBack(self.character)
    ISBaseTimedAction.stop(self)
end

-----------------------------------------------------
-- PERFORM
-----------------------------------------------------
function CashOutATMAction:perform()
    -- Stop sound
    local emitter = self.character:getEmitter()
    if emitter and self.atmSound then
        emitter:stopSound(self.atmSound)
    end

    -----------------------------------------------------
    -- HAND OFF TO SERVER (MP-safe)
    --
    -- Server does the authoritative find+remove+payout AND
    -- syncs it properly via sendAddItemToContainer /
    -- sendRemoveItemFromContainer. No client-side prediction
    -- needed anymore -- the server-side sync is instant and
    -- reliable now that it's using the right functions.
    -----------------------------------------------------
    sendClientCommand(self.character, "ATM", "cashOut", {})

    restorePrimary(self)
    if nextIsCashOut(self.character) then
        dbg("another card queued, staying stepped in")
    else
        stepBack(self.character)
    end
    ISBaseTimedAction.perform(self)
end

-----------------------------------------------------
-- CONSTRUCTOR
-----------------------------------------------------
function CashOutATMAction:new(character, atm, card)
    local o = ISBaseTimedAction.new(self, character)
    o.character = character
    o.atm = atm
    o.card = card -- kept for compatibility, not relied on
    o.maxTime = 600
    o.stopOnWalk = true
    o.stopOnRun = true
    o.useProgressBar = true

    o.originalPrimary = character:getPrimaryHandItem()

    return o
end

-----------------------------------------------------
-- SERVER RESULT FEEDBACK (chat bubble)
--
-- The server can't reliably trigger Say() on a specific
-- client from server-side Lua, so it sends the outcome back
-- and the owning client says it locally instead.
-----------------------------------------------------
local function OnServerCommand(module, command, args)
    if module ~= "ATM" or command ~= "result" then return end

    local player = getPlayer()
    if not player then return end

    if args.reason == "noCard" then
        player:Say("Card not found.")
    elseif args.payout and args.payout > 0 then
        player:Say("Withdrew $" .. args.payout)
    else
        player:Say("Transaction failed")
    end
end
Events.OnServerCommand.Add(OnServerCommand)