local _, ns = ...

-- Draws the layout. Behind every arc and ring lies a dark band with a grey rim, which always shows. On top
-- the game draws the buffs, in slots of its aura containers: a slot is a button the game shows while one
-- of the slot's spells is on the unit, and fills in. The addon hands it an icon, a text and a bar while the
-- slot is made; after that the button is closed to addons, so another look means new containers.
-- A count works by slots too: the game hides a slot's bar for the count, and all that hangs in it, below
-- the least that bar goes from. So each count of each variant has a slot with its piece of the rim, and for a
-- buff with a colour per count an arc over the one before.

---@type Addon
local Addon = ns
local M = Addon:GetModule("CombatTracker") --[[@as AddonCombatTracker]]

local Skin = Addon.Skin
local ART = Skin.ART
local WHITE = "Interface\\Buttons\\WHITE8X8"
local GREY, GREY_ALPHA = { 0.43, 0.43, 0.43 }, 0.45
local LIT = { 1, 1, 1 }

-- tools/arcs.mjs draws the art per look, in R, the outer edge of an arc or a ring. A sheet has a drawing per
-- column: the fill, the dark band, the band with room for the rim, the rim in 3, 4 and 5 pieces, and both
-- bands faded. The round art has the fill of a ring, or of both arcs, in one drawing. tools/bend.mjs draws the
-- fill and the pieces of the rim per buff, painted, in MATERIALS. A bar texture of LibSharedMedia is straight,
-- so that one is cut to the shape with the round art as its mask.
local SPAN = 48 -- degrees an arc reaches above and below the middle
local SHEET = { width = 1024, height = 512, cell = 128 }
local MATERIALS = ART .. "materials\\"
local COLUMN = { fill = 0, band = 1, wideBand = 2, faded = 6, wideFaded = 7 }
local ARC_BOX = { left = 0.55, right = 1.15, half = 0.9 } -- what an arc's cell shows
local RING_BOX = 1.3 -- half of what a ring's cell shows
local ROUND_BOX = 1.04 -- half of what the round art shows
---@type table<string, AddonTrackerLook>
local LOOKS = {
    calm = { rings = "calm", icon = 18, time = 11, cut = 1.027 },
    crescent = { rings = "bold", icon = 24, time = 12, cut = 1.055 },
    band = { rings = "bold", icon = 24, time = 12, cut = 1.08 },
}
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
local LEVELS = 4 -- frame levels a count needs for itself

local EXAMPLE_LEFT, EXAMPLE_TIME = 0.65, "12" -- in the preview

---@return AddonTrackerLook
local function Look()
    return LOOKS[M.db.profile.look]
end

---What the names of a shape's art end in.
---@param shape AddonTrackerShape
---@return string
local function Ending(shape)
    return "-" .. (shape.side and M.db.profile.look or Look().rings)
end

---The drawing in one column of an arc's sheet, or the piece of it between two heights in R.
---@param parent Frame
---@param shape AddonTrackerShape
---@param column number
---@param layer DrawLayer
---@param color number[]
---@param from number?
---@param to number?
---@param painted string? a drawing on its own in place of the sheet's column
---@return Texture
local function ArcPiece(parent, shape, column, layer, color, from, to, painted)
    from, to = from or -ARC_BOX.half, to or ARC_BOX.half
    local radius, side = shape.radius, shape.side
    local texture = parent:CreateTexture(nil, layer)
    texture:SetTexture(painted or ART .. "tracker-arcs" .. Ending(shape))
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
    if not painted then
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
---@param column number
---@param row number
---@param layer DrawLayer
---@param color number[]
---@param painted string? a sheet with one row in place of the plain one
---@return Texture
local function RingPiece(parent, shape, column, row, layer, color, painted)
    local texture = parent:CreateTexture(nil, layer)
    texture:SetTexture(painted or ART .. "tracker-rings" .. Ending(shape))
    texture:SetVertexColor(color[1], color[2], color[3])
    texture:SetSize(2 * RING_BOX * shape.radius, 2 * RING_BOX * shape.radius)
    texture:SetPoint("CENTER", shape.frame, "CENTER")
    local wide, high = SHEET.cell / SHEET.width, SHEET.cell / SHEET.height
    if painted then
        row, high = 0, 1
    end
    texture:SetTexCoord(column * wide, (column + 1) * wide, row * high, (row + 1) * high)
    return texture
end

---A whole arc or ring: the fill or one of the bands.
---@param parent Frame
---@param shape AddonTrackerShape
---@param column number
---@param layer DrawLayer
---@param color number[]
---@return Texture
local function Whole(parent, shape, column, layer, color)
    if shape.side then return ArcPiece(parent, shape, column, layer, color) end
    return RingPiece(parent, shape, column, 0, layer, color)
end

---One piece of the rim: an arc's from its lower end, a ring's clockwise from the top.
---@param parent Frame
---@param shape AddonTrackerShape
---@param piece number
---@param count number how many pieces the rim has
---@param layer DrawLayer
---@param color number[]
---@param painted string? the rim of a buff in its texture
---@return Texture
local function RimPiece(parent, shape, piece, count, layer, color, painted)
    local index = count - FIRST_RIM
    if not shape.side then return RingPiece(parent, shape, piece - 1, index + 1, layer, color, painted) end
    -- An arc only ever goes up, so each piece has heights of its own.
    local step, rim = 2 * SPAN / count, Look().cut
    local from = piece == 1 and -ARC_BOX.half or rim * math.sin(math.rad(-SPAN + (piece - 1) * step))
    local to = piece == count and ARC_BOX.half or rim * math.sin(math.rad(-SPAN + piece * step))
    return ArcPiece(parent, shape, COLUMN.wideBand + 1 + index, layer, color, from, to, painted)
end

---The painted fill, for a bar that runs out straight down.
---@param parent Frame
---@param shape AddonTrackerShape
---@param path string
---@param color number[]
---@return Texture
local function PaintedFill(parent, shape, path, color)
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
    texture:SetSize((ROUND_BOX - ARC_BOX.left) * radius, 2 * ROUND_BOX * radius)
    texture:SetPoint("CENTER", shape.frame, "CENTER", side * (ROUND_BOX + ARC_BOX.left) / 2 * radius, 0)
    local edge = (ROUND_BOX + ARC_BOX.left) / (2 * ROUND_BOX)
    if side > 0 then
        texture:SetTexCoord(edge, 1, 0, 1)
    else
        texture:SetTexCoord(0, 1 - edge, 0, 1)
    end
    return texture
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

---A bar that runs out straight down: unseen itself, it says how much of the fill shows.
---@param bar StatusBar
---@param shape AddonTrackerShape
---@param fill Texture
local function StraightBar(bar, shape, fill)
    local reach = shape.side and math.sin(math.rad(SPAN)) or 1
    bar:SetPoint("CENTER", fill, "CENTER")
    bar:SetSize(fill:GetWidth(), 2 * reach * shape.radius)
    bar:SetOrientation("VERTICAL")
    bar:SetStatusBarTexture(WHITE)
    bar:SetStatusBarColor(1, 1, 1, 0)
    local mask = bar:CreateMaskTexture()
    mask:SetTexture(WHITE, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    mask:SetAllPoints(bar:GetStatusBarTexture())
    fill:AddMaskTexture(mask)
end

---The bar texture chosen from LibSharedMedia, when that is the fill and it is still there.
---@return string?
local function SharedBar()
    local library = M:SharedMedia()
    if not library or M.db.profile.fill ~= M.fills.media then return end
    return library:Fetch("statusbar", M.db.profile.media, true)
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

---@return boolean
local function Textured()
    return M.db.profile.fill == M.fills.texture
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
    local painted = Textured() and MATERIALS .. key .. "-" .. kind
    -- A painting has its own colours, except where the colour tells the count: that one is grey.
    local color = painted and not count and LIT or M:Color(key .. (count or ""))
    local shared, art = SharedBar(), ART .. "tracker-round-" .. kind
    ---@param on Frame
    ---@return Texture
    local function Still(on)
        if painted then return PaintedFill(on, shape, painted, color) end
        if shared then return SharedFill(on, shape, shared, color, art) end
        return Whole(on, shape, COLUMN.fill, "ARTWORK", color)
    end
    if buff.timeless then
        Still(parent)
        return
    end
    local bar = CreateFrame("StatusBar", nil, parent)
    if M.db.profile.style == M.styles.round then
        local texture = RoundBar(bar, shape, painted or shared or art, color)
        if shared then CutOut(bar, shape, texture, art) end
    else
        StraightBar(bar, shape, Still(bar))
    end
    button:SetDurationBar(bar, { direction = Enum.StatusBarTimerDirection.RemainingTime })
end

---The spell's icon, below the lower end of an arc or in a ring, and the time under it.
---@param button AddonAuraButton
---@param shape AddonTrackerShape
---@param buff AddonTrackerBuff
local function IconAndTime(button, shape, buff)
    local box = CreateFrame("Frame", nil, button, "BackdropTemplate")
    local look = Look()
    local below, size = box, look.icon
    if shape.side then
        local radius = ICON_RADIUS * shape.radius
        -- Past the end of the band by half the icon's diagonal, so its corner stays off the arc.
        local angle = math.rad(SPAN + 1) + 0.71 * size / radius
        box:SetPoint("CENTER", shape.frame, "CENTER", shape.side * math.cos(angle) * radius, -math.sin(angle) * radius)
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
    button:SetDurationText(text)
end

---The slots of one buff, one per count of each variant: the first with the icon, the time and the arc, the
---others with a piece of the rim, and an arc of their own when each count has its colour.
---@param shape AddonTrackerShape
---@param buff AddonTrackerBuff
---@param AddSlot fun(variant: AddonTrackerVariant, count: number, draw: fun(button: AddonAuraButton))
local function BuffSlots(shape, buff, AddSlot)
    local max = buff.max or 1
    for _, variant in ipairs(buff.variants) do
        local key = variant.key
        local rim = Textured() and MATERIALS .. key .. (shape.side and "-arcrim" or "-ringrim") .. Ending(shape) or nil
        for count = 1, max do
            AddSlot(variant, count, function(button)
                local parent = button --[[@as Frame]]
                if count > 1 then
                    local gate = CreateFrame("StatusBar", nil, button)
                    gate:SetAllPoints(button)
                    button:SetApplicationBar(gate, { minApplications = count, maxApplications = count })
                    parent = gate
                end
                if count == 1 or buff.steps then Fill(button, parent, shape, buff, key, buff.steps and count or nil) end
                if count == 1 then IconAndTime(button, shape, buff) end
                if max > 1 then
                    local color = buff.steps and M:Color(key .. count) or LIT
                    RimPiece(parent, shape, count, max, "OVERLAY", color, rim)
                end
            end)
        end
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
        ---@type AddonTrackerShape
        local shape = { frame = frame, side = arc and arc.side, radius = arc and arc.radius or RING_RADIUS }
        if arc then
            frame:SetSize(1, 1)
        else
            ring = ring + 1
            frame:ClearAllPoints()
            frame:SetPoint("CENTER", parent, "CENTER", (ring - (rings + 1) / 2) * RING_STEP, RING_Y)
            frame:SetSize(2 * RING_BOX * RING_RADIUS, 2 * RING_BOX * RING_RADIUS)
        end
        local faded = M.db.profile.back == M.backs.faded
        local empty = M.db.profile.empty and buff.max or 0 -- the pieces to show before there is a stack
        local column = faded and COLUMN.faded or COLUMN.band
        if empty > 0 then column = faded and COLUMN.wideFaded or COLUMN.wideBand end
        local band = Whole(frame, shape, column, "BACKGROUND", Skin.Dark())
        band:SetAlpha(M.db.profile.band)
        for piece = 1, empty do
            RimPiece(frame, shape, piece, empty, "BORDER", GREY):SetAlpha(GREY_ALPHA)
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

---The real thing: the layout with the game filling it in.
---@param build AddonTrackerBuild
local function DrawLive(build)
    local shapes = Shapes(build)
    build.player, build.target = Container(build, "player"), Container(build, "target")
    for index, placed in ipairs(M.layout) do
        local onTarget = placed.buff.onTarget
        local container = onTarget and build.target or build.player
        BuffSlots(shapes[index], placed.buff, function(variant, count, draw)
            ---@type table<number, boolean>
            local spells = {}
            for _, id in ipairs(variant.spells) do
                spells[id] = true
            end
            local key = placed.buff.key .. ":" .. variant.key
            if count > 1 then key = key .. ":" .. count end
            container:AddAuraSlot(key, onTarget and "HARMFUL|PLAYER" or "HELPFUL", {
                candidateFilters = { includeSpellIDs = spells },
                ---@param button AddonAuraButton
                initializeFrame = function(button)
                    button:SetAllPoints(container)
                    button:SetFrameLevel(container:GetFrameLevel() + count * LEVELS)
                    button:EnableMouse(false)
                    draw(button)
                end,
            })
        end)
    end
    Start(build.player)
    Start(build.target)
end

-- What a frame of the preview does with what an aura button is given: shows an example.
local Example = {}

---@param bar StatusBar
function Example:SetDurationBar(bar)
    bar:SetMinMaxValues(0, 1)
    bar:SetValue(EXAMPLE_LEFT)
end

---@param text FontString
function Example:SetDurationText(text)
    text:SetText(EXAMPLE_TIME)
end

---@param icon Texture
function Example:SetIcon(icon)
    icon:SetTexture(C_Spell.GetSpellTexture(self.spell))
end

-- The count is as high as it goes.
function Example:SetApplicationBar() end

---The preview: the same slots on frames of the addon's own, of each buff the first variant.
---@param build AddonTrackerBuild
local function DrawExample(build)
    local shapes = Shapes(build)
    for index, placed in ipairs(M.layout) do
        local first = placed.buff.variants[1]
        BuffSlots(shapes[index], placed.buff, function(variant, count, draw)
            if variant ~= first then return end
            local button = CreateFrame("Frame", nil, build) --[[@as AddonAuraButton]]
            for name, method in pairs(Example) do
                button[name] = method
            end
            button.spell = first.spells[1]
            button:SetAllPoints(build)
            button:SetFrameLevel(build:GetFrameLevel() + 2 + count * LEVELS)
            draw(button)
        end)
    end
end

---What the drawing depends on, in one string.
---@return string
local function Signature()
    local profile = M.db.profile
    local parts = { profile.style, profile.fill, SharedBar() or "", profile.look, profile.back }
    for _, value in ipairs({ profile.time, profile.empty, profile.band }) do
        parts[#parts + 1] = tostring(value)
    end
    for _, placed in ipairs(M.layout) do
        parts[#parts + 1] = placed.buff.key .. "@" .. placed.place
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
    build.signature = signature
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
end

---Takes everything off the screen.
function M:Clear()
    Discard(self.build)
    Discard(self.sample)
    self.build, self.sample = nil, nil
end

---Has the game look at the new target: a container does not notice by itself.
function M:FollowTarget()
    local target = self.build and self.build.target
    if target then target:UpdateAllAuras() end
end
