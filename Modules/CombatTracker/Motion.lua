local _, ns = ...

-- How a painted fill moves: the painting flows on, and can have a light over it that suits the buff, in a rhythm of
-- its own. LibComeAlive makes the animations, and the game plays them for as long as a slot has its buff.

---@type Addon
local Addon = ns
local M = Addon:GetModule("CombatTracker") --[[@as AddonCombatTracker]]
local Alive = LibStub("LibComeAlive-1.0") --[[@as LibComeAlive]]

local FLOW = 24 -- seconds in which the painting moves on by its own length
-- How far a wheel or a ring turns for that: tools/bend.mjs puts the painting on it three times and twice.
local WHEEL_TURN, RING_TURN = 120, 180

-- The light of each painting. `art`: as tools/bend.mjs names it. `seconds`: as FLOW, for the light.
---@type table<string, AddonTrackerLight>
local LIGHTS = {
    righteousness = { art = "lightning", color = { 0.65, 1, 0.95 }, seconds = 15, rhythm = "flicker" },
    crusader = { art = "flare", color = { 1, 0.9, 0.55 }, seconds = 8, rhythm = "swell" }, -- it is about speed
    command = { art = "flare", color = { 1, 0.6, 0.25 }, seconds = 18, rhythm = "blow" }, -- a hammer that comes down
    fury = { art = "flare", color = { 1, 0.45, 0.2 }, seconds = 21, rhythm = "heartbeat" },
    light = { art = "glint", color = { 1, 0.95, 0.7 }, seconds = 18, rhythm = "breath" },
    wisdom = { art = "glint", color = { 0.8, 0.95, 1 }, seconds = 9 }, -- running water
    justice = { art = "sheen", color = { 1, 0.95, 0.75 }, seconds = 11 }, -- light along a blade
    holyShield = { art = "flare", color = { 1, 0.8, 0.35 }, seconds = 12, rhythm = "breath" },
    redoubt = { art = "sheen", color = { 1, 0.8, 0.55 }, seconds = 14 },
    shieldsworn = { art = "glint", color = { 0.8, 0.95, 1 }, seconds = 8, rhythm = "swell" },
    ironCreed = { art = "sheen", color = { 0.7, 1, 0.95 }, seconds = 18, rhythm = "breath" },
    infusion = { art = "sparks", color = { 1, 0.95, 0.65 }, seconds = 12 },
    divineFavor = { art = "sparks", color = { 1, 0.9, 0.55 }, seconds = 15, rhythm = "twinkle" },
    defensive = { art = "sparks", color = { 1, 1, 1 }, seconds = 36, rhythm = "twinkle" },
    bulwark = { art = "sheen", color = { 0.75, 0.9, 1 }, seconds = 12, rhythm = "breath" },
    freedom = { art = "sheen", color = { 1, 0.8, 0.45 }, seconds = 12 },
    forbearance = { art = "sheen", color = { 1, 0.85, 0.5 }, seconds = 20, rhythm = "breath" },
    vengeance = { art = "lightning", color = { 0.6, 1, 0.9 }, seconds = 21, rhythm = "heartbeat" },
    reckoning = { art = "lightning", color = { 1, 1, 1 }, seconds = 12, rhythm = "flicker" },
    vigil = { art = "sheen", color = { 1, 1, 0.75 }, seconds = 14, rhythm = "breath" },
    embers = { art = "flare", color = { 1, 0.85, 0.5 }, seconds = 12, rhythm = "breath" },
    paleIron = { art = "sheen", color = { 0.75, 0.9, 1 }, seconds = 14 },
    paleMarble = { art = "lightning", color = { 1, 1, 1 }, seconds = 21, rhythm = "heartbeat" },
}

---Whether a buff's fill moves: only a painting does.
---@param buff AddonTrackerBuff
---@return boolean
function M:Moves(buff)
    return self:Painted(buff) and self:Of(buff, "motion") ~= self.motions.still
end

---The light over a variant's fill, when that is a painting.
---@param buff AddonTrackerBuff
---@param key string the variant's
---@return AddonTrackerLight?
function M:LightOf(buff, key)
    return self:Of(buff, "motion") == self.motions.alive and LIGHTS[self:Art(buff, key)] or nil
end

---What turns in a button that is being drawn, until ComeIn has it move.
---@type table<Frame, LibComeAliveTurn[]>
local turning = setmetatable({}, { __mode = "k" })

---Has a fill flow on: along an arc or a bar, and round a ring. What turns does so from ComeIn.
---@param button AddonAuraButton
---@param texture Texture
---@param shape AddonTrackerShape
---@param straight boolean it is a bar
---@param light AddonTrackerLight?
function M:Flow(button, texture, shape, straight, light)
    local seconds = (light and light.seconds or FLOW) / self.db.profile.speed
    if straight then
        button:AddAuraAssignedAnimation(Alive:Slide(button, texture, seconds, false, Addon.NAME))
        return
    end
    -- Counterclockwise is up on the right.
    local degrees = (shape.side and WHEEL_TURN or RING_TURN) * (shape.side == 1 and 1 or -1)
    local turns = turning[button] or {}
    turning[button] = turns
    turns[#turns + 1] = { texture, degrees, seconds }
end

---Has all that was drawn in a button come in, and what turns in it turn: one animation, or the game turns it faster
---and faster (see LibComeAlive's Entrance).
---@param button AddonAuraButton
---@param name string? of the animation; at once without it, or when there is none by that name
---@param options LibComeAliveEntrance?
function M:ComeIn(button, name, options)
    local turns = turning[button]
    turning[button] = nil
    options = options or {} --[[@as LibComeAliveEntrance]]
    options.turns = turns
    local entrance = name and Alive:Entrance(button, name, self.db.profile.appearTime, options)
    if entrance then
        button:AddAuraAssignedAnimation(entrance)
        return
    end
    for _, turn in ipairs(turns or {}) do
        button:AddAuraAssignedAnimation(Alive:Turn(button, turn[1], turn[2], turn[3]))
    end
end

---Has a light flicker or swell, if it does.
---@param button AddonAuraButton
---@param texture Texture
---@param light AddonTrackerLight
function M:Flicker(button, texture, light)
    if not light.rhythm then return end
    button:AddAuraAssignedAnimation(Alive:Beat(button, texture, light.rhythm, 1 / self.db.profile.speed))
end
