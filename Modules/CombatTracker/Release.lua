local _, ns = ...

-- The Echo that goes off. With Unsealed Wrath each swing that lands keeps a copy of the seal it was made with, and
-- the first that lands with another seal sets them all off. The game hides the Echo at that moment, and in a fight
-- does not say so: it is worked out from your seals and swings, and a copy of the bar bursts in its place.

---@type Addon
local Addon = ns
local M = Addon:GetModule("CombatTracker") --[[@as AddonCombatTracker]]

local KEPT = 15 -- seconds a copy stays
local WITH_SWING = 0.25 -- seconds: a holy hit this soon after a swing is a seal's, so the swing landed
local PHYSICAL, HOLY = 1, 2 -- schools
local SECONDS, GROWN = 0.7, 1.25 -- of a burst: how long, and how large it gets
local GLARE = 0.6 -- how bright the light over it is

local echo = M.buffs[1]
---@type table<string, boolean>
local leaves = {} -- the seals that leave copies
for _, buff in ipairs(M.buffs) do
    if buff.key == "echo" then echo = buff end
end
for _, variant in ipairs(echo.variants) do
    leaves[variant.key] = true
end

local seal, sealEnds ---@type string?, number
local swungWith, swungAt ---@type string?, number the seal of a swing nobody knows of yet whether it landed
local stored, storedEnds ---@type string?, number the seal there are copies of

---@param key string the seal you cast
function M:SealOn(key)
    seal, sealEnds = key, GetTime() + Addon.SEAL_LASTS
end

function M:SealOff()
    seal = nil
end

---Whether the Echo has a place.
---@return boolean
function M:ShowsEcho()
    for _, placed in ipairs(self.layout) do
        if placed.buff == echo then return true end
    end
    return false
end

---Whether something happens when the Echo goes off, so that has to be followed.
---@return boolean
function M:WantsRelease()
    local profile = self.db.profile
    return (profile.burst or profile.soundBurst ~= Addon.NO_SOUND) and self:ShowsEcho() and self:Has(echo)
end

---You swung.
function M:SwungWithSeal()
    local now = GetTime()
    swungWith, swungAt = seal and now < sealEnds and seal or nil, now
end

---A hit of yours on the target: it may tell that the last swing landed.
---@param school number? nil: hidden
function M:HitLanded(school)
    if not swungWith then return end
    local now = GetTime()
    if school ~= PHYSICAL and (school ~= HOLY or now - swungAt > WITH_SWING) then return end
    local with = swungWith
    swungWith = nil
    local released = stored ~= with and stored and now < storedEnds and stored or nil
    stored, storedEnds = leaves[with] and with or nil, now + KEPT
    if not released or not self.build or not self:WantsRelease() then return end
    self:Burst(self.build, released)
    Addon.PlaySound(self.db.profile.soundBurst)
end

---A whole bar of the Echo that grows and fades, on a frame of the addon's own. Its painting does not turn meanwhile.
---@param build AddonTrackerBuild
---@param key string the seal's
---@return AddonTrackerBurst?
local function NewBurst(build, key)
    local frame, shape = M:Copy(build, echo.key, key)
    if not frame or not shape then return end
    if frame.bar then frame.bar:SetValue(1) end
    local light = shape:PlainFill(frame, M:Color(key))
    light:SetBlendMode("ADD")
    light:SetAlpha(GLARE)
    local group = frame:CreateAnimationGroup()
    local fade = group:CreateAnimation("Alpha")
    fade:SetFromAlpha(M:Opacity(echo.key))
    fade:SetToAlpha(0)
    fade:SetDuration(SECONDS)
    local grow = group:CreateAnimation("Scale")
    -- An arc grows from the character, what is below it from its own middle.
    grow:SetOrigin("CENTER", shape.x, shape.y)
    grow:SetScaleFrom(1, 1)
    grow:SetScaleTo(GROWN, GROWN)
    grow:SetDuration(SECONDS)
    group:SetScript("OnFinished", function()
        frame:Hide()
    end)
    return { frame = frame, bar = frame.bar, group = group }
end

---The copies go off.
---@param build AddonTrackerBuild
---@param key string the seal's
function M:Burst(build, key)
    if not self.db.profile.burst then return end
    local burst = build.bursts[key] or NewBurst(build, key)
    if not burst then return end
    build.bursts[key] = burst
    burst.frame:Show()
    for _, loop in ipairs(burst.frame.loops) do
        loop:Play()
    end
    burst.group:Stop()
    burst.group:Play()
end
