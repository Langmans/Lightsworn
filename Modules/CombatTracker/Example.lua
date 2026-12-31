local _, ns = ...

-- The same drawing on frames of the addon's own: the preview, and a seal that fades out while the next comes in.

---@type Addon
local Addon = ns
local M = Addon:GetModule("CombatTracker") --[[@as AddonCombatTracker]]

local LEVELS = M.LEVELS
local EXAMPLE_LEFT, EXAMPLE_TIME = 0.65, "12"

-- The slots that are not a variant's own.
local SHARED = { flash = true, piece = true }

-- What a frame of the addon's own does with what an aura button is given: shows an example.
---@class AddonTrackerExample: AddonAuraButton
---@field spell number
---@field bar? StatusBar
---@field loops AnimationGroup[]
local Example = {}

---@param bar StatusBar
function Example:SetDurationBar(bar)
    bar:SetMinMaxValues(0, 1)
    bar:SetValue(EXAMPLE_LEFT)
    self.bar = bar
end

---@param text FontString
function Example:SetDurationText(text)
    text:SetText(EXAMPLE_TIME)
end

---@param icon Texture
function Example:SetIcon(icon)
    icon:SetTexture(C_Spell.GetSpellTexture(self.spell))
end

-- The count is as high as it goes. A bar that glides shows it once.
---@param bar StatusBar
---@param how table
function Example:SetApplicationBar(bar, how)
    if not how.interpolation then return end
    bar:SetMinMaxValues(how.minApplications, how.maxApplications)
    bar:SetValue(how.minApplications)
    bar:SetValue(how.maxApplications, how.interpolation)
end

---@param group AnimationGroup
function Example:AddAuraAssignedAnimation(group)
    group:Play()
    self.loops[#self.loops + 1] = group
end

---@param parent Frame
---@param level number above the parent's
---@param spell number whose icon it shows
---@return AddonTrackerExample
local function ExampleButton(parent, level, spell)
    local button = CreateFrame("Frame", nil, parent) --[[@as AddonTrackerExample]]
    for name, method in pairs(Example) do
        button[name] = method
    end
    button.spell, button.loops = spell, {}
    button:SetAllPoints(parent)
    button:SetFrameLevel(parent:GetFrameLevel() + level)
    return button
end

---The preview: the same slots on frames of the addon's own, of each buff the first variant. Of two that share a place
---only the first.
---@param build AddonTrackerBuild
function M.DrawExample(build)
    local shapes = M.NewShapes(build)
    build.shapes = shapes
    M:AddSwing(build, shapes, EXAMPLE_LEFT)
    for index, placed in ipairs(M.layout) do
        local first = placed.buff.variants[1]
        M:AddSlots(shapes[index], function(variant, count, draw)
            if placed.after or variant ~= first and not SHARED[variant.key] then return end
            draw(ExampleButton(build, 2 + count * LEVELS, first.spells[1]))
        end)
        M:AddWildSlots(build, shapes[index], function(surge, variant, level, draw)
            if variant == first then draw(ExampleButton(surge.frame, 2 + level, first.spells[1])) end
        end)
    end
end

---The fill of a buff on a frame of the addon's own, below the slots: the game hides a slot at once. An arc or a ring
---stands still in it until ComeIn.
---@param build AddonTrackerBuild
---@param buff string its key
---@param key string the variant's
---@return AddonTrackerExample? nil when the buff has no place
---@return AddonTrackerShape?
function M:Copy(build, buff, key)
    for index, placed in ipairs(self.layout) do
        if placed.buff.key == buff then
            local frame, shape = ExampleButton(build, 2, 0), build.shapes[index]
            self:Fill(frame, shape, key)
            return frame, shape
        end
    end
end

---A seal's fill, to fade out in.
---@param build AddonTrackerBuild
---@param key string the seal's
---@return AddonTrackerGhost? nil when the seal has no place
local function Ghost(build, key)
    local ghost = build.ghosts[key]
    if ghost then return ghost end
    local frame = M:Copy(build, "seal", key)
    if not frame then return end
    M:ComeIn(frame)
    local fade = frame:CreateAnimationGroup()
    local alpha = fade:CreateAnimation("Alpha")
    alpha:SetFromAlpha(M:Opacity("seal"))
    alpha:SetToAlpha(0)
    alpha:SetDuration(M.db.profile.appearTime)
    fade:SetScript("OnFinished", function()
        frame:Hide()
    end)
    ghost = {
        frame = frame,
        bar = frame.bar --[[@as StatusBar]],
        fade = fade,
    }
    build.ghosts[key] = ghost
    return ghost
end

local lastSeal, lastSealAt ---@type string?, number

---You cast a seal: the one before fades out while the new one comes in.
---@param key string
function M:SealCast(key)
    local old, now = lastSeal, GetTime()
    local left = old and 1 - (now - lastSealAt) / Addon.SEAL_LASTS or 0
    lastSeal, lastSealAt = key, now
    if not old or old == key or left <= 0 or not self.build then return end
    if self.db.profile.appear == self.NO_ANIMATION then return end
    local ghost = Ghost(self.build, old)
    if not ghost then return end
    ghost.bar:SetValue(left)
    ghost.frame:Show()
    for _, loop in ipairs(ghost.frame.loops) do
        loop:Play()
    end
    ghost.fade:Stop()
    ghost.fade:Play()
end
