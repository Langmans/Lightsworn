local _, ns = ...

-- How a painted fill moves: the painting flows on, and can have a light over it that suits the buff, in a rhythm of
-- its own. The game plays it all by itself, looping, for as long as a slot has its buff.

---@type Addon
local Addon = ns
local M = Addon:GetModule("CombatTracker") --[[@as AddonCombatTracker]]

local FLOW = 24 -- seconds in which the painting moves on by its own length
-- How far a wheel or a ring turns for that: tools/bend.mjs puts the painting on it three times and twice.
local WHEEL_TURN, RING_TURN = 120, 180
local SLIDE = "PaladinCombatTrackerSlide" -- in CombatTracker.xml

-- The rhythms a light can have: how bright it gets, and in how many seconds, over and over.
local FLICKER = { { 1, 0.15 }, { 0.3, 0.35 }, { 0.9, 0.15 }, { 0.05, 0.9 }, { 0.05, 2.7 }, { 0.6, 0.15 }, { 0, 1.5 } }
local BLOW = { { 1, 0.2 }, { 0.45, 0.6 }, { 0.05, 2.6 }, { 0.05, 1.2 } }
local HEARTBEAT = { { 0.9, 0.25 }, { 0.25, 0.35 }, { 0.7, 0.25 }, { 0.1, 0.9 }, { 0.1, 1.2 } }
local SWELL = { { 0.9, 1.6 }, { 0.2, 2 } }
local BREATH = { { 0.8, 3 }, { 0.15, 3.6 } }
local TWINKLE = { { 1, 0.9 }, { 0.3, 1.2 }, { 0.8, 0.7 }, { 0.15, 1.7 } }

-- The light of each variant, by its key. `art`: as tools/bend.mjs names it. `seconds`: as FLOW, for the light.
---@type table<string, AddonTrackerLight>
local LIGHTS = {
    righteousness = { art = "lightning", color = { 0.65, 1, 0.95 }, seconds = 15, steps = FLICKER },
    crusader = { art = "flare", color = { 1, 0.9, 0.55 }, seconds = 8, steps = SWELL }, -- it is about speed
    command = { art = "flare", color = { 1, 0.6, 0.25 }, seconds = 18, steps = BLOW }, -- a hammer that comes down
    fury = { art = "flare", color = { 1, 0.45, 0.2 }, seconds = 21, steps = HEARTBEAT },
    light = { art = "glint", color = { 1, 0.95, 0.7 }, seconds = 18, steps = BREATH },
    wisdom = { art = "glint", color = { 0.8, 0.95, 1 }, seconds = 9 }, -- running water
    justice = { art = "sheen", color = { 1, 0.95, 0.75 }, seconds = 11 }, -- light along a blade
    holyShield = { art = "flare", color = { 1, 0.8, 0.35 }, seconds = 12, steps = BREATH },
    redoubt = { art = "sheen", color = { 0.75, 0.9, 1 }, seconds = 14 },
    shieldsworn = { art = "glint", color = { 0.8, 0.95, 1 }, seconds = 8, steps = SWELL },
    ironCreed = { art = "sheen", color = { 0.7, 1, 0.95 }, seconds = 18, steps = BREATH },
    infusion = { art = "sparks", color = { 1, 0.95, 0.65 }, seconds = 12 },
    divineFavor = { art = "sparks", color = { 1, 0.9, 0.55 }, seconds = 15, steps = TWINKLE },
    defensive = { art = "sparks", color = { 1, 1, 1 }, seconds = 36, steps = TWINKLE },
    vengeance = { art = "lightning", color = { 1, 1, 1 }, seconds = 21, steps = HEARTBEAT },
    reckoning = { art = "lightning", color = { 1, 1, 1 }, seconds = 12, steps = FLICKER },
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

---@param button AddonAuraButton
---@return AnimationGroup
local function Loop(button)
    local group = button:CreateAnimationGroup()
    group:SetLooping("REPEAT")
    return group
end

---Has a fill flow on: up along an arc or a bar, and round a ring.
---@param button AddonAuraButton
---@param texture Texture
---@param shape AddonTrackerShape
---@param upright boolean it is a bar
---@param light AddonTrackerLight?
function M:Flow(button, texture, shape, upright, light)
    local seconds = (light and light.seconds or FLOW) / self.db.profile.speed
    local group ---@type AnimationGroup
    if upright then
        local slides = button:CreateAnimationGroup(nil, SLIDE) --[[@as AddonTrackerSlide]]
        slides.Slide:SetTarget(texture)
        slides.Slide:SetDuration(seconds)
        group = slides
    else
        group = Loop(button)
        local turn = group:CreateAnimation("Rotation")
        turn:SetTarget(texture)
        -- Counterclockwise is up on the right.
        turn:SetDegrees((shape.side and WHEEL_TURN or RING_TURN) * (shape.side == 1 and 1 or -1))
        turn:SetDuration(seconds)
    end
    button:AddAuraAssignedAnimation(group)
end

---Has a light flicker or swell, if it does.
---@param button AddonAuraButton
---@param texture Texture
---@param light AddonTrackerLight
---@param count number? for a buff with a colour per count
function M:Flicker(button, texture, light, count)
    local steps = light.steps
    if not steps then return end
    local group, pace = Loop(button), (1 - HASTE * ((count or 1) - 1)) / self.db.profile.speed
    local before = steps[#steps][1]
    for order, step in ipairs(steps) do
        local fade = group:CreateAnimation("Alpha")
        fade:SetTarget(texture)
        fade:SetFromAlpha(before)
        fade:SetToAlpha(step[1])
        fade:SetDuration(step[2] * pace)
        fade:SetSmoothing("IN_OUT")
        fade:SetOrder(order)
        before = step[1]
    end
    button:AddAuraAssignedAnimation(group)
end
