local _, ns = ...

-- Draws the layout. Behind every arc and ring lies a dark band with a grey rim, which always shows. On top
-- the game draws the buffs, in slots of its aura containers: a slot is a button the game shows while one
-- of the slot's spells is on the unit, and fills in. The addon hands it an icon, a text and a bar while the
-- slot is made; after that the button is closed to addons, so another look means new containers.
-- A count works by slots too: the game hides a slot's bar for the count, and all that hangs in it, below
-- the least that bar goes from. So each count of each variant has a slot with its piece of the rim, and for a
-- buff with a colour per count an arc over the one before. A piece that runs empty when its stack is lost hangs in a
-- bar that is there one stack early, and glides between empty and full.

---@type Addon
local Addon = ns
local M = Addon:GetModule("CombatTracker") --[[@as AddonCombatTracker]]
local LSM = LibStub("LibSharedMedia-3.0") --[[@as LibSharedMedia-3.0]]

local Skin = Addon.Skin
local ART = Skin.ART
local WHITE = "Interface\\Buttons\\WHITE8X8"
local GREY, GREY_ALPHA = { 0.43, 0.43, 0.43 }, 0.45
local LIT = { 1, 1, 1 }

-- tools/arcs.mjs draws the art per look, in R, the outer edge of an arc or a ring. A sheet has a drawing per
-- column: the fill, the dark band, the band with room for the rim, the rim in 3, 4 and 5 pieces, and both
-- bands faded. The round art has the fill of a ring, or of both arcs, in one drawing. tools/bend.mjs draws the
-- fill and the pieces of the rim per buff, painted, in MATERIALS. A bar texture of LibSharedMedia is straight,
-- so that one is cut to the shape with the round art as its mask. So is a painting that moves (Motion.lua): it goes
-- all the way round and turns behind the mask.
local SPAN = 48 -- degrees an arc reaches above and below the middle
local SHEET = { width = 1024, height = 512, cell = 128 }
local MATERIALS = ART .. "materials\\"
local COLUMN = { fill = 0, band = 1, wideBand = 2, faded = 6, wideFaded = 7 }
local ARC_BOX = { left = 0.55, right = 1.15, half = 0.9 } -- what an arc's cell shows
local UNDER_LIGHT = 0.6 -- how bright a painting stays under a light, for that to stand out
local BAR_BOX = { left = 0.905, right = 1 } -- the fill of an upright bar
local RING_BOX = 1.3 -- half of what a ring's cell shows
local ROUND_BOX = 1.04 -- half of what the round art shows
---@type table<string, AddonTrackerLook>
local LOOKS = {
    calm = {
        rings = "calm",
        icon = 18,
        time = 11,
        cut = 1.027,
        inner = 0.954,
        reach = 0.752,
        gap = 0.0175,
        ring = 1.17,
    },
    crescent = {
        rings = "bold",
        icon = 24,
        time = 12,
        cut = 1.055,
        inner = 0.925,
        reach = 0.763,
        gap = 0.026,
        ring = 1.22,
    },
    band = { rings = "bold", icon = 24, time = 12, cut = 1.08, inner = 0.935, reach = 0.833, gap = 0.026, ring = 1.22 },
    bar = {
        rings = "calm",
        icon = 18,
        time = 11,
        cut = 1,
        inner = 1,
        reach = 0.744,
        gap = 0.0175,
        ring = 1.17,
        bar = true,
    },
}
-- The sheets of one shape: the main one with the rim, the pieces that lie on the fill and their dark edge, and the
-- fill in pieces, whose first column has the rim whole.
local PARTS = { rim = "", over = "-over", back = "-back", fill = "-fill" }
local FIRST_RIM = 3 -- the fewest pieces a rim is drawn in: the next column or row, and so on

-- Where the places are, in pixels before the scale. side: -1 is left of the character, 1 right.
local ARCS = {
    leftOuter = { side = -1, radius = 150 },
    leftInner = { side = -1, radius = 110 },
    rightOuter = { side = 1, radius = 150 },
    rightInner = { side = 1, radius = 110 },
}
local RING_RADIUS, RING_STEP, RING_Y = 24, 68, -165
local ICON_RADIUS = 0.935 -- in R: the middle of the fill
local BAR_RADIUS = 150 -- upright bars are all as high as the outer arcs
local LEVELS = 4 -- frame levels a count needs for itself

local FLASH = 0.5 -- how high the light over a new stack is, in R

local EXAMPLE_LEFT, EXAMPLE_TIME = 0.65, "12" -- in the preview

---@param shape AddonTrackerShape
---@return AddonTrackerLook
local function Look(shape)
    return LOOKS[M:Of(shape.buff, "look")]
end

---What the names of a shape's art end in.
---@param shape AddonTrackerShape
---@return string
local function Ending(shape)
    return "-" .. (shape.side and M:Of(shape.buff, "look") or Look(shape).rings)
end

---@param shape AddonTrackerShape
---@param part string a PARTS value
---@return string
local function Sheet(shape, part)
    return ART .. (shape.side and "tracker-arcs" or "tracker-rings") .. part .. Ending(shape)
end

---The drawing in one column of an arc's sheet, or the piece of it between two heights in R.
---@param parent Frame
---@param shape AddonTrackerShape
---@param sheet string its path
---@param column number
---@param layer DrawLayer
---@param color number[]
---@param from number?
---@param to number?
---@param alone boolean? the sheet has only this drawing
---@return Texture
local function ArcPiece(parent, shape, sheet, column, layer, color, from, to, alone)
    from, to = from or -ARC_BOX.half, to or ARC_BOX.half
    local radius, side = shape.radius, shape.side
    local texture = parent:CreateTexture(nil, layer)
    texture:SetTexture(sheet)
    texture:SetVertexColor(color[1], color[2], color[3])
    texture:SetSize((ARC_BOX.right - ARC_BOX.left) * radius, (to - from) * radius)
    texture:SetPoint(
        "CENTER",
        shape.frame,
        "CENTER",
        side * (ARC_BOX.left + ARC_BOX.right) / 2 * radius,
        (from + to) / 2 * radius
    )
    local left, right = 0, 1
    if not alone then
        left, right = column * SHEET.cell / SHEET.width, (column + 1) * SHEET.cell / SHEET.width
    end
    if side < 0 then
        left, right = right, left
    end
    local high = 2 * ARC_BOX.half
    texture:SetTexCoord(left, right, 0.5 - to / high, 0.5 - from / high)
    return texture
end

---The drawing in one cell of the ring's sheet.
---@param parent Frame
---@param shape AddonTrackerShape
---@param sheet string its path
---@param column number
---@param row number
---@param layer DrawLayer
---@param color number[]
---@param alone boolean? the sheet has only this row
---@return Texture
local function RingPiece(parent, shape, sheet, column, row, layer, color, alone)
    local texture = parent:CreateTexture(nil, layer)
    texture:SetTexture(sheet)
    texture:SetVertexColor(color[1], color[2], color[3])
    texture:SetSize(2 * RING_BOX * shape.radius, 2 * RING_BOX * shape.radius)
    texture:SetPoint("CENTER", shape.frame, "CENTER")
    local wide, high = SHEET.cell / SHEET.width, SHEET.cell / SHEET.height
    if alone then
        row, high = 0, 1
    end
    texture:SetTexCoord(column * wide, (column + 1) * wide, row * high, (row + 1) * high)
    return texture
end

---A whole arc or ring: the fill, one of the bands, or the rim.
---@param parent Frame
---@param shape AddonTrackerShape
---@param part string a PARTS value
---@param column number
---@param layer DrawLayer
---@param color number[]
---@return Texture
local function Whole(parent, shape, part, column, layer, color)
    local sheet = Sheet(shape, part)
    if shape.side then return ArcPiece(parent, shape, sheet, column, layer, color) end
    return RingPiece(parent, shape, sheet, column, 0, layer, color)
end

---The height in R at which one piece of an arc ends and the next begins.
---@param shape AddonTrackerShape
---@param part string a PARTS value
---@param degrees number from the middle, up
---@return number
local function Height(shape, part, degrees)
    local look = Look(shape)
    if look.bar then return degrees / SPAN * math.sin(math.rad(SPAN)) end
    return (part == PARTS.rim and look.cut or look.inner) * math.sin(math.rad(degrees))
end

---The painted fill, or a level cut of an arc's.
---@param parent Frame
---@param shape AddonTrackerShape
---@param path string
---@param color number[]
---@param from number? the heights it is cut at, in R
---@param to number?
---@return Texture
local function PaintedFill(parent, shape, path, color, from, to)
    local texture = parent:CreateTexture(nil, "ARTWORK")
    texture:SetTexture(path)
    texture:SetVertexColor(color[1], color[2], color[3])
    local radius, side = shape.radius, shape.side
    if not side then
        texture:SetSize(2 * ROUND_BOX * radius, 2 * ROUND_BOX * radius)
        texture:SetPoint("CENTER", shape.frame, "CENTER")
        return texture
    end
    -- Of the two arcs in the drawing, the one on this side.
    from, to = from or -ROUND_BOX, to or ROUND_BOX
    local x, y = side * (ROUND_BOX + ARC_BOX.left) / 2 * radius, (from + to) / 2 * radius
    texture:SetSize((ROUND_BOX - ARC_BOX.left) * radius, (to - from) * radius)
    texture:SetPoint("CENTER", shape.frame, "CENTER", x, y)
    local top, bottom = 0.5 - to / (2 * ROUND_BOX), 0.5 - from / (2 * ROUND_BOX)
    local edge = (ROUND_BOX + ARC_BOX.left) / (2 * ROUND_BOX)
    if side > 0 then
        texture:SetTexCoord(edge, 1, top, bottom)
    else
        texture:SetTexCoord(0, 1 - edge, top, bottom)
    end
    return texture
end

---One of the pieces for a count: an arc's from its lower end, a ring's clockwise from the top.
---@param parent Frame
---@param shape AddonTrackerShape
---@param part string a PARTS value
---@param piece number
---@param count number how many pieces there are
---@param layer DrawLayer
---@param color number[]
---@param painted string? the pieces of a buff in its texture; of an arc's fill the whole
---@return Texture
local function Piece(parent, shape, part, piece, count, layer, color, painted)
    local index, sheet, alone = count - FIRST_RIM, painted or Sheet(shape, part), painted ~= nil
    if not shape.side then return RingPiece(parent, shape, sheet, piece - 1, index + 1, layer, color, alone) end
    -- An arc only ever goes up, so each piece has heights of its own.
    local step = 2 * SPAN / count
    local from = piece == 1 and -ARC_BOX.half or Height(shape, part, -SPAN + (piece - 1) * step)
    local to = piece == count and ARC_BOX.half or Height(shape, part, -SPAN + piece * step)
    if painted and part == PARTS.fill then
        local gap = Look(shape).gap
        return PaintedFill(
            parent,
            shape,
            painted,
            color,
            from + (piece > 1 and gap or 0),
            to - (piece < count and gap or 0)
        )
    end
    return ArcPiece(parent, shape, sheet, COLUMN.wideBand + 1 + index, layer, color, from, to, alone)
end

---A bar that runs out along the circle. The game fills a round bar clockwise from the bottom.
---@param bar StatusBar
---@param shape AddonTrackerShape
---@param path string the round art or a painted one
---@param color number[]
---@return Texture
local function RoundBar(bar, shape, path, color)
    bar:SetSize(2 * ROUND_BOX * shape.radius, 2 * ROUND_BOX * shape.radius)
    bar:SetPoint("CENTER", shape.frame, "CENTER")
    local texture = bar:CreateTexture(nil, "ARTWORK")
    texture:SetTexture(path)
    texture:SetAllPoints(bar)
    bar:SetRenderMode(Enum.StatusBarRenderMode.Radial)
    bar:SetStatusBarTexture(texture)
    bar:SetStatusBarColor(color[1], color[2], color[3], 1)
    if shape.side then
        -- From its lower end up; the right one the other way round.
        texture:SetRadialProgressBarStartOffset((shape.side < 0 and 90 - SPAN or 270 + SPAN) / 360)
        texture:SetRadialProgressBarEndOffset(1 - 2 * SPAN / 360)
        texture:SetRadialProgressBarReverse(shape.side > 0)
    end
    texture:SetRadialProgressBarFeather(0)
    return texture
end

---Has a bar, unseen itself, say how much of a texture shows, from below. The mask is as large as the bar and sinks
---with its level: it never gets a height of nothing, which might not mask at all.
---@param bar StatusBar
---@param texture Texture
---@param width number of the bar
---@param height number
---@return MaskTexture
local function Reveal(bar, texture, width, height)
    bar:SetOrientation("VERTICAL")
    bar:SetStatusBarTexture(WHITE)
    bar:SetStatusBarColor(1, 1, 1, 0)
    local mask = bar:CreateMaskTexture()
    mask:SetTexture(WHITE, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    mask:SetSize(width, height)
    mask:SetPoint("TOP", bar:GetStatusBarTexture(), "TOP")
    texture:AddMaskTexture(mask)
    return mask
end

---A bar that runs out straight down: unseen itself, it says how much of the fill shows.
---@param bar StatusBar
---@param shape AddonTrackerShape
---@param fill Texture
---@param reach number? how far that is above and below the middle, in R; as far as the fill without it
---@return MaskTexture
local function StraightBar(bar, shape, fill, reach)
    reach = reach or (shape.side and math.sin(math.rad(SPAN)) or 1)
    bar:SetPoint("CENTER", fill, "CENTER")
    local width, height = fill:GetWidth(), 2 * reach * shape.radius
    bar:SetSize(width, height)
    return Reveal(bar, fill, width, height)
end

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
local function SharedBar(buff)
    if M:Of(buff, "fill") ~= M.fills.media then return end
    return LSM:Fetch("statusbar", M:Of(buff, "media"), true) --[[@as string?]]
end

---Shows of a texture only what is in the shape.
---@param parent Frame
---@param shape AddonTrackerShape
---@param texture Texture
---@param art string the round art
local function CutOut(parent, shape, texture, art)
    local mask = parent:CreateMaskTexture()
    mask:SetTexture(art, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    mask:SetSize(2 * ROUND_BOX * shape.radius, 2 * ROUND_BOX * shape.radius)
    mask:SetPoint("CENTER", shape.frame, "CENTER")
    texture:AddMaskTexture(mask)
end

---A shared bar as the fill, standing up along an arc with its top at the outer edge.
---@param parent Frame
---@param shape AddonTrackerShape
---@param path string
---@param color number[]
---@param art string the round art
---@return Texture
local function SharedFill(parent, shape, path, color, art)
    local texture = PaintedFill(parent, shape, path, color)
    if shape.side then
        local left, right = shape.side > 0 and 1 or 0, shape.side > 0 and 0 or 1
        texture:SetTexCoord(1, left, 0, left, 1, right, 0, right)
    end
    CutOut(parent, shape, texture, art)
    return texture
end

---A painting that moves, or the light over it: more of it than shows, cut to the shape.
---@param button AddonAuraButton
---@param parent Frame
---@param shape AddonTrackerShape
---@param name string of its art
---@param color number[]
---@param bright number how much of that
---@param light AddonTrackerLight?
---@param count number? for a buff with a colour per count
---@return Texture
local function MovingFill(button, parent, shape, name, color, bright, light, count)
    local radius, side, look = shape.radius, shape.side, Look(shape)
    local upright = side ~= nil and look.bar == true
    local texture = parent:CreateTexture(nil, "ARTWORK", nil, light and 1 or 0)
    if upright then
        texture:SetTexture(MATERIALS .. name .. "-strip", "CLAMP", "REPEAT")
        texture:SetSize((BAR_BOX.right - BAR_BOX.left) * radius, 2 * math.sin(math.rad(SPAN)) * radius)
        texture:SetPoint("CENTER", shape.frame, "CENTER", side * (BAR_BOX.left + BAR_BOX.right) / 2 * radius, 0)
    else
        texture:SetTexture(MATERIALS .. name .. (side and "-wheel-" or "-ring-") .. look.rings)
        texture:SetSize(2 * ROUND_BOX * radius, 2 * ROUND_BOX * radius)
        texture:SetPoint("CENTER", shape.frame, "CENTER")
    end
    if side and not upright then
        CutOut(parent, shape, texture, ART .. "tracker-round-arc" .. Ending(shape))
        -- That has both arcs: only the one on this side.
        local half = parent:CreateMaskTexture()
        half:SetTexture(WHITE, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        half:SetSize(ROUND_BOX * radius, 2 * ROUND_BOX * radius)
        half:SetPoint(side > 0 and "LEFT" or "RIGHT", shape.frame, "CENTER")
        texture:AddMaskTexture(half)
    end
    -- The painting runs up the right side, so on the left it is mirrored.
    if side ~= 1 then texture:SetTexCoord(1, 0, 0, 1) end
    texture:SetVertexColor(color[1] * bright, color[2] * bright, color[3] * bright)
    if light then texture:SetBlendMode("ADD") end
    M:Flow(button, texture, shape, upright, light)
    if light then M:Flicker(button, texture, light, count) end
    return texture
end

---@param buff AddonTrackerBuff
---@return boolean
local function Textured(buff)
    return M:Of(buff, "fill") == M.fills.texture
end

---Whether a buff's fill runs out along the circle: its texture cannot move.
---@param shape AddonTrackerShape
---@param buff AddonTrackerBuff
---@return boolean
local function RunsRound(shape, buff)
    return not buff.timeless and M.db.profile.style == M.styles.round and not (shape.side and Look(shape).bar)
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
---@param buff AddonTrackerBuff
---@param key string the variant's
---@param count number? for a buff with a colour per count
local function Fill(button, parent, shape, buff, key, count)
    local kind = (shape.side and "arc" or "ring") .. Ending(shape)
    local painted = Textured(buff) and MATERIALS .. key .. "-" .. kind
    -- A painting has its own colours, except where the colour tells the count: that one is grey.
    local color = painted and not count and LIT or M:Color(key .. (count or ""))
    local shared, art = SharedBar(buff), ART .. "tracker-round-" .. kind
    local moves = M:Moves(buff)
    ---@param on Frame
    ---@return Texture
    ---@return Texture? light
    local function Paint(on)
        if moves then
            local light = M:LightOf(buff, key)
            local fill = MovingFill(button, on, shape, key, color, light and UNDER_LIGHT or 1)
            return fill, light and MovingFill(button, on, shape, light.art, light.color, 1, light, count) or nil
        end
        if painted then return PaintedFill(on, shape, painted, color) end
        if shared then return SharedFill(on, shape, shared, color, art) end
        return Whole(on, shape, PARTS.rim, COLUMN.fill, "ARTWORK", color)
    end
    if buff.timeless then
        Paint(parent)
        return
    end
    local bar = CreateFrame("StatusBar", nil, parent)
    if RunsRound(shape, buff) then
        local texture = RoundBar(bar, shape, painted or shared or art, color)
        if shared then CutOut(bar, shape, texture, art) end
    else
        local fill, light = Paint(bar)
        local mask = StraightBar(bar, shape, fill)
        if light then light:AddMaskTexture(mask) end
    end
    RunOut(button, bar)
end

---The wild light over a fill that reacts to the fight, in a slot of its own.
---@param button AddonAuraButton
---@param shape AddonTrackerShape
---@param buff AddonTrackerBuff
---@param light AddonTrackerLight
local function WildFill(button, shape, buff, light)
    button:SetAlpha(M:Opacity(buff.key))
    local bar = not buff.timeless and CreateFrame("StatusBar", nil, button) or nil
    local texture = MovingFill(button, bar or button, shape, light.art, light.color, 1, light)
    if not bar then return end
    StraightBar(bar, shape, texture)
    RunOut(button, bar)
end

---The spell's icon, below the lower end of an arc or in a ring, and the time under it.
---@param button AddonAuraButton
---@param shape AddonTrackerShape
---@param buff AddonTrackerBuff
local function IconAndTime(button, shape, buff)
    local box = CreateFrame("Frame", nil, button, "BackdropTemplate")
    local look = Look(shape)
    local below, size = box, look.icon
    if shape.side then
        local radius, x, y = ICON_RADIUS * shape.radius, nil, nil
        -- Past the end of the band by half the icon's diagonal, so its corner stays off the arc.
        local angle = math.rad(SPAN + 1) + 0.71 * size / radius
        x, y = math.cos(angle) * radius, math.sin(angle) * radius
        if look.bar then
            x, y = radius, math.sin(math.rad(SPAN)) * shape.radius + size / 2 + 5
        end
        box:SetPoint("CENTER", shape.frame, "CENTER", shape.side * x, -y)
    else
        box:SetPoint("CENTER", shape.frame, "CENTER")
        below, size = shape.frame, shape.radius
    end
    box:SetSize(size, size)
    Skin.ClosedBox(box)
    -- Within the box's border of a pixel.
    local icon = Skin.Icon(box, size - 2)
    icon:SetPoint("CENTER")
    button:SetIcon(icon)
    if buff.timeless or not M.db.profile.time then return end
    local text = Skin.Text(button, look.time)
    text:SetPoint("TOP", below, "BOTTOM", 0, -2)
    local formatter = Skin.TimeFormatter()
    button:SetDurationText(text, formatter and { textFormatter = formatter })
end

---Has all that a slot draws come in with an animation. The game plays it whenever the slot gets a buff.
---@param button AddonAuraButton
---@param shape AddonTrackerShape
---@param buff AddonTrackerBuff
local function Appear(button, shape, buff)
    -- Arcs grow from the character, a ring from its own middle.
    local name, opacity = M:Of(buff, "appear"), M:Opacity(buff.key)
    local group = M:Animation(button, name, M.db.profile.appearTime, shape.x, shape.y, opacity)
    if group then button:AddAuraAssignedAnimation(group) end
end

---A line along the border that runs out.
---@param parent Frame
---@param shape AddonTrackerShape
---@return StatusBar
local function BorderBar(parent, shape)
    local bar = CreateFrame("StatusBar", nil, parent)
    local look = Look(shape)
    StraightBar(bar, shape, Whole(bar, shape, PARTS.fill, 0, "OVERLAY", LIT), shape.side and look.reach or look.ring)
    return bar
end

---The time along the border, for a buff whose fill is its stacks.
---@param button AddonAuraButton
---@param shape AddonTrackerShape
local function BorderTime(button, shape)
    RunOut(button, BorderBar(button, shape))
end

---The swing timer along the border of the seal, when that shows and the option is on.
---@param build AddonTrackerBuild
---@param shapes AddonTrackerShape[]
---@param left number how much of it is lit now, from 0 to 1
local function AddSwing(build, shapes, left)
    if not M.db.profile.swing then return end
    for _, shape in ipairs(shapes) do
        if shape.buff.swings then
            build.swing = BorderBar(shape.frame, shape)
            build.swing:SetMinMaxValues(0, 1)
            build.swing:SetValue(left)
        end
    end
end

---A frame above the fill of every count.
---@param parent Frame
---@param level number
---@return Frame
local function Above(parent, level)
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetAllPoints(parent)
    frame:SetFrameLevel(level)
    return frame
end

---The piece a count adds.
---@param button AddonAuraButton
---@param parent Frame the button, or the bar in it that waits for the count
---@param shape AddonTrackerShape
---@param buff AddonTrackerBuff
---@param key string the variant's
---@param count number
---@param max number
---@return Texture piece
---@return Texture? edge its dark edge, over the fill
local function Stack(button, parent, shape, buff, key, count, max)
    local stacks = M:Of(buff, "stacks")
    local color = buff.steps and M:Color(key .. count) or LIT
    if stacks == M.stacks.over then
        local above = Above(parent, button:GetFrameLevel() + (max - count + 1) * LEVELS + 2)
        local dark = Skin.Dark()
        local edge = Piece(above, shape, PARTS.back, count, max, "ARTWORK", dark)
        return Piece(above, shape, PARTS.over, count, max, "OVERLAY", color), edge
    end
    local part = stacks == M.stacks.fill and PARTS.fill or PARTS.rim
    local painted ---@type string?
    if Textured(buff) then
        local kind = shape.side and "-arc" or "-ringfill"
        if part == PARTS.rim then kind = shape.side and "-arcrim" or "-ringrim" end
        painted = MATERIALS .. key .. kind .. Ending(shape)
    elseif part == PARTS.fill and not buff.steps then
        color = M:Color(key)
    end
    return Piece(parent, shape, part, count, max, "OVERLAY", color, painted)
end

---The piece a count adds, that fills up when the stack comes and runs empty when it goes.
---@param button AddonAuraButton
---@param shape AddonTrackerShape
---@param buff AddonTrackerBuff
---@param key string the variant's
---@param count number
---@param max number
local function GlidingStack(button, shape, buff, key, count, max)
    local bar = CreateFrame("StatusBar", nil, button)
    local piece, edge = Stack(button, bar, shape, buff, key, count, max)
    bar:SetAllPoints(piece)
    local width, height = piece:GetSize()
    Reveal(bar, piece, width, height)
    if edge then Reveal(bar, edge, width, height) end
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
---@param buff AddonTrackerBuff
---@param count number
---@param max number
local function Flash(button, shape, buff, count, max)
    local bar = CreateFrame("StatusBar", nil, button)
    -- Above the pieces that lie over the fill too.
    bar:SetFrameLevel(button:GetFrameLevel() + (max - count + 1) * LEVELS + LEVELS - 1)
    local part = PARTS[M:Of(buff, "stacks")] --[[@as string]]
    local light = Piece(bar, shape, part, count, max, "OVERLAY", LIT)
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
---@param buff AddonTrackerBuff
---@param AddSlot fun(variant: AddonTrackerVariant, count: number, draw: fun(button: AddonAuraButton))
local function BuffSlots(shape, buff, AddSlot)
    local inFill = StacksFill(buff)
    local opacity = M:Opacity(buff.key)
    for _, variant in ipairs(buff.variants) do
        local key, max = variant.key, buff.max or 1
        for count = 1, max do
            local glides = count > 1 and M.db.profile.drain
            local apart = glides and buff.steps and not inFill
            AddSlot(variant, count, function(button)
                button:SetAlpha(opacity)
                if glides and not apart then
                    GlidingStack(button, shape, buff, key, count, max)
                    Appear(button, shape, buff)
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
                    Fill(button, parent, shape, buff, key, buff.steps and count or nil)
                end
                if count == 1 then
                    if inFill and not buff.timeless then BorderTime(button, shape) end
                    IconAndTime(button, shape, buff)
                end
                if buff.max and not apart then Stack(button, parent, shape, buff, key, count, max) end
                Appear(button, shape, buff)
            end)
            if apart then
                AddSlot({ key = "piece", spells = variant.spells }, count, function(button)
                    button:SetAlpha(opacity)
                    GlidingStack(button, shape, buff, key, count, max)
                    Appear(button, shape, buff)
                end)
            end
        end
    end
    local max = buff.max
    if not max or not M.db.profile.flash then return end
    local any = AnyVariant(buff)
    for count = 2, max do
        AddSlot(any, count, function(button)
            button:SetAlpha(opacity)
            Flash(button, shape, buff, count, max)
        end)
    end
end

---The arc or ring for each buff of the layout, with its dark band and grey rim.
---@param parent Frame
---@return AddonTrackerShape[]
local function Shapes(parent)
    local rings = 0
    for _, placed in ipairs(M.layout) do
        if not ARCS[placed.place] then rings = rings + 1 end
    end
    ---@type AddonTrackerShape[]
    local shapes = {}
    local ring = 0
    for index, placed in ipairs(M.layout) do
        local arc, buff = ARCS[placed.place], placed.buff
        local frame = CreateFrame("Frame", nil, parent)
        frame:SetPoint("CENTER", parent, "CENTER")
        frame:SetAlpha(M:Opacity(buff.key))
        ---@type AddonTrackerShape
        local shape = {
            frame = frame,
            side = arc and arc.side,
            radius = arc and arc.radius or RING_RADIUS,
            buff = buff,
            x = 0,
            y = 0,
        }
        if arc then
            frame:SetSize(1, 1)
            if Look(shape).bar then
                frame:SetPoint("CENTER", parent, "CENTER", arc.side * (arc.radius - BAR_RADIUS), 0)
                shape.radius = BAR_RADIUS
            end
        else
            ring = ring + 1
            frame:ClearAllPoints()
            shape.x, shape.y = (ring - (rings + 1) / 2) * RING_STEP, RING_Y
            frame:SetPoint("CENTER", parent, "CENTER", shape.x, shape.y)
            frame:SetSize(2 * RING_BOX * RING_RADIUS, 2 * RING_BOX * RING_RADIUS)
        end
        local faded = M.db.profile.back == M.backs.faded
        local empty = M.db.profile.empty and buff.max or 0 -- the pieces to show before there is a stack
        local stacks = M:Of(buff, "stacks")
        local part = PARTS[stacks] --[[@as string]]
        local wide = stacks == M.stacks.rim and empty > 0
            or stacks == M.stacks.fill and buff.max ~= nil and not buff.timeless
            or M.db.profile.swing and buff.swings
        local column = faded and COLUMN.faded or COLUMN.band
        if wide then column = faded and COLUMN.wideFaded or COLUMN.wideBand end
        local band = Whole(frame, shape, PARTS.rim, column, "BACKGROUND", Skin.Dark())
        band:SetAlpha(M.db.profile.band)
        local on = frame
        if empty > 0 and stacks == M.stacks.over then
            on = Above(frame, frame:GetFrameLevel() + (empty + 1) * LEVELS)
        end
        for piece = 1, empty do
            Piece(on, shape, part, piece, empty, "BORDER", GREY):SetAlpha(GREY_ALPHA)
        end
        shapes[index] = shape
    end
    return shapes
end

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
    container:AddAuraSlot(key, buff.onTarget and "HARMFUL|PLAYER" or "HELPFUL", {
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

---The slots with the wild light of a buff, each in the frame of the kind its variant is.
---@param build AddonTrackerBuild
---@param shape AddonTrackerShape
---@param buff AddonTrackerBuff
---@param AddIn fun(surge: AddonTrackerSurge, variant: AddonTrackerVariant, level: number, draw: fun(button: AddonAuraButton))
local function AddWild(build, shape, buff, AddIn)
    if RunsRound(shape, buff) or StacksFill(buff) then return end
    for _, variant in ipairs(buff.variants) do
        local light, kind = M:WildLight(buff, variant.key)
        if light and kind then
            -- Above the fill of every count.
            AddIn(M:Surge(build, kind), variant, (buff.max or 1) * LEVELS + 2, function(button)
                WildFill(button, shape, buff, light)
            end)
        end
    end
end

---The real thing: the layout with the game filling it in.
---@param build AddonTrackerBuild
local function DrawLive(build)
    local shapes = Shapes(build)
    build.shapes = shapes
    AddSwing(build, shapes, 0)
    build.player, build.target = Container(build, "player"), Container(build, "target")
    for index, placed in ipairs(M.layout) do
        local buff = placed.buff
        local container = buff.onTarget and build.target or build.player
        BuffSlots(shapes[index], buff, function(variant, count, draw)
            AddSlot(container, buff, variant, count, count * LEVELS, draw)
        end)
        AddWild(build, shapes[index], buff, function(surge, variant, level, draw)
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
    for _, surge in pairs(build.surges) do
        for _, container in pairs(surge.containers) do
            Start(container)
        end
    end
end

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

---The preview: the same slots on frames of the addon's own, of each buff the first variant.
---@param build AddonTrackerBuild
local function DrawExample(build)
    local shapes = Shapes(build)
    AddSwing(build, shapes, EXAMPLE_LEFT)
    for index, placed in ipairs(M.layout) do
        local first = placed.buff.variants[1]
        BuffSlots(shapes[index], placed.buff, function(variant, count, draw)
            if variant ~= first and not SHARED[variant.key] then return end
            draw(ExampleButton(build, 2 + count * LEVELS, first.spells[1]))
        end)
        AddWild(build, shapes[index], placed.buff, function(surge, variant, level, draw)
            if variant == first then draw(ExampleButton(surge.frame, 2 + level, first.spells[1])) end
        end)
    end
end

---A seal's fill on a frame of the addon's own, to fade out in: the game hides a slot at once.
---@param build AddonTrackerBuild
---@param key string the seal's
---@return AddonTrackerGhost? nil when the seal has no place
local function Ghost(build, key)
    local ghost = build.ghosts[key]
    if ghost then return ghost end
    for index, placed in ipairs(M.layout) do
        if placed.buff.key == "seal" then
            local frame = ExampleButton(build, 2, 0) -- below the slots
            Fill(frame, frame, build.shapes[index], placed.buff, key)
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
    end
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

---What the drawing depends on, in one string.
---@return string
local function Signature()
    local profile = M.db.profile
    local parts = { profile.style, profile.back }
    for _, value in ipairs({
        profile.time,
        profile.empty,
        profile.band,
        profile.swing,
        profile.flash,
        profile.smooth,
        profile.drain,
        profile.react,
        profile.speed,
        profile.appearTime,
    }) do
        parts[#parts + 1] = tostring(value)
    end
    for _, placed in ipairs(M.layout) do
        local buff = placed.buff
        parts[#parts + 1] = buff.key .. "@" .. placed.place
        parts[#parts + 1] = M:Of(buff, "look")
        parts[#parts + 1] = M:Of(buff, "stacks")
        parts[#parts + 1] = M:Of(buff, "appear")
        parts[#parts + 1] = M:Of(buff, "motion")
        parts[#parts + 1] = SharedBar(buff) or M:Of(buff, "fill")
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
    build.signature, build.surges, build.ghosts = signature, {}, {}
    -- What a patch changes about the containers must not take the rest of the addon along.
    local ok, problem = pcall(DrawIn, build)
    if not ok then Addon.Log("tracker", tostring(problem), "not drawn") end
    return build
end

---Draws the layout, or what changed in it, and the preview while that is on.
function M:Draw()
    local signature = Signature()
    self.build = Renew(self.build, signature, DrawLive)
    if self.previewing then self.sample = Renew(self.sample, signature, DrawExample) end
    if self.sample then self.sample:SetShown(self.previewing) end
    self.build:SetShown(not self.previewing)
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
