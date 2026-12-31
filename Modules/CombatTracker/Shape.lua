local _, ns = ...

-- What the tracker draws in: an arc beside the character, or a ring or a lying bar below it. What they have in common
-- is in Shape; an Arc, a Ring and a Beam each say only what is their own, so that the slots need not ask which it is.

---@type Addon
local Addon = ns
local M = Addon:GetModule("CombatTracker") --[[@as AddonCombatTracker]]
local Alive = LibStub("LibComeAlive-1.0") --[[@as LibComeAlive]]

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
M.PARTS = { rim = "", over = "-over", back = "-back", fill = "-fill" }
local PARTS = M.PARTS
local FIRST_RIM = 3 -- the fewest pieces a rim is drawn in: the next column or row, and so on

-- Where the places are, in pixels before the scale and without the gaps of the settings. side: -1 is left of the
-- character, 1 right.
local ARCS = {
    leftOuter = { side = -1, radius = 150 },
    leftInner = { side = -1, radius = 110, inner = true },
    rightOuter = { side = 1, radius = 150 },
    rightInner = { side = 1, radius = 110, inner = true },
}
local RING_RADIUS, RING_STEP, RING_Y = 24, 68, -165
local ICON_RADIUS = 0.935 -- in R: the middle of the fill
local BAR_RADIUS = 150 -- upright bars are all as high as the outer arcs
M.LEVELS = 4 -- frame levels a count needs for itself

---A frame above the fill of every count.
---@param parent Frame
---@param level number
---@return Frame
function M.Above(parent, level)
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetAllPoints(parent)
    frame:SetFrameLevel(level)
    return frame
end

-- Both ---------------------------------------------------------------------------------------------------------------

---@type AddonTrackerShape
local Shape = {}
Shape.__index = Shape

---@return AddonTrackerLook
function Shape:Look()
    return LOOKS[M:Of(self.buff, "look")]
end

---What the names of its art end in.
---@return string
function Shape:Ending()
    return "-" .. self:Look().rings
end

---@param part string a PARTS value
---@return string
function Shape:Sheet(part)
    return ART .. self.sheets .. part .. self:Ending()
end

---The fill in one drawing: a round bar, or the mask of what is not cut to the shape itself.
---@return string
function Shape:RoundArt()
    return ART .. "tracker-round-" .. self.kind .. self:Ending()
end

---The painted fill of a variant.
---@param key string
---@return string
function Shape:Painting(key)
    return MATERIALS .. key .. "-" .. self.kind .. self:Ending()
end

---The pieces of stacks in a painting.
---@param key string
---@param part string a PARTS value
---@param count number
---@return string? nil when it is not painted in that many
function Shape:PaintedPieces(key, part, count)
    if not (self.cutsFill and part == PARTS.fill) and M.PIECES[key] ~= count then return end
    return MATERIALS .. key .. (part == PARTS.rim and self.rimPieces or self.fillPieces) .. self:Ending()
end

---Whether it is a straight bar.
---@return boolean
function Shape:IsBar()
    return false
end

---Whether its icon is a circle: a straight bar has a square one, unless the player says otherwise.
---@return boolean
function Shape:HasRoundIcon()
    local icons = M.db.profile.icons
    return icons == M.icons.round or icons == M.icons.look and not self:IsBar()
end

---Whether the fill runs out along the circle: its texture cannot move.
---@return boolean
function Shape:RunsRound()
    return not self.buff.timeless and M.db.profile.style == M.styles.round and not self:IsBar()
end

---The whole fill in one colour.
---@param parent Frame
---@param color number[]
---@return Texture
function Shape:PlainFill(parent, color)
    return self:Whole(parent, PARTS.rim, COLUMN.fill, "ARTWORK", color)
end

---A bar that runs out along the circle. The game fills a round bar clockwise from the bottom.
---@param bar StatusBar
---@param path string the round art or a painted one
---@param color number[]
---@return Texture
function Shape:RoundBar(bar, path, color)
    bar:SetSize(2 * ROUND_BOX * self.radius, 2 * ROUND_BOX * self.radius)
    bar:SetPoint("CENTER", self.frame, "CENTER")
    local texture = bar:CreateTexture(nil, "ARTWORK")
    texture:SetTexture(path)
    texture:SetAllPoints(bar)
    bar:SetRenderMode(Enum.StatusBarRenderMode.Radial)
    bar:SetStatusBarTexture(texture)
    bar:SetStatusBarColor(color[1], color[2], color[3], 1)
    self:Limit(texture)
    texture:SetRadialProgressBarFeather(0)
    return texture
end

---How far the line along the border reaches above and below the middle, in R.
---@return number
function Shape:BorderReach()
    return self.reach
end

---Turns a painting that moves, which runs up the right side: elsewhere it is mirrored.
---@param texture Texture
function Shape:Turn(texture)
    if self.side ~= 1 then texture:SetTexCoord(1, 0, 0, 1) end
end

---A bar that runs out straight down: unseen itself, it says how much of the fill shows.
---@param bar StatusBar
---@param fill Texture
---@param reach number? how far that is above and below the middle, in R; as far as the fill without it
---@return MaskTexture
function Shape:StraightBar(bar, fill, reach)
    bar:SetPoint("CENTER", fill, "CENTER")
    local width, height = fill:GetWidth(), 2 * (reach or self.reach) * self.radius
    bar:SetSize(width, height)
    return Alive:Reveal(bar, fill, width, height)
end

---A line along the border that runs out.
---@param parent Frame
---@return StatusBar
function Shape:BorderBar(parent)
    local bar = CreateFrame("StatusBar", nil, parent)
    self:StraightBar(bar, self:Whole(bar, PARTS.fill, 0, "OVERLAY", LIT), self:BorderReach())
    return bar
end

---Shows of a texture only what is in the shape.
---@param parent Frame
---@param texture Texture
function Shape:CutOut(parent, texture)
    local mask = parent:CreateMaskTexture()
    mask:SetTexture(self:RoundArt(), "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    mask:SetSize(2 * ROUND_BOX * self.radius, 2 * ROUND_BOX * self.radius)
    mask:SetPoint("CENTER", self.frame, "CENTER")
    texture:AddMaskTexture(mask)
end

---A shared bar as the fill.
---@param parent Frame
---@param path string
---@param color number[]
---@return Texture
function Shape:SharedFill(parent, path, color)
    local texture = self:PaintedFill(parent, path, color)
    self:Raise(texture)
    self:CutOut(parent, texture)
    return texture
end

---A painting that moves, or the light over it: more of it than shows, cut to the shape.
---@param button AddonAuraButton
---@param parent Frame
---@param name string of its art
---@param color number[]
---@param bright number how much of that
---@param light AddonTrackerLight?
---@return Texture
function Shape:MovingFill(button, parent, name, color, bright, light)
    local texture = parent:CreateTexture(nil, "ARTWORK", nil, light and 1 or 0)
    self:PutMoving(parent, texture, MATERIALS .. name)
    self:Turn(texture)
    texture:SetVertexColor(color[1] * bright, color[2] * bright, color[3] * bright)
    if light then texture:SetBlendMode("ADD") end
    M:Flow(button, texture, self, self:IsBar(), light)
    if light then M:Flicker(button, texture, light) end
    return texture
end

---What always shows: the dark band, and the pieces of the rim there is no stack for yet.
function Shape:DrawBack()
    local profile, buff, frame = M.db.profile, self.buff, self.frame
    local faded = profile.back == M.backs.faded
    local empty = profile.empty and buff.max or 0 -- the pieces to show before there is a stack
    local stacks = M:Of(buff, "stacks")
    local wide = stacks == M.stacks.rim and empty > 0
        or stacks == M.stacks.fill and buff.max ~= nil and not buff.timeless
        or profile.swing and buff.swings
    local column = faded and COLUMN.faded or COLUMN.band
    if wide then column = faded and COLUMN.wideFaded or COLUMN.wideBand end
    self:Whole(frame, PARTS.rim, column, "BACKGROUND", Skin.Dark()):SetAlpha(profile.band)
    local on = frame
    if empty > 0 and stacks == M.stacks.over then
        on = M.Above(frame, frame:GetFrameLevel() + (empty + 1) * M.LEVELS)
    end
    local part = PARTS[stacks] --[[@as string]]
    for piece = 1, empty do
        self:Piece(on, part, piece, empty, "BORDER", GREY):SetAlpha(GREY_ALPHA)
    end
end

-- An arc ------------------------------------------------------------------------------------------------------------

---@type AddonTrackerShape
local Arc = setmetatable({
    kind = "arc",
    sheets = "tracker-arcs",
    fillPieces = "-arc", -- the whole, of which each piece is cut
    cutsFill = true,
    rimPieces = "-arcrim",
    reach = math.sin(math.rad(SPAN)),
}, Shape)
Arc.__index = Arc

---@param frame Frame
---@param buff AddonTrackerBuff
---@param place { side: number, radius: number, inner: boolean? }
---@return AddonTrackerShape
local function NewArc(frame, buff, place)
    local profile, side = M.db.profile, place.side
    local radius = place.radius - (place.inner and profile.arcGap or 0)
    local arc = setmetatable({ frame = frame, buff = buff, side = side, radius = radius, x = 0, y = 0 }, Arc)
    local x = side * profile.middleGap
    if arc:IsBar() then
        x, arc.radius = x + side * (radius - BAR_RADIUS), BAR_RADIUS
    end
    frame:SetPoint("CENTER", frame:GetParent(), "CENTER", x, 0)
    frame:SetSize(1, 1)
    return arc
end

---@return string
function Arc:Ending()
    return "-" .. M:Of(self.buff, "look")
end

---@return boolean
function Arc:IsBar()
    return self:Look().bar == true
end

---@return number
function Arc:BorderReach()
    return self:Look().reach
end

---The drawing in one column of the sheet, or the piece of it between two heights in R.
---@param parent Frame
---@param shape AddonTrackerShape
---@param sheet string its path
---@param column number? without it the sheet has only this drawing
---@param layer DrawLayer
---@param color number[]
---@param from number?
---@param to number?
---@return Texture
local function ArcCell(parent, shape, sheet, column, layer, color, from, to)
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
    if column then
        left, right = column * SHEET.cell / SHEET.width, (column + 1) * SHEET.cell / SHEET.width
    end
    if side < 0 then
        left, right = right, left
    end
    local high = 2 * ARC_BOX.half
    texture:SetTexCoord(left, right, 0.5 - to / high, 0.5 - from / high)
    return texture
end

---@param parent Frame
---@param part string a PARTS value
---@param column number
---@param layer DrawLayer
---@param color number[]
---@return Texture
function Arc:Whole(parent, part, column, layer, color)
    return ArcCell(parent, self, self:Sheet(part), column, layer, color)
end

---The height in R at which one piece ends and the next begins.
---@param shape AddonTrackerShape
---@param part string a PARTS value
---@param degrees number from the middle, up
---@return number
local function Height(shape, part, degrees)
    local look = shape:Look()
    if look.bar then return degrees / SPAN * shape.reach end
    return (part == PARTS.rim and look.cut or look.inner) * math.sin(math.rad(degrees))
end

---From the lower end. An arc only ever goes up, so each piece has heights of its own.
---@param parent Frame
---@param part string a PARTS value
---@param piece number
---@param count number
---@param layer DrawLayer
---@param color number[]
---@param painted string? in the texture of its buff
---@return Texture
function Arc:Piece(parent, part, piece, count, layer, color, painted)
    local step = 2 * SPAN / count
    local from = piece == 1 and -ARC_BOX.half or Height(self, part, -SPAN + (piece - 1) * step)
    local to = piece == count and ARC_BOX.half or Height(self, part, -SPAN + piece * step)
    if painted and part == PARTS.fill then
        local gap = self:Look().gap
        return self:PaintedFill(
            parent,
            painted,
            color,
            from + (piece > 1 and gap or 0),
            to - (piece < count and gap or 0)
        )
    end
    local column = not painted and COLUMN.wideBand + 1 + count - FIRST_RIM or nil
    return ArcCell(parent, self, painted or self:Sheet(part), column, layer, color, from, to)
end

---Of the two arcs in the drawing, the one on this side.
---@param parent Frame
---@param path string
---@param color number[]
---@param from number? the heights it is cut at, in R
---@param to number?
---@return Texture
function Arc:PaintedFill(parent, path, color, from, to)
    from, to = from or -ROUND_BOX, to or ROUND_BOX
    local radius, side = self.radius, self.side
    local texture = parent:CreateTexture(nil, "ARTWORK")
    texture:SetTexture(path)
    texture:SetVertexColor(color[1], color[2], color[3])
    local x, y = side * (ROUND_BOX + ARC_BOX.left) / 2 * radius, (from + to) / 2 * radius
    texture:SetSize((ROUND_BOX - ARC_BOX.left) * radius, (to - from) * radius)
    texture:SetPoint("CENTER", self.frame, "CENTER", x, y)
    local top, bottom = 0.5 - to / (2 * ROUND_BOX), 0.5 - from / (2 * ROUND_BOX)
    local edge = (ROUND_BOX + ARC_BOX.left) / (2 * ROUND_BOX)
    if side > 0 then
        texture:SetTexCoord(edge, 1, top, bottom)
    else
        texture:SetTexCoord(0, 1 - edge, top, bottom)
    end
    return texture
end

---From its lower end up; the right one the other way round.
---@param texture Texture
function Arc:Limit(texture)
    texture:SetRadialProgressBarStartOffset((self.side < 0 and 90 - SPAN or 270 + SPAN) / 360)
    texture:SetRadialProgressBarEndOffset(1 - 2 * SPAN / 360)
    texture:SetRadialProgressBarReverse(self.side > 0)
end

---Its top at the outer edge.
---@param texture Texture
function Arc:Raise(texture)
    local left, right = self.side > 0 and 1 or 0, self.side > 0 and 0 or 1
    texture:SetTexCoord(1, left, 0, left, 1, right, 0, right)
end

---@param parent Frame
---@param texture Texture
---@param art string
function Arc:PutMoving(parent, texture, art)
    local radius, side = self.radius, self.side
    if self:IsBar() then
        texture:SetTexture(art .. "-strip", "CLAMP", "REPEAT")
        texture:SetSize((BAR_BOX.right - BAR_BOX.left) * radius, 2 * self.reach * radius)
        texture:SetPoint("CENTER", self.frame, "CENTER", side * (BAR_BOX.left + BAR_BOX.right) / 2 * radius, 0)
        return
    end
    texture:SetTexture(art .. "-wheel-" .. self:Look().rings)
    texture:SetSize(2 * ROUND_BOX * radius, 2 * ROUND_BOX * radius)
    texture:SetPoint("CENTER", self.frame, "CENTER")
    self:CutOut(parent, texture)
    -- That has both arcs: only the one on this side.
    local half = parent:CreateMaskTexture()
    half:SetTexture(WHITE, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    half:SetSize(ROUND_BOX * radius, 2 * ROUND_BOX * radius)
    half:SetPoint(side > 0 and "LEFT" or "RIGHT", self.frame, "CENTER")
    texture:AddMaskTexture(half)
end

---Below the lower end.
---@param box Frame
---@return number size
---@return Frame below what the time goes under
function Arc:PutIcon(box)
    local look = self:Look()
    local size, radius = look.icon, ICON_RADIUS * self.radius
    -- Past the end of the band by half the icon's diagonal, so its corner stays off the arc. A round one has none.
    local half = self:HasRoundIcon() and 0.55 or 0.71
    local angle = math.rad(SPAN + 1) + half * size / radius
    local x, y = math.cos(angle) * radius, math.sin(angle) * radius
    if look.bar then
        x, y = radius, self.reach * self.radius + size / 2 + 5
    end
    box:SetPoint("CENTER", self.frame, "CENTER", self.side * x, -y)
    return size, box
end

-- A ring ------------------------------------------------------------------------------------------------------------

---@type AddonTrackerShape
local Ring = setmetatable({
    kind = "ring",
    sheets = "tracker-rings",
    fillPieces = "-ringfill",
    rimPieces = "-ringrim",
    reach = 1,
}, Shape)
Ring.__index = Ring

---@param frame Frame
---@param buff AddonTrackerBuff
---@param index number which of the rings it is
---@param count number how many there are
---@return AddonTrackerShape
local function NewRing(frame, buff, index, count)
    local x = (index - (count + 1) / 2) * (RING_STEP + M.db.profile.belowGap)
    frame:SetPoint("CENTER", frame:GetParent(), "CENTER", x, RING_Y)
    frame:SetSize(2 * RING_BOX * RING_RADIUS, 2 * RING_BOX * RING_RADIUS)
    return setmetatable({ frame = frame, buff = buff, radius = RING_RADIUS, x = x, y = RING_Y }, Ring)
end

---@return number
function Ring:BorderReach()
    return self:Look().ring
end

---The drawing in one cell of the sheet.
---@param parent Frame
---@param shape AddonTrackerShape
---@param sheet string its path
---@param column number
---@param row number? without it the sheet has only this row
---@param layer DrawLayer
---@param color number[]
---@return Texture
local function RingCell(parent, shape, sheet, column, row, layer, color)
    local texture = parent:CreateTexture(nil, layer)
    texture:SetTexture(sheet)
    texture:SetVertexColor(color[1], color[2], color[3])
    texture:SetSize(2 * RING_BOX * shape.radius, 2 * RING_BOX * shape.radius)
    texture:SetPoint("CENTER", shape.frame, "CENTER")
    local wide, high = SHEET.cell / SHEET.width, SHEET.cell / SHEET.height
    if not row then
        row, high = 0, 1
    end
    texture:SetTexCoord(column * wide, (column + 1) * wide, row * high, (row + 1) * high)
    return texture
end

---@param parent Frame
---@param part string a PARTS value
---@param column number
---@param layer DrawLayer
---@param color number[]
---@return Texture
function Ring:Whole(parent, part, column, layer, color)
    return RingCell(parent, self, self:Sheet(part), column, 0, layer, color)
end

---Clockwise from the top.
---@param parent Frame
---@param part string a PARTS value
---@param piece number
---@param count number
---@param layer DrawLayer
---@param color number[]
---@param painted string? in the texture of its buff
---@return Texture
function Ring:Piece(parent, part, piece, count, layer, color, painted)
    local row = not painted and count - FIRST_RIM + 1 or nil
    return RingCell(parent, self, painted or self:Sheet(part), piece - 1, row, layer, color)
end

---@param parent Frame
---@param path string
---@param color number[]
---@param _from number? the heights it is cut at, in R
---@param _to number?
---@return Texture
function Ring:PaintedFill(parent, path, color, _from, _to)
    local texture = parent:CreateTexture(nil, "ARTWORK")
    texture:SetTexture(path)
    texture:SetVertexColor(color[1], color[2], color[3])
    texture:SetSize(2 * ROUND_BOX * self.radius, 2 * ROUND_BOX * self.radius)
    texture:SetPoint("CENTER", self.frame, "CENTER")
    return texture
end

---It goes all the way round, and has no outer end.
---@param _texture Texture
function Ring:Limit(_texture) end

---@param _texture Texture
function Ring:Raise(_texture) end

---@param _parent Frame
---@param texture Texture
---@param art string
function Ring:PutMoving(_parent, texture, art)
    texture:SetTexture(art .. "-ring-" .. self:Look().rings)
    texture:SetSize(2 * ROUND_BOX * self.radius, 2 * ROUND_BOX * self.radius)
    texture:SetPoint("CENTER", self.frame, "CENTER")
end

---In the middle.
---@param box Frame
---@return number size
---@return Frame below what the time goes under
function Ring:PutIcon(box)
    box:SetPoint("CENTER", self.frame, "CENTER")
    return self.radius, self.frame
end

-- A lying bar -------------------------------------------------------------------------------------------------------

-- In pixels before the scale. Its parts are from one height to another, from its middle.
local BEAM = { width = 120, step = 38, y = -152, gap = 1 }
local BEAM_FILL, BEAM_RIM = { -7, 7 }, { -12, -9 }
local BEAM_PARTS = {
    [PARTS.rim] = BEAM_RIM,
    [PARTS.over] = { -2, 2 },
    [PARTS.back] = { -3, 3 },
    [PARTS.fill] = BEAM_FILL,
}
local BEAM_BAND, BEAM_WIDE = { -8, 8 }, { -13, 8 }
local BEAM_WHOLE = {
    [COLUMN.fill] = BEAM_FILL,
    [COLUMN.band] = BEAM_BAND,
    [COLUMN.faded] = BEAM_BAND,
    [COLUMN.wideBand] = BEAM_WIDE,
    [COLUMN.wideFaded] = BEAM_WIDE,
}

---@type AddonTrackerShape
local Beam = setmetatable({ along = true }, Shape)
Beam.__index = Beam

---@param frame Frame
---@param buff AddonTrackerBuff
---@param y number
---@return AddonTrackerShape
local function NewBeam(frame, buff, y)
    frame:SetPoint("CENTER", frame:GetParent(), "CENTER", 0, y)
    frame:SetSize(1, 1)
    return setmetatable({ frame = frame, buff = buff, radius = RING_RADIUS, x = 0, y = y }, Beam)
end

---A box in the bar.
---@param parent Frame
---@param shape AddonTrackerShape
---@param path string
---@param heights number[] of its lower and its upper edge
---@param layer DrawLayer
---@param color number[]
---@param from number? where it begins, in pixels from the left end
---@param to number?
---@return Texture
local function BeamBox(parent, shape, path, heights, layer, color, from, to)
    from, to = from or 0, to or BEAM.width
    local texture = parent:CreateTexture(nil, layer)
    texture:SetTexture(path)
    texture:SetVertexColor(color[1], color[2], color[3])
    texture:SetSize(to - from, heights[2] - heights[1])
    local x, y = (from + to - BEAM.width) / 2, (heights[1] + heights[2]) / 2
    texture:SetPoint("CENTER", shape.frame, "CENTER", x, y)
    return texture
end

---Lays a painting down: what runs up in its file runs to the right.
---@param texture Texture
---@param from number the part of its length it shows, from 0 to 1
---@param to number
local function Lay(texture, from, to)
    texture:SetTexCoord(1, 1 - from, 0, 1 - from, 1, 1 - to, 0, 1 - to)
end

---@return boolean
function Beam:IsBar()
    return true
end

---@param key string
---@return string
function Beam:Painting(key)
    return MATERIALS .. key .. "-strip"
end

---The pieces are cut from the whole.
---@param key string
---@param _part string
---@param _count number
---@return string
function Beam:PaintedPieces(key, _part, _count)
    return self:Painting(key)
end

---From its left end.
---@param bar StatusBar
---@param fill Texture
---@param _reach number?
---@return MaskTexture
function Beam:StraightBar(bar, fill, _reach)
    bar:SetPoint("CENTER", fill, "CENTER")
    local width, height = fill:GetSize()
    bar:SetSize(width, height)
    return Alive:Reveal(bar, fill, width, height, true)
end

---@param parent Frame
---@param part string a PARTS value
---@param column number
---@param layer DrawLayer
---@param color number[]
---@return Texture
function Beam:Whole(parent, part, column, layer, color)
    local heights = part == PARTS.rim and BEAM_WHOLE[column] or BEAM_RIM
    local around = heights[2] > BEAM_FILL[2] and 1 or 0 -- a band is wider than what lies on it
    local texture = BeamBox(parent, self, WHITE, heights, layer, color, -around, BEAM.width + around)
    if column == COLUMN.faded or column == COLUMN.wideFaded then
        local r, g, b = color[1], color[2], color[3]
        texture:SetGradient("VERTICAL", CreateColor(r, g, b, 1), CreateColor(r, g, b, 0.35))
    end
    return texture
end

---From the left.
---@param parent Frame
---@param part string a PARTS value
---@param piece number
---@param count number
---@param layer DrawLayer
---@param color number[]
---@param painted string? in the texture of its buff
---@return Texture
function Beam:Piece(parent, part, piece, count, layer, color, painted)
    local size = BEAM.width / count
    local from = (piece - 1) * size + (piece > 1 and BEAM.gap or 0)
    local to = piece * size - (piece < count and BEAM.gap or 0)
    local texture = BeamBox(parent, self, painted or WHITE, BEAM_PARTS[part], layer, color, from, to)
    if painted then Lay(texture, from / BEAM.width, to / BEAM.width) end
    return texture
end

---@param parent Frame
---@param path string
---@param color number[]
---@param _from number? the heights it is cut at, in R
---@param _to number?
---@return Texture
function Beam:PaintedFill(parent, path, color, _from, _to)
    local texture = BeamBox(parent, self, path, BEAM_FILL, "ARTWORK", color)
    Lay(texture, 0, 1)
    return texture
end

---It lies as this bar does.
---@param parent Frame
---@param path string
---@param color number[]
---@return Texture
function Beam:SharedFill(parent, path, color)
    return BeamBox(parent, self, path, BEAM_FILL, "ARTWORK", color)
end

---@param texture Texture
function Beam:Turn(texture)
    Lay(texture, 0, 1)
end

---@param _parent Frame
---@param texture Texture
---@param art string
function Beam:PutMoving(_parent, texture, art)
    texture:SetTexture(art .. "-strip", "CLAMP", "REPEAT")
    texture:SetSize(BEAM.width, BEAM_FILL[2] - BEAM_FILL[1])
    texture:SetPoint("CENTER", self.frame, "CENTER")
end

---At the left end.
---@param box Frame
---@return number size
---@return Frame below what the time goes under
function Beam:PutIcon(box)
    local size = self:Look().icon
    box:SetPoint("CENTER", self.frame, "CENTER", -BEAM.width / 2 - 4 - size / 2, 0)
    return size, box
end

-- The layout --------------------------------------------------------------------------------------------------------

---Whether a buff below the character is a lying bar: always, or when its look has bars.
---@param buff AddonTrackerBuff
---@return boolean
local function Lies(buff)
    local below = M.db.profile.below
    return below == M.belows.bar or below == M.belows.look and LOOKS[M:Of(buff, "look")].bar == true
end

---The arc, ring or lying bar for each buff of the layout, with its dark band and grey rim.
---@param parent Frame
---@return AddonTrackerShape[]
function M.NewShapes(parent)
    local rings, ring, beams = 0, 0, 0
    local gap = M.db.profile.belowGap
    for _, placed in ipairs(M.layout) do
        if not ARCS[placed.place] and not Lies(placed.buff) and not placed.after then rings = rings + 1 end
    end
    ---@type AddonTrackerShape[]
    local shapes = {}
    for index, placed in ipairs(M.layout) do
        local place, buff = ARCS[placed.place], placed.buff
        -- One that follows another has the place of the one before it, and its dark band.
        local step = placed.after and 0 or 1
        local frame = CreateFrame("Frame", nil, parent)
        frame:SetAlpha(M:Opacity(buff.key))
        if place then
            shapes[index] = NewArc(frame, buff, place)
        elseif Lies(buff) then
            -- One under the other, and under the rings.
            local under = rings > 0 and RING_STEP + gap or 0
            beams = beams + step
            shapes[index] = NewBeam(frame, buff, BEAM.y - (beams - 1) * (BEAM.step + gap) - under)
        else
            ring = ring + step
            shapes[index] = NewRing(frame, buff, ring, rings)
        end
        if not placed.after then shapes[index]:DrawBack() end
    end
    return shapes
end
