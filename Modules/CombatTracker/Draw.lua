local _, ns = ...

-- Draws the layout. Behind every arc and ring lies a dark band with a grey rim, which always shows. On top
-- the game draws the buffs, in slots of its aura containers: a slot is a button the game shows while one
-- of the slot's spells is on the unit, and fills in. The addon hands it an icon, a text and a bar while the
-- slot is made; after that the button is closed to addons, so another look means new containers.
-- A count works by slots too: the game hides a slot's bar for the count, and all that hangs in it, below
-- the least that bar goes from. So each count has a slot with its piece of the rim, and for a buff with a
-- colour per count an arc over the one before.

---@type Addon
local Addon = ns
local M = Addon:GetModule("CombatTracker") --[[@as AddonCombatTracker]]

local Skin = Addon.Skin
local ART = Skin.ART
local WHITE = "Interface\\Buttons\\WHITE8X8"
local GREY = { 0.3, 0.3, 0.3 }
local LIT = { 1, 1, 1 }

-- tools/arcs.mjs draws the art, in R, the outer edge of an arc or a ring. A sheet has a drawing per
-- column: the fill, the dark band, and the band with room for the rim. The round art has the fill of a
-- ring, or of both arcs, in one drawing; tools/bend.mjs draws the same per buff, painted, in MATERIALS.
-- All that is an arc is there twice: with square ends, and as a crescent.
local SPAN = 48 -- degrees an arc reaches above and below the middle
local SHEET = { width = 1024, height = 512, cell = 128 }
local MATERIALS = ART .. "materials\\"
local COLUMN = { fill = 0, band = 1, wideBand = 2 }
local ARC_BOX = { left = 0.55, right = 1.15, half = 0.9 } -- what an arc's cell shows
local RING_BOX = 1.3 -- half of what a ring's cell shows
local ROUND_BOX = 1.04 -- half of what the round art shows
---@type table<string, number>
local RIM = { square = 1.0725, pointed = 1.05 } -- where an arc's rim has its gaps, by its ends
local FIRST_RIM = 3 -- the fewest pieces a rim is drawn in: the next column or row, and so on

-- Where the places are, in pixels before the scale. side: -1 is left of the character, 1 right.
local ARCS = {
    leftOuter = { side = -1, radius = 150 },
    leftInner = { side = -1, radius = 110 },
    rightOuter = { side = 1, radius = 150 },
    rightInner = { side = 1, radius = 110 },
}
local RING_RADIUS, RING_STEP, RING_Y = 24, 68, -165
local ICON_SIZE = 24 -- at the lower end of an arc
local ICON_RADIUS = 0.935 -- in R: the middle of the fill
local TIME_SIZE = 12 -- the font's
local LEVELS = 4 -- frame levels a count needs for itself

local EXAMPLE_LEFT, EXAMPLE_TIME = 0.65, "12" -- in the preview

---What the names of an arc's art end in.
---@return string
local function Ends()
    return M.db.profile.ends == M.ends.pointed and "-pointed" or ""
end

---The drawing in one column of an arc's sheet, or the piece of it between two heights in R.
---@param parent Frame
---@param shape AddonTrackerShape
---@param column number
---@param layer DrawLayer
---@param color number[]
---@param from number?
---@param to number?
---@return Texture
local function ArcPiece(parent, shape, column, layer, color, from, to)
    from, to = from or -ARC_BOX.half, to or ARC_BOX.half
    local radius, side = shape.radius, shape.side
    local texture = parent:CreateTexture(nil, layer)
    texture:SetTexture(ART .. "tracker-arcs" .. Ends())
    texture:SetVertexColor(color[1], color[2], color[3])
    texture:SetSize((ARC_BOX.right - ARC_BOX.left) * radius, (to - from) * radius)
    texture:SetPoint(
        "CENTER",
        shape.frame,
        "CENTER",
        side * (ARC_BOX.left + ARC_BOX.right) / 2 * radius,
        (from + to) / 2 * radius
    )
    local left, right = column * SHEET.cell / SHEET.width, (column + 1) * SHEET.cell / SHEET.width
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
---@return Texture
local function RingPiece(parent, shape, column, row, layer, color)
    local texture = parent:CreateTexture(nil, layer)
    texture:SetTexture(ART .. "tracker-rings")
    texture:SetVertexColor(color[1], color[2], color[3])
    texture:SetSize(2 * RING_BOX * shape.radius, 2 * RING_BOX * shape.radius)
    texture:SetPoint("CENTER", shape.frame, "CENTER")
    local wide, high = SHEET.cell / SHEET.width, SHEET.cell / SHEET.height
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
local function RimPiece(parent, shape, piece, count, layer, color)
    local index = count - FIRST_RIM
    if not shape.side then
        RingPiece(parent, shape, piece - 1, index + 1, layer, color)
        return
    end
    -- An arc only ever goes up, so each piece has heights of its own.
    local step, rim = 2 * SPAN / count, RIM[M.db.profile.ends]
    local from = piece == 1 and -ARC_BOX.half or rim * math.sin(math.rad(-SPAN + (piece - 1) * step))
    local to = piece == count and ARC_BOX.half or rim * math.sin(math.rad(-SPAN + piece * step))
    ArcPiece(parent, shape, COLUMN.wideBand + 1 + index, layer, color, from, to)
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

---The coloured arc or ring in a slot: running out with the time, or whole for a buff without one.
---@param button AddonAuraButton
---@param parent Frame the button, or the bar in it that waits for a count
---@param shape AddonTrackerShape
---@param buff AddonTrackerBuff
---@param key string the variant's
---@param count number? for a buff with a colour per count
local function Fill(button, parent, shape, buff, key, count)
    local kind = shape.side and "arc" .. Ends() or "ring"
    local painted = M.db.profile.fill == M.fills.texture and MATERIALS .. key .. "-" .. kind
    -- A painting has its own colours, except where the colour tells the count: that one is grey.
    local color = painted and not count and LIT or M:Color(key .. (count or ""))
    ---@param on Frame
    ---@return Texture
    local function Still(on)
        if painted then return PaintedFill(on, shape, painted, color) end
        return Whole(on, shape, COLUMN.fill, "ARTWORK", color)
    end
    if buff.timeless then
        Still(parent)
        return
    end
    local bar = CreateFrame("StatusBar", nil, parent)
    if M.db.profile.style == M.styles.round then
        RoundBar(bar, shape, painted or ART .. "tracker-round-" .. kind, color)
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
    local below, size = box, ICON_SIZE
    if shape.side then
        local radius = ICON_RADIUS * shape.radius
        -- Past the end of the band by half the icon's diagonal, so its corner stays off the arc.
        local angle = math.rad(SPAN + 1) + 0.71 * ICON_SIZE / radius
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
    local text = Skin.Text(button, TIME_SIZE)
    text:SetPoint("TOP", below, "BOTTOM", 0, -2)
    button:SetDurationText(text)
end

---@param list number[]
---@param into table<number, boolean>
local function AddSpells(list, into)
    for _, id in ipairs(list) do
        into[id] = true
    end
end

---The slots of one buff: one per variant with the icon, the time, the arc and the first piece of the rim,
---then one per count from the second on.
---@param shape AddonTrackerShape
---@param buff AddonTrackerBuff
---@param AddSlot fun(key: string, spells: table<number, boolean>, level: number, draw: fun(button: AddonAuraButton))
local function BuffSlots(shape, buff, AddSlot)
    ---@type table<number, boolean>
    local all = {}
    local max = buff.max or 1
    for _, variant in ipairs(buff.variants) do
        ---@type table<number, boolean>
        local spells = {}
        AddSpells(variant.spells, spells)
        AddSpells(variant.spells, all)
        AddSlot(buff.key .. ":" .. variant.key, spells, 1, function(button)
            Fill(button, button, shape, buff, variant.key, buff.steps and 1 or nil)
            IconAndTime(button, shape, buff)
            if max > 1 then RimPiece(button, shape, 1, max, "OVERLAY", LIT) end
        end)
    end
    for count = 2, max do
        AddSlot(buff.key .. ":" .. count, all, count, function(button)
            local gate = CreateFrame("StatusBar", nil, button)
            gate:SetAllPoints(button)
            if buff.steps then Fill(button, gate, shape, buff, buff.key, count) end
            RimPiece(gate, shape, count, max, "OVERLAY", LIT)
            button:SetApplicationBar(gate, { minApplications = count, maxApplications = count })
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
        local band = Whole(frame, shape, buff.max and COLUMN.wideBand or COLUMN.band, "BACKGROUND", Skin.Dark())
        band:SetAlpha(M.db.profile.band)
        local max = buff.max or 0
        for piece = 1, max do
            RimPiece(frame, shape, piece, max, "BORDER", GREY)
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
        BuffSlots(shapes[index], placed.buff, function(key, spells, level, draw)
            container:AddAuraSlot(key, onTarget and "HARMFUL|PLAYER" or "HELPFUL", {
                candidateFilters = { includeSpellIDs = spells },
                ---@param button AddonAuraButton
                initializeFrame = function(button)
                    button:SetAllPoints(container)
                    button:SetFrameLevel(container:GetFrameLevel() + level * LEVELS)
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
        BuffSlots(shapes[index], placed.buff, function(key, _, level, draw)
            if level == 1 and key ~= placed.buff.key .. ":" .. first.key then return end
            local button = CreateFrame("Frame", nil, build) --[[@as AddonAuraButton]]
            for name, method in pairs(Example) do
                button[name] = method
            end
            button.spell = first.spells[1]
            button:SetAllPoints(build)
            button:SetFrameLevel(build:GetFrameLevel() + 2 + level * LEVELS)
            draw(button)
        end)
    end
end

---What the drawing depends on, in one string.
---@return string
local function Signature()
    local profile = M.db.profile
    local parts = { profile.style, profile.fill, profile.ends, tostring(profile.time), tostring(profile.band) }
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
