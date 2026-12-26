local _, ns = ...

-- What goes in the slots of a buff. A slot is a button the game shows while one of the slot's spells is on the unit,
-- and fills in: the addon hands it an icon, a text and a bar while the slot is made; after that the button is closed
-- to addons. A count works by slots too: the game hides a slot's bar for the count, and all that hangs in it, below
-- the least that bar goes from. So each count of each variant has a slot with its piece of the rim, and for a
-- buff with a colour per count an arc over the one before. A piece that runs empty when its stack is lost hangs in a
-- bar that is there one stack early, and glides between empty and full.

---@type Addon
local Addon = ns
local M = Addon:GetModule("CombatTracker") --[[@as AddonCombatTracker]]
local Alive = LibStub("LibComeAlive-1.0") --[[@as LibComeAlive]]
local LSM = LibStub("LibSharedMedia-3.0") --[[@as LibSharedMedia-3.0]]

local Skin, PARTS, LEVELS = Addon.Skin, M.PARTS, M.LEVELS
local WHITE = "Interface\\Buttons\\WHITE8X8"
local LIT = { 1, 1, 1 }
local UNDER_LIGHT = 0.6 -- how bright a painting stays under a light, for that to stand out
local FLASH = 0.5 -- how high the light over a new stack is, in R

---Has the game run a bar out with the time. Renewed, it glides back to full or is so at once.
---@param button AddonAuraButton
---@param bar StatusBar
local function RunOut(button, bar)
    button:SetDurationBar(bar, {
        direction = Enum.StatusBarTimerDirection.RemainingTime,
        interpolation = M.db.profile.smooth and Enum.StatusBarInterpolation.ExponentialEaseOut or nil,
    })
end

---The bar texture chosen from LibSharedMedia, when that is the fill and it is still there.
---@param buff AddonTrackerBuff
---@return string?
function M:SharedBar(buff)
    if self:Of(buff, "fill") ~= self.fills.media then return end
    return LSM:Fetch("statusbar", self:Of(buff, "media"), true) --[[@as string?]]
end

---@param buff AddonTrackerBuff
---@return boolean
local function Textured(buff)
    return M:Of(buff, "fill") == M.fills.texture
end

---Whether the fill is the stacks, and the time runs along the border.
---@param buff AddonTrackerBuff
---@return boolean
local function StacksFill(buff)
    return buff.max ~= nil and M:Of(buff, "stacks") == M.stacks.fill
end

---The coloured arc or ring in a slot: running out with the time, or whole for a buff without one.
---@param button AddonAuraButton
---@param parent Frame the button, or the bar in it that waits for a count
---@param shape AddonTrackerShape
---@param key string the variant's
---@param count number? for a buff with a colour per count
function M:Fill(button, parent, shape, key, count)
    local buff = shape.buff
    local painted = Textured(buff) and shape:Painting(key)
    -- A painting has its own colours, except where the colour tells the count: that one is grey.
    local color = painted and not count and LIT or self:Color(key .. (count or ""))
    local shared, moves = self:SharedBar(buff), self:Moves(buff)
    ---@param on Frame
    ---@return Texture
    ---@return Texture? light
    local function Paint(on)
        if moves then
            local light = self:LightOf(buff, key)
            local fill = shape:MovingFill(button, on, key, color, light and UNDER_LIGHT or 1)
            return fill, light and shape:MovingFill(button, on, light.art, light.color, 1, light, count) or nil
        end
        if painted then return shape:PaintedFill(on, painted, color) end
        if shared then return shape:SharedFill(on, shared, color) end
        return shape:PlainFill(on, color)
    end
    if buff.timeless then
        Paint(parent)
        return
    end
    local bar = CreateFrame("StatusBar", nil, parent)
    if shape:RunsRound() then
        local texture = shape:RoundBar(bar, painted or shared or shape:RoundArt(), color)
        if shared then shape:CutOut(bar, texture) end
    else
        local fill, light = Paint(bar)
        local mask = shape:StraightBar(bar, fill)
        if light then light:AddMaskTexture(mask) end
    end
    RunOut(button, bar)
end

---The wild light over a fill that reacts to the fight, in a slot of its own.
---@param button AddonAuraButton
---@param shape AddonTrackerShape
---@param light AddonTrackerLight
local function WildFill(button, shape, light)
    button:SetAlpha(M:Opacity(shape.buff.key))
    local bar = not shape.buff.timeless and CreateFrame("StatusBar", nil, button) or nil
    local texture = shape:MovingFill(button, bar or button, light.art, light.color, 1, light)
    if not bar then return end
    shape:StraightBar(bar, texture)
    RunOut(button, bar)
end

---The spell's icon, below the lower end of an arc or in a ring, and the time under it.
---@param button AddonAuraButton
---@param shape AddonTrackerShape
local function IconAndTime(button, shape)
    local box = CreateFrame("Frame", nil, button, "BackdropTemplate")
    local size, above = shape:PutIcon(box)
    box:SetSize(size, size)
    Skin.ClosedBox(box)
    -- Within the box's border of a pixel.
    local icon = Skin.Icon(box, size - 2)
    icon:SetPoint("CENTER")
    button:SetIcon(icon)
    if shape.buff.timeless or not M.db.profile.time then return end
    local text = Skin.Text(button, shape:Look().time)
    text:SetPoint("TOP", above, "BOTTOM", 0, -2)
    local formatter = Skin.TimeFormatter()
    button:SetDurationText(text, formatter and { textFormatter = formatter })
end

---Has all that a slot draws come in with an animation. The game plays it whenever the slot gets a buff.
---@param button AddonAuraButton
---@param shape AddonTrackerShape
local function Appear(button, shape)
    local buff = shape.buff
    -- Arcs grow from the character, a ring from its own middle.
    local from = { x = shape.x, y = shape.y, opacity = M:Opacity(buff.key) }
    local group = Alive:Entrance(button, M:Of(buff, "appear"), M.db.profile.appearTime, from)
    if group then button:AddAuraAssignedAnimation(group) end
end

---The time along the border, for a buff whose fill is its stacks.
---@param button AddonAuraButton
---@param shape AddonTrackerShape
local function BorderTime(button, shape)
    RunOut(button, shape:BorderBar(button))
end

---The swing timer along the border of the seal, when that shows and the option is on.
---@param build AddonTrackerBuild
---@param shapes AddonTrackerShape[]
---@param left number how much of it is lit now, from 0 to 1
function M:AddSwing(build, shapes, left)
    if not self.db.profile.swing then return end
    for _, shape in ipairs(shapes) do
        if shape.buff.swings then
            build.swing = shape:BorderBar(shape.frame)
            build.swing:SetMinMaxValues(0, 1)
            build.swing:SetValue(left)
        end
    end
end

---The piece a count adds.
---@param button AddonAuraButton
---@param parent Frame the button, or the bar in it that waits for the count
---@param shape AddonTrackerShape
---@param key string the variant's
---@param count number
---@param max number
---@return Texture piece
---@return Texture? edge its dark edge, over the fill
local function Stack(button, parent, shape, key, count, max)
    local buff = shape.buff
    local stacks = M:Of(buff, "stacks")
    local color = buff.steps and M:Color(key .. count) or LIT
    if stacks == M.stacks.over then
        local above = M.Above(parent, button:GetFrameLevel() + (max - count + 1) * LEVELS + 2)
        local dark = Skin.Dark()
        local edge = shape:Piece(above, PARTS.back, count, max, "ARTWORK", dark)
        return shape:Piece(above, PARTS.over, count, max, "OVERLAY", color), edge
    end
    local part = stacks == M.stacks.fill and PARTS.fill or PARTS.rim
    local painted ---@type string?
    if Textured(buff) then
        painted = shape:PaintedPieces(key, part)
    elseif part == PARTS.fill and not buff.steps then
        color = M:Color(key)
    end
    return shape:Piece(parent, part, count, max, "OVERLAY", color, painted)
end

---The piece a count adds, that fills up when the stack comes and runs empty when it goes.
---@param button AddonAuraButton
---@param shape AddonTrackerShape
---@param key string the variant's
---@param count number
---@param max number
local function GlidingStack(button, shape, key, count, max)
    local bar = CreateFrame("StatusBar", nil, button)
    local piece, edge = Stack(button, bar, shape, key, count, max)
    bar:SetAllPoints(piece)
    local width, height = piece:GetSize()
    Alive:Reveal(bar, piece, width, height)
    if edge then Alive:Reveal(bar, edge, width, height) end
    button:SetApplicationBar(bar, {
        minApplications = count - 1,
        maxApplications = count,
        interpolation = Enum.StatusBarInterpolation.ExponentialEaseOut,
    })
end

---A light that runs over the piece of a stack when the count gets there: a bright copy of it, of which a strip
---shows on top of a bar the game lets glide to the count. The strip rests below or above the piece. The piece itself
---does not hang in that bar, which is there one stack too early.
---@param button AddonAuraButton
---@param shape AddonTrackerShape
---@param count number
---@param max number
local function Flash(button, shape, count, max)
    local bar = CreateFrame("StatusBar", nil, button)
    -- Above the pieces that lie over the fill too.
    bar:SetFrameLevel(button:GetFrameLevel() + (max - count + 1) * LEVELS + LEVELS - 1)
    local part = PARTS[M:Of(shape.buff, "stacks")] --[[@as string]]
    local light = shape:Piece(bar, part, count, max, "OVERLAY", LIT)
    light:SetBlendMode("ADD")
    local height = FLASH * shape.radius
    bar:SetPoint("TOPLEFT", light, "TOPLEFT")
    bar:SetPoint("BOTTOMRIGHT", light, "BOTTOMRIGHT", 0, -height)
    bar:SetOrientation("VERTICAL")
    bar:SetStatusBarTexture(WHITE)
    bar:SetStatusBarColor(1, 1, 1, 0)
    local strip = bar:CreateMaskTexture()
    strip:SetTexture(WHITE, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    strip:SetSize(light:GetWidth(), height)
    strip:SetPoint("BOTTOM", bar:GetStatusBarTexture(), "TOP")
    light:AddMaskTexture(strip)
    button:SetApplicationBar(bar, {
        minApplications = count - 1,
        maxApplications = count,
        interpolation = Enum.StatusBarInterpolation.ExponentialEaseOut,
    })
end

---What all variants of a buff have in common, as one: for a slot that is the same for each.
---@param buff AddonTrackerBuff
---@return AddonTrackerVariant
local function AnyVariant(buff)
    local spells = {}
    for _, variant in ipairs(buff.variants) do
        for _, id in ipairs(variant.spells) do
            spells[#spells + 1] = id
        end
    end
    return { key = "flash", spells = spells }
end

---The slots of one buff, one per count of each variant: the first with the icon, the time and the arc, the
---others with a piece for the count, and an arc of their own when each count has its colour. Then one per count
---for the light over a new stack; the first stack comes in with the buff. A slot has one bar for the count, so a
---piece that glides has another slot than the arc that comes at the count itself.
---@param shape AddonTrackerShape
---@param AddSlot fun(variant: AddonTrackerVariant, count: number, draw: fun(button: AddonAuraButton))
function M:AddSlots(shape, AddSlot)
    local buff = shape.buff
    local inFill = StacksFill(buff)
    local opacity = self:Opacity(buff.key)
    for _, variant in ipairs(buff.variants) do
        local key, max = variant.key, buff.max or 1
        for count = 1, max do
            local glides = count > 1 and self.db.profile.drain
            local apart = glides and buff.steps and not inFill
            AddSlot(variant, count, function(button)
                button:SetAlpha(opacity)
                if glides and not apart then
                    GlidingStack(button, shape, key, count, max)
                    Appear(button, shape)
                    return
                end
                local parent = button --[[@as Frame]]
                if count > 1 then
                    local gate = CreateFrame("StatusBar", nil, button)
                    gate:SetAllPoints(button)
                    button:SetApplicationBar(gate, { minApplications = count, maxApplications = count })
                    parent = gate
                end
                if not inFill and (count == 1 or buff.steps) then
                    self:Fill(button, parent, shape, key, buff.steps and count or nil)
                end
                if count == 1 then
                    if inFill and not buff.timeless then BorderTime(button, shape) end
                    IconAndTime(button, shape)
                end
                if buff.max and not apart then Stack(button, parent, shape, key, count, max) end
                Appear(button, shape)
            end)
            if apart then
                AddSlot({ key = "piece", spells = variant.spells }, count, function(button)
                    button:SetAlpha(opacity)
                    GlidingStack(button, shape, key, count, max)
                    Appear(button, shape)
                end)
            end
        end
    end
    local max = buff.max
    if not max or not self.db.profile.flash then return end
    local any = AnyVariant(buff)
    for count = 2, max do
        AddSlot(any, count, function(button)
            button:SetAlpha(opacity)
            Flash(button, shape, count, max)
        end)
    end
end

---The slots with the wild light of a buff, each in the frame of the kind its variant is.
---@param build AddonTrackerBuild
---@param shape AddonTrackerShape
---@param AddIn fun(surge: AddonTrackerSurge, variant: AddonTrackerVariant, level: number, draw: fun(button: AddonAuraButton))
function M:AddWildSlots(build, shape, AddIn)
    local buff = shape.buff
    if shape:RunsRound() or StacksFill(buff) then return end
    for _, variant in ipairs(buff.variants) do
        local light, kind = self:WildLight(buff, variant.key)
        if light and kind then
            -- Above the fill of every count.
            AddIn(self:Surge(build, kind), variant, (buff.max or 1) * LEVELS + 2, function(button)
                WildFill(button, shape, light)
            end)
        end
    end
end
