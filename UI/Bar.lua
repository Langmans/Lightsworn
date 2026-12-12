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
local DARK = 0.4 -- an icon whose square casts nothing, as dark as an unusable one on an action bar

---Shows the handle above the bar while the mouse is on either, out of combat and unless locked.
local function UpdateHandle()
    local bar = Addon.bar
    local over = bar.moving or bar.frame:IsMouseOver() or bar.handle:IsMouseOver()
    bar.handle:SetShown(over and not Addon.db.profile.barLocked and not InCombatLockdown())
end

---The mouse left a part of the bar.
local function OnLeave()
    Addon.CloseTooltip()
    UpdateHandle()
end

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
        UpdateHandle()
    end)
    frame:SetScript("OnLeave", OnLeave)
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

---Whether a class should get a blessing of yours as the greater one, which goes to all of it: not
---what only one player gets, not on a pet, as every warrior would get it too, and not for a class
---smaller than the settings say is worth the symbol.
---@param class string
---@param key string
---@return boolean
local function WantsGreater(class, key)
    local me = Addon.me --[[@as AddonPaladin]]
    if class == Addon.PET or me.assign[class] ~= key then return false end
    return Addon.coverage.byClass[class].count >= Addon.db.profile.greaterFrom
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
    local greater = member and WantsGreater(square.class, square.key) and Addon:CastFor(square.key, member, true)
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
            local color = Addon.STATUS_COLORS[data and data.cells[square.key].status or status.none]
            square.fill:SetColorTexture(color[1], color[2], color[3], color[4])
            local light = square.frame:GetAttribute("spell2") and 1 or DARK
            square.icon:SetVertexColor(light, light, light)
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
            row.frame:SetPoint("TOPLEFT", PAD, -(PAD + (index - 1) * (SQUARE + GAP)))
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
        2 * PAD - GAP + bar.count * (SQUARE + GAP)
    )

    SetCast(bar.bless, "", urgent and urgent.frame:GetAttribute("spell1"), target and target.unit)
    local glow = LibStub("LibButtonGlow-1.0") --[[@as AddonLibButtonGlow]]
    ---@type Button?
    local glowing = urgent and Addon.db.profile.glow and urgent.frame or nil
    if bar.glowing and bar.glowing ~= glowing then glow.HideOverlayGlow(bar.glowing) end
    if glowing and bar.glowing ~= glowing then glow.ShowOverlayGlow(glowing) end
    bar.glowing = glowing
end

---Has the bar put in place again, at once or after combat.
function Addon:BarMoved()
    self.bar.placed = false
    self:UpdateBar()
end

---Puts the bar at its saved place and scale.
---@param bar AddonBar
local function Place(bar)
    local saved = Addon.db.profile.barPlace --[[@as AddonPlace]]
    local point = saved.point or DEFAULT_PLACE.point
    bar.frame:SetScale(Addon.db.profile.barScale)
    bar.frame:ClearAllPoints()
    bar.frame:SetPoint(point, UIParent, point, saved.x or DEFAULT_PLACE.x, saved.y or DEFAULT_PLACE.y)
    bar.placed = true
end

---@return boolean
local function Wanted()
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
    UpdateHandle()
end

---The handle drags the bar.
---@param bar AddonBar
local function UseDragging(bar)
    bar.frame:SetMovable(true)
    bar.handle:RegisterForDrag("LeftButton")
    bar.handle:SetScript("OnDragStart", function()
        if Addon.db.profile.barLocked or InCombatLockdown() then return end
        bar.moving = true
        bar.frame:StartMoving()
    end)
    local function LetGo()
        if not bar.moving then return end
        bar.moving = false
        bar.frame:StopMovingOrSizing()
        local saved = Addon.db.profile.barPlace --[[@as AddonPlace]]
        local point, _, _, x, y = bar.frame:GetPoint(1)
        saved.point, saved.x, saved.y = point, x, y
        Addon:BarMoved()
    end
    bar.handle:SetScript("OnDragStop", LetGo)
    -- Just before combat locks the bar, or it would hang on the mouse.
    Addon:RegisterEvent("PLAYER_REGEN_DISABLED", function()
        LetGo()
        bar.handle:Hide()
    end)
end

function Addon:SetupBar()
    local frame = CreateFrame("Frame", self.Global("Bar"), UIParent, "BackdropTemplate")
    frame:SetFrameStrata("MEDIUM")
    -- With room on the screen for the handle above it.
    frame:SetClampedToScreen(true)
    frame:SetClampRectInsets(0, 0, HANDLE, 0)
    frame:Hide()
    Skin.Panel(frame)
    -- Only to see the mouse come and go: clicks beside the squares go through.
    frame:SetScript("OnEnter", UpdateHandle)
    frame:SetScript("OnLeave", OnLeave)
    frame:SetMouseClickEnabled(false)
    frame:SetMouseMotionEnabled(true)

    local handle = CreateFrame("Button", nil, frame, "BackdropTemplate") --[[@as Button]]
    Skin.Panel(handle)
    handle:SetPoint("BOTTOMLEFT", frame, "TOPLEFT")
    handle:SetPoint("BOTTOMRIGHT", frame, "TOPRIGHT")
    handle:SetHeight(HANDLE)
    handle:Hide()
    handle:SetScript("OnClick", function()
        self:ToggleWindow()
    end)
    handle:SetScript("OnEnter", function()
        self.OpenTooltip(handle, self.NAME)
        self.AddHint(L.BAR_HANDLE)
        GameTooltip:Show()
    end)
    handle:SetScript("OnLeave", OnLeave)

    -- The key's button: shown, or the game would not click it, but without a size.
    local bless = NewCaster(self.Global("Bless"), UIParent, "SecureActionButtonTemplate")
    local header = self.NAME:upper()
    _G["BINDING_HEADER_" .. header] = self.NAME
    _G["BINDING_NAME_CLICK " .. self.Global("Bless") .. ":LeftButton"] = L.BINDING_BLESS

    local bar = { frame = frame, handle = handle, bless = bless, rows = {}, count = 0, placed = false, moving = false } --[[@as AddonBar]]
    self.bar = bar
    UseDragging(bar)
end
