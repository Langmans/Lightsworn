local _, ns = ...

-- The Echo that goes off. The game hides it at that moment, and in a fight does not say so: Modules\EchoWatch.lua works
-- out when it is, and a copy of the bar bursts in its place.

---@type Addon
local Addon = ns
local M = Addon:GetModule("CombatTracker") --[[@as AddonCombatTracker]]

local SECONDS, GROWN = 0.7, 1.25 -- of a burst: how long, and how large it gets
local GLARE = 0.6 -- how bright the light over it is

local echo = M.buffs[1]
for _, buff in ipairs(M.buffs) do
    if buff.key == "echo" then echo = buff end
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

---The copies of a seal went off.
---@param _ string the message
---@param key string the seal's
function M:OnEchoReleased(_, key)
    if not self.build or not self:WantsRelease() then return end
    self:Burst(self.build, key)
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
