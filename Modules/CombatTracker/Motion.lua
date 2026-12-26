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

-- The light of each variant, by its key. `art`: as tools/bend.mjs names it. `seconds`: as FLOW, for the light.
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
    redoubt = { art = "sheen", color = { 0.75, 0.9, 1 }, seconds = 14 },
    shieldsworn = { art = "glint", color = { 0.8, 0.95, 1 }, seconds = 8, rhythm = "swell" },
    ironCreed = { art = "sheen", color = { 0.7, 1, 0.95 }, seconds = 18, rhythm = "breath" },
    infusion = { art = "sparks", color = { 1, 0.95, 0.65 }, seconds = 12 },
    divineFavor = { art = "sparks", color = { 1, 0.9, 0.55 }, seconds = 15, rhythm = "twinkle" },
    defensive = { art = "sparks", color = { 1, 1, 1 }, seconds = 36, rhythm = "twinkle" },
    vengeance = { art = "lightning", color = { 1, 1, 1 }, seconds = 21, rhythm = "heartbeat" },
    reckoning = { art = "lightning", color = { 1, 1, 1 }, seconds = 12, rhythm = "flicker" },
}
local HASTE = 0.15 -- how much sooner a light with a colour per count beats, per count

---Whether a buff's fill moves: only a painting does.
---@param buff AddonTrackerBuff
---@return boolean
function M:Moves(buff)
    return self:Of(buff, "fill") == self.fills.texture and self:Of(buff, "motion") ~= self.motions.still
end

---The light over a variant's fill.
---@param buff AddonTrackerBuff
---@param key string the variant's
---@return AddonTrackerLight?
function M:LightOf(buff, key)
    return self:Of(buff, "motion") == self.motions.alive and LIGHTS[key] or nil
end

---Has a fill flow on: up along an arc or a bar, and round a ring.
---@param button AddonAuraButton
---@param texture Texture
---@param shape AddonTrackerShape
---@param upright boolean it is a bar
---@param light AddonTrackerLight?
function M:Flow(button, texture, shape, upright, light)
    local seconds = (light and light.seconds or FLOW) / self.db.profile.speed
    -- Counterclockwise is up on the right.
    local degrees = (shape.side and WHEEL_TURN or RING_TURN) * (shape.side == 1 and 1 or -1)
    button:AddAuraAssignedAnimation(
        upright and Alive:Slide(button, texture, seconds) or Alive:Turn(button, texture, degrees, seconds)
    )
end

---Has a light flicker or swell, if it does.
---@param button AddonAuraButton
---@param texture Texture
---@param light AddonTrackerLight
---@param count number? for a buff with a colour per count
function M:Flicker(button, texture, light, count)
    if not light.rhythm then return end
    local pace = (1 - HASTE * ((count or 1) - 1)) / self.db.profile.speed
    button:AddAuraAssignedAnimation(Alive:Beat(button, texture, light.rhythm, pace))
end
