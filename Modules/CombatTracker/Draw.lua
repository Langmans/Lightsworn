local _, ns = ...

-- Draws the layout. Behind every arc, ring and bar (Shape.lua) lies a dark band with a grey rim, which always shows. On
-- top the game draws the buffs, in slots of its aura containers (Slots.lua). A slot is closed once it is made, so
-- another look means new containers.

---@type Addon
local Addon = ns
local M = Addon:GetModule("CombatTracker") --[[@as AddonCombatTracker]]

local LEVELS = M.LEVELS

---Has a container start looking, once its slots are there: at the buffs that already run too.
---@param container AddonAuraContainer
local function Start(container)
    container:SetEnabled(true)
    container:UpdateAllAuras()
end

---A container of the game's for buffs of `unit`, still off.
---@param parent Frame
---@param unit string
---@return AddonAuraContainer
local function Container(parent, unit)
    local container = CreateFrame("AuraContainer", nil, parent, "CustomAuraContainerTemplate") --[[@as AddonAuraContainer]]
    container:SetAllPoints(parent)
    container:SetFrameLevel(parent:GetFrameLevel() + 2)
    container:SetEditModePreviewEnabled(false)
    container:SetUnit(unit)
    container:SetEnabled(false)
    return container
end

---Which auras of a unit the game looks through for a buff.
---@param buff AddonTrackerBuff
---@return string
local function Filter(buff)
    if buff.onTarget then return buff.helps and "HELPFUL|PLAYER" or "HARMFUL|PLAYER" end
    return buff.debuff and "HARMFUL" or "HELPFUL"
end

---A slot for a variant of a buff.
---@param container AddonAuraContainer
---@param buff AddonTrackerBuff
---@param variant AddonTrackerVariant
---@param count number
---@param level number of its frame, above the container's
---@param draw fun(button: AddonAuraButton)
local function AddSlot(container, buff, variant, count, level, draw)
    ---@type table<number, boolean>
    local spells = {}
    for _, id in ipairs(variant.spells) do
        spells[id] = true
    end
    local key = buff.key .. ":" .. variant.key
    if count > 1 then key = key .. ":" .. count end
    container:AddAuraSlot(key, Filter(buff), {
        candidateFilters = { includeSpellIDs = spells },
        ---@param button AddonAuraButton
        initializeFrame = function(button)
            button:SetAllPoints(container)
            button:SetFrameLevel(container:GetFrameLevel() + level)
            button:EnableMouse(false)
            draw(button)
        end,
    })
end

---The container of what comes after a shield, in a frame of its own to hide it by.
---@param build AddonTrackerBuild
---@return AddonAuraContainer
local function After(build)
    local after = CreateFrame("Frame", nil, build) --[[@as AddonTrackerAfter]]
    after:SetAllPoints(build)
    after.container = Container(after, "player")
    build.after = after
    return after.container
end

---The real thing: the layout with the game filling it in.
---@param build AddonTrackerBuild
local function DrawLive(build)
    local shapes = M.NewShapes(build)
    build.shapes = shapes
    M:AddSwing(build, shapes, 0)
    build.player, build.target = Container(build, "player"), Container(build, "target")
    for index, placed in ipairs(M.layout) do
        local buff = placed.buff
        local container = placed.after and After(build) or buff.onTarget and build.target or build.player
        M:AddSlots(shapes[index], function(variant, count, draw)
            AddSlot(container, buff, variant, count, count * LEVELS, draw)
        end)
        M:AddWildSlots(build, shapes[index], function(surge, variant, level, draw)
            local unit = buff.onTarget and "target" or "player"
            local wild = surge.containers[unit]
            if not wild then
                wild = Container(surge.frame, unit)
                surge.containers[unit] = wild
            end
            AddSlot(wild, buff, variant, 1, level, draw)
        end)
    end
    Start(build.player)
    Start(build.target)
    if build.after then Start(build.after.container) end
    for _, surge in pairs(build.surges) do
        for _, container in pairs(surge.containers) do
            Start(container)
        end
    end
end

---What the drawing depends on, in one string.
---@return string
local function Signature()
    local profile = M.db.profile
    local parts = { profile.style, profile.back, profile.below, profile.icons }
    for _, value in ipairs({
        profile.time,
        profile.shadow,
        profile.empty,
        profile.band,
        profile.swing,
        profile.flash,
        profile.smooth,
        profile.drain,
        profile.react,
        profile.speed,
        profile.appearTime,
        profile.arcGap,
        profile.middleGap,
        profile.belowGap,
    }) do
        parts[#parts + 1] = tostring(value)
    end
    for _, placed in ipairs(M.layout) do
        local buff = placed.buff
        parts[#parts + 1] = buff.key .. "@" .. placed.place .. (placed.after and "+" or "")
        parts[#parts + 1] = M:Of(buff, "look")
        parts[#parts + 1] = M:Of(buff, "stacks")
        parts[#parts + 1] = M:Of(buff, "appear")
        parts[#parts + 1] = M:Of(buff, "motion")
        parts[#parts + 1] = M:SharedBar(buff) or M:Art(buff, buff.key) or M:Of(buff, "fill")
        parts[#parts + 1] = tostring(M:Opacity(buff.key))
    end
    for _, key in ipairs(M.COLOR_ORDER) do
        parts[#parts + 1] = table.concat(M:Color(key), ",")
    end
    return table.concat(parts, " ")
end

---Takes a drawing off the screen for good.
---@param build AddonTrackerBuild?
local function Discard(build)
    if not build then return end
    build:Hide()
    if build.player then build.player:SetEnabled(false) end
    if build.target then build.target:SetEnabled(false) end
    if build.after then build.after.container:SetEnabled(false) end
    for _, surge in pairs(build.surges) do
        for _, container in pairs(surge.containers) do
            container:SetEnabled(false)
        end
    end
end

---Keeps `old` when it is still right, or draws another in its place.
---@param old AddonTrackerBuild?
---@param signature string
---@param DrawIn fun(build: AddonTrackerBuild)
---@return AddonTrackerBuild
local function Renew(old, signature, DrawIn)
    if old and old.signature == signature then return old end
    Discard(old)
    local build = CreateFrame("Frame", nil, M.frame) --[[@as AddonTrackerBuild]]
    build:SetAllPoints(M.frame)
    build.signature, build.surges, build.ghosts, build.bursts = signature, {}, {}, {}
    -- What a patch changes about the containers must not take the rest of the addon along.
    local ok, problem = pcall(DrawIn, build)
    if not ok then Addon.Log("tracker", tostring(problem), "not drawn") end
    return build
end

---Draws the layout, or what changed in it, and the preview while that is on.
function M:Draw()
    local signature = Signature()
    self.build = Renew(self.build, signature, DrawLive)
    if self.previewing then self.sample = Renew(self.sample, signature, self.DrawExample) end
    if self.sample then self.sample:SetShown(self.previewing) end
    self.build:SetShown(not self.previewing)
    self:ShowAfter()
    self:Listen()
    self:Rehearse()
end

---Takes everything off the screen.
function M:Clear()
    Discard(self.build)
    Discard(self.sample)
    self.build, self.sample = nil, nil
    self:Listen()
    self:Rehearse()
end

local swing = C_DurationUtil.CreateDuration() -- of the main hand, from its last hit to the next

---Your weapon hit, or missed: the line starts anew. The game runs it from there.
---@param _ string the event
---@param duration number
---@param hand Enum.PlayerSwingType
function M:PLAYER_SWING(_, duration, hand)
    self:Swung()
    local bar = self.build and self.build.swing
    if not bar or hand ~= Enum.PlayerSwingType.MainHand then return end
    swing:SetTimeFromStart(GetTime(), duration)
    bar:SetTimerDuration(swing, Enum.StatusBarInterpolation.Immediate, Enum.StatusBarTimerDirection.RemainingTime)
end

---Has the game look at the new target: a container does not notice by itself.
function M:FollowTarget()
    if not self.build then return end
    if self.build.target then self.build.target:UpdateAllAuras() end
    for _, surge in pairs(self.build.surges) do
        if surge.containers.target then surge.containers.target:UpdateAllAuras() end
    end
end
