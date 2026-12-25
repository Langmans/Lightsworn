local _, ns = ...

-- How a buff comes in: one of LibAnimate's animations. The library moves a frame itself, so it has to be told
-- when, and in combat WoW: Forever tells no addon that a buff came. So its keyframes are made into an animation
-- of the game's own, which the game plays by itself on a slot that gets a buff.

---@type Addon
local Addon = ns
local M = Addon:GetModule("CombatTracker") --[[@as AddonCombatTracker]]

local LibAnimate = LibStub("LibAnimate") --[[@as AddonLibAnimate]]

local FARTHEST = 60 -- the library's distances are for whole windows

---An easing of the library as the game's nearest: by its name, or by the points of its curve.
---@param easing string|number[]|nil
---@return SmoothingType
local function Smoothing(easing)
    if type(easing) == "table" then return easing[2] > easing[1] and "OUT" or "IN" end
    local name = easing or ""
    if name:find("^easeInOut") then return "IN_OUT" end
    return name:find("^easeIn") and "IN" or name:find("^easeOut") and "OUT" or "NONE"
end

---The animations a buff can come in with, by the name the options show: those that end where they started.
---@return table<string, string>
function M:AppearNames()
    ---@type table<string, string>
    local names = {}
    for _, list in ipairs({ LibAnimate:GetEntranceAnimations(), LibAnimate:GetAttentionAnimations() }) do
        for _, name in ipairs(list) do
            local words = name:gsub("%u", " %0"):lower()
            names[name] = words:sub(1, 1):upper() .. words:sub(2)
        end
    end
    return names
end

---An animation of the library as one of the game's. Its steps run one after another, and the game keeps what a
---finished step moved and grew until the last one ends: so each step only has the difference with the one before.
---@param frame Frame
---@param name string
---@param seconds number
---@param x number the middle it grows from, from that of the frame
---@param y number
---@param opacity number the frame's own, which it fades up to
---@return AnimationGroup? nil when the library does not have it
function M:Animation(frame, name, seconds, x, y, opacity)
    local found = LibAnimate:GetAnimationInfo(name)
    if not found then return end
    local group = frame:CreateAnimationGroup()
    local distance = math.min(found.defaultDistance or 0, FARTHEST)
    ---@param offsetX number
    ---@param offsetY number
    ---@return Translation?
    local function Move(offsetX, offsetY)
        if offsetX == 0 and offsetY == 0 then return end
        local move = group:CreateAnimation("Translation")
        move:SetOffset(offsetX * distance, offsetY * distance)
        return move
    end
    local first = found.keyframes[1]
    -- Takes no time: where it starts from.
    Move(first.translateX or 0, first.translateY or 0)
    for step = 1, #found.keyframes - 1 do
        local from, to = found.keyframes[step], found.keyframes[step + 1]
        local length, smoothing = (to.progress - from.progress) * seconds, Smoothing(from.easing)
        ---@param animation Animation?
        local function Time(animation)
            if not animation then return end
            animation:SetOrder(step)
            animation:SetDuration(length)
            animation:SetSmoothing(smoothing)
        end
        -- In every step, for one without any animation would take no time.
        local fade = group:CreateAnimation("Alpha")
        fade:SetFromAlpha((from.alpha or 1) * opacity)
        fade:SetToAlpha((to.alpha or 1) * opacity)
        Time(fade)
        Time(Move((to.translateX or 0) - (from.translateX or 0), (to.translateY or 0) - (from.translateY or 0)))
        local before, after = from.scale or 1, to.scale or 1
        local start = step == 1 and before or 1
        if start ~= 1 or before ~= after then
            local grow = group:CreateAnimation("Scale")
            grow:SetOrigin("CENTER", x, y)
            grow:SetScaleFrom(start, start)
            grow:SetScaleTo(start * after / before, start * after / before)
            Time(grow)
        end
    end
    return group
end
