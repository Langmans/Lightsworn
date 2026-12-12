local _, ns = ...

-- The bar: the matrix as small squares that cast. Left-click on a square of yours gives the class its
-- blessing, right-click the one player who needs it most; a key does the most urgent one. The game
-- allows no change to a casting button in combat, so then only colours and texts follow.

---@type Addon
local Addon = ns
local L = Addon.L
local Skin = Addon.Skin
local status = Addon.status
local barModes = Addon.barModes

local SQUARE, GAP, HANDLE, LABEL_WIDTH, PAD = 18, 2, 10, 34, 3
local DEFAULT_PLACE = { point = "CENTER", x = 260, y = -120 }
local MIN_SCALE, MAX_SCALE = 0.5, 2
local UNUSED_ALPHA = 0.35 -- the icon of a blessing nobody gives or has

---A button that casts, on press or release as the game's own setting says.
---@param name string?
---@param parent Frame
---@param template string
---@return Button
local function NewCaster(name, parent, template)
    local button = CreateFrame("Button", name, parent, template) --[[@as Button]]
    button:RegisterForClicks("AnyUp", "AnyDown")
    return button
end

---@param row AddonRowFrame
---@return AddonCellFrame
local function NewSquare(row)
    local frame = NewCaster(nil, row.frame, "SecureActionButtonTemplate,BackdropTemplate")
    frame:SetSize(SQUARE, SQUARE)
    Skin.Box(frame)
    local square = { frame = frame, class = row.class } --[[@as AddonCellFrame]]
    square.icon = Skin.Icon(frame, SQUARE - 2)
    square.icon:SetPoint("CENTER")
    -- The colour lies over the icon.
    square.fill = frame:CreateTexture(nil, "ARTWORK", nil, 1)
    square.fill:SetPoint("TOPLEFT", 1, -1)
    square.fill:SetPoint("BOTTOMRIGHT", -1, 1)
    frame:SetScript("OnEnter", function()
        local data = Addon.coverage.byClass[row.class]
        local mine = data and data.cells[square.key].mine
        Addon:ShowCellTooltip(frame, row.class, square.key, nil, mine and L.BAR_HINT or nil)
    end)
    frame:SetScript("OnLeave", Addon.CloseTooltip)
    return square
end

---@param bar AddonBar
---@return AddonRowFrame
local function NewRow(bar)
    local frame = CreateFrame("Frame", nil, bar.frame)
    frame:SetSize(SQUARE, SQUARE)
    local row = { frame = frame, cells = {} } --[[@as AddonRowFrame]]
    row.icon = frame:CreateTexture(nil, "ARTWORK")
    row.icon:SetAllPoints()
    row.label = Skin.Text(frame)
    return row
end

---Whether a blessing of yours can reach a player now.
---@param member AddonMember
---@param spell string
---@return boolean
local function InReach(member, spell)
    if not member.online or member.dead or not member.visible then return false end
    local inRange = C_Spell.IsSpellInRange(spell, member.unit)
    -- The client may not say; then let the cast find out.
    return not Addon.Readable(inRange) or inRange == true
end

---The player of a class who needs your blessing most: one without it, else the first to run out.
---@param class string
---@param key string
---@return AddonMember?
---@return string? spell the plain blessing at the rank for them
local function Neediest(class, key)
    ---@type AddonMember?, string?, number
    local best, bestSpell, bestExpires = nil, nil, math.huge
    local me = Addon.me --[[@as AddonPaladin]]
    for _, member in ipairs(Addon.members) do
        if member.class == class and Addon.plan.BlessingFor(me, member) == key then
            local spell = Addon:CastFor(key, member)
            if spell and InReach(member, spell) then
                local buffs = Addon.buffs[member.name]
                local has = Addon.Coverage.Has(buffs, key, GetTime())
                local expires = has and buffs[key] or 0
                -- Never runs out: last of all.
                if has and expires == 0 then expires = math.huge end
                if not best or expires < bestExpires then
                    best, bestSpell, bestExpires = member, spell, expires
                end
            end
        end
    end
    return best, bestSpell
end

---What a mouse button casts; nil for nothing.
---@param frame Button
---@param suffix string "1", "2", or "" for any
---@param spell string?
---@param unit string?
local function SetCast(frame, suffix, spell, unit)
    if frame:GetAttribute("spell" .. suffix) == spell and frame:GetAttribute("unit" .. suffix) == unit then return end
    if spell then Addon.Log("cast", ("%s on %s"):format(spell, unit)) end
    frame:SetAttribute("type" .. suffix, spell and "spell" or nil)
    frame:SetAttribute("spell" .. suffix, spell)
    frame:SetAttribute("unit" .. suffix, unit)
end

---Gives a square its casts. Returns who it would bless.
---@param square AddonCellFrame
---@param mine boolean
---@return AddonMember?
local function SetCasts(square, mine)
    ---@type AddonMember?, string?
    local member, plain
    if mine then
        member, plain = Neediest(square.class, square.key)
    end
    -- A greater blessing on a pet is one on every warrior.
    local greater = member and square.class ~= Addon.PET and Addon:CastFor(square.key, member, true)
    local unit = member and member.unit
    SetCast(square.frame, "1", greater or plain, unit)
    SetCast(square.frame, "2", plain, unit)
    return member
end

---Colours the squares and writes the labels of the rows as they were laid out.
---@param bar AddonBar
local function Colour(bar)
    for index = 1, bar.count do
        local row = bar.rows[index]
        -- Gone when the class left during combat.
        local data = Addon.coverage.byClass[row.class]
        for _, square in ipairs(row.cells) do
            local state = data and data.cells[square.key].status or status.none
            local color = Addon.STATUS_COLORS[state]
            square.fill:SetColorTexture(color[1], color[2], color[3], color[4])
            square.icon:SetDesaturated(state == status.none)
            square.icon:SetAlpha(state == status.none and UNUSED_ALPHA or 1)
        end
        local mine = data and Addon.me and data.cells[Addon.me.assign[row.class] or ""]
        row.label:SetText(mine and Addon.CellText(mine) or "")
    end
end

---How many players miss a blessing.
---@param data AddonCell
---@return number
local function Missing(data)
    return data.total - data.have - data.unknown
end

---Lays out the rows and gives the squares their casts. Only out of combat.
---@param bar AddonBar
local function LayOut(bar)
    local columns = Addon.coverage.columns
    ---@type AddonCellFrame?, AddonMember?, number
    local urgent, target, most = nil, nil, 0
    bar.count = #Addon.coverage.rows
    for index, data in ipairs(Addon.coverage.rows) do
        local row = bar.rows[index]
        if not row then
            row = NewRow(bar)
            row.frame:SetPoint("TOPLEFT", PAD, -(PAD + HANDLE + GAP + (index - 1) * (SQUARE + GAP)))
            bar.rows[index] = row
        end
        row.class = data.class
        Addon.SetClassIcon(row.icon, data.class)
        row.label:ClearAllPoints()
        row.label:SetPoint("LEFT", row.frame, "RIGHT", #columns * (SQUARE + GAP) + 4, 0)
        row.frame:Show()
        for column, key in ipairs(columns) do
            local square = row.cells[column]
            if not square then
                square = NewSquare(row)
                square.frame:SetPoint("LEFT", row.frame, "RIGHT", GAP + (column - 1) * (SQUARE + GAP), 0)
                row.cells[column] = square
            end
            square.class, square.key = data.class, key
            square.icon:SetTexture(Addon.GiftIcon(Addon.blessingDefs[key]))
            local cell = data.cells[key]
            local member = SetCasts(square, cell.mine)
            Skin.Border(square.frame, cell.mine)
            square.frame:Show()
            if member and Missing(cell) > most then
                urgent, target, most = square, member, Missing(cell)
            end
        end
        for column = #columns + 1, #row.cells do
            row.cells[column].frame:Hide()
        end
    end
    for index = bar.count + 1, #bar.rows do
        bar.rows[index].frame:Hide()
    end
    bar.frame:SetSize(
        2 * PAD + SQUARE + #columns * (SQUARE + GAP) + 4 + LABEL_WIDTH,
        2 * PAD + HANDLE + bar.count * (SQUARE + GAP)
    )

    SetCast(bar.bless, "", urgent and urgent.frame:GetAttribute("spell1"), target and target.unit)
    local glow = LibStub("LibButtonGlow-1.0") --[[@as AddonLibButtonGlow]]
    ---@type Button?
    local glowing = urgent and Addon.db.profile.glow and urgent.frame or nil
    if bar.glowing and bar.glowing ~= glowing then glow.HideOverlayGlow(bar.glowing) end
    if glowing and bar.glowing ~= glowing then glow.ShowOverlayGlow(glowing) end
    bar.glowing = glowing
end

---Where the bar is in an Edit Mode layout, made when missing; "" for the one place on Era.
---@param layout string
---@return AddonPlace
function Addon:BarPlace(layout)
    local layouts = self.db.profile.layouts --[[@as table<string, AddonPlace>]]
    layouts[layout] = layouts[layout] or {}
    return layouts[layout]
end

---Has the bar put in place again, at once or after combat.
function Addon:BarMoved()
    self.bar.placed = false
    self:UpdateBar()
end

---Puts the bar where its layout has it.
---@param bar AddonBar
local function Place(bar)
    local saved = Addon:BarPlace(bar.layout)
    local point = saved.point or DEFAULT_PLACE.point
    bar.frame:SetScale(saved.scale or 1)
    bar.frame:ClearAllPoints()
    bar.frame:SetPoint(point, UIParent, point, saved.x or DEFAULT_PLACE.x, saved.y or DEFAULT_PLACE.y)
    bar.placed = true
end

---@return boolean
local function Wanted()
    if Addon.bar.editing then return true end
    local mode = Addon.db.profile.bar
    if mode == barModes.never or not Addon.me then return false end
    return mode == barModes.always or IsInGroup()
end

function Addon:UpdateBar()
    local bar = self.bar
    if not InCombatLockdown() then
        if not bar.placed then Place(bar) end
        LayOut(bar)
        bar.frame:SetShown(Wanted())
    end
    Colour(bar)
end

---@param layout string
---@param point string
---@param x number
---@param y number
local function SavePlace(layout, point, x, y)
    local saved = Addon:BarPlace(layout)
    saved.point, saved.x, saved.y = point, x, y
    Addon:BarMoved()
end

---Forever: Blizzard's Edit Mode moves and scales the bar too, and each layout has its own place.
---@param bar AddonBar
---@param edit LibEditMode
local function UseEditMode(bar, edit)
    ---@param _ Frame the bar's
    ---@param layout string
    ---@param point string
    ---@param x number
    ---@param y number
    local function OnMoved(_, layout, point, x, y)
        SavePlace(layout, point, x, y)
    end
    edit:AddFrame(bar.frame, OnMoved, DEFAULT_PLACE, Addon.NAME)
    edit:AddFrameSettings(bar.frame, {
        {
            kind = edit.SettingType.Slider,
            name = L.BAR_SCALE,
            default = 1,
            minValue = MIN_SCALE,
            maxValue = MAX_SCALE,
            valueStep = 0.05,
            ---@param layout string
            ---@return number
            get = function(layout)
                return Addon:BarPlace(layout).scale or 1
            end,
            ---@param layout string
            ---@param value number
            set = function(layout, value)
                Addon:BarPlace(layout).scale = value
                Addon:BarMoved()
            end,
        },
    })
    ---@param layout string?
    edit:RegisterCallback("layout", function(layout)
        bar.layout = layout or ""
        Addon:BarMoved()
    end)
    edit:RegisterCallback("enter", function()
        bar.editing = true
        Addon:UpdateBar()
    end)
    edit:RegisterCallback("exit", function()
        bar.editing = false
        Addon:UpdateBar()
    end)
end

---The handle drags the bar.
---@param bar AddonBar
local function UseDragging(bar)
    bar.handle:RegisterForDrag("LeftButton")
    local moving = false
    bar.handle:SetScript("OnDragStart", function()
        if Addon.db.profile.barLocked or InCombatLockdown() then return end
        moving = true
        -- Each time: LibEditMode leaves the frame fixed when Edit Mode closes.
        bar.frame:SetMovable(true)
        bar.frame:StartMoving()
    end)
    local function LetGo()
        if not moving then return end
        moving = false
        bar.frame:StopMovingOrSizing()
        local point, _, _, x, y = bar.frame:GetPoint(1)
        SavePlace(bar.layout, point, x, y)
    end
    bar.handle:SetScript("OnDragStop", LetGo)
    -- Just before combat locks the bar, or it would hang on the mouse.
    Addon:RegisterEvent("PLAYER_REGEN_DISABLED", LetGo)
end

function Addon:SetupBar()
    local frame = CreateFrame("Frame", self.Global("Bar"), UIParent, "BackdropTemplate")
    frame:SetFrameStrata("MEDIUM")
    frame:SetClampedToScreen(true)
    frame:Hide()
    Skin.Panel(frame)

    local handle = CreateFrame("Button", nil, frame, "BackdropTemplate") --[[@as Button]]
    Skin.Box(handle)
    handle:SetPoint("TOPLEFT", PAD, -PAD)
    handle:SetPoint("TOPRIGHT", -PAD, -PAD)
    handle:SetHeight(HANDLE)
    handle:SetScript("OnClick", function()
        self:ToggleWindow()
    end)
    handle:SetScript("OnEnter", function()
        self.OpenTooltip(handle, self.NAME)
        self.AddHint(L.BAR_HANDLE)
        GameTooltip:Show()
    end)
    handle:SetScript("OnLeave", self.CloseTooltip)

    -- The key's button: shown, or the game would not click it, but without a size.
    local bless = NewCaster(self.Global("Bless"), UIParent, "SecureActionButtonTemplate")
    local header = self.NAME:upper()
    _G["BINDING_HEADER_" .. header] = self.NAME
    _G["BINDING_NAME_CLICK " .. self.Global("Bless") .. ":LeftButton"] = L.BINDING_BLESS

    local bar = { frame = frame, handle = handle, bless = bless, rows = {}, count = 0, layout = "", placed = false } --[[@as AddonBar]]
    self.bar = bar
    local edit = LibStub("LibEditMode", true) --[[@as LibEditMode?]]
    if edit then UseEditMode(bar, edit) end
    UseDragging(bar)
end
