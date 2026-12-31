local _, ns = ...

-- The window: a chip per paladin with the aura and the seal they hold, then the matrix, a row per class (folding
-- out to its players) and a column per blessing, then what other classes give and the buttons. Nothing
-- in it casts, so it works in combat too.

---@type Addon
local Addon = ns
local L = Addon.L
local Skin = Addon.Skin

local PAD, GAP, TITLE = 8, 2, 24
local BUTTON_WIDTH, BUTTON_HEIGHT = 75, 22 -- six of them fit under Forever's three columns
local CHIP_WIDTH, CHIP_HEIGHT, ICON = 148, 30, 24
local LABEL_WIDTH, CELL_WIDTH, ROW_HEIGHT, HEADER_HEIGHT = 130, 112, 22, 22
local TOGGLE = 12 -- the plus or minus of a class
local LOCKED_ALPHA = 0.5

---The classes folded out to their players.
---@type table<string, boolean>
local expanded = {}
-- The paladin being dragged.
---@type string?
local dragged

---@param class string
---@param key string
---@param member AddonMember?
---@return string
local function CellTitle(class, key, member)
    if member then return L.PLAYER_TITLE:format(Addon.BlessingName(key), member.name) end
    return L.CELL_TITLE:format(Addon.BlessingName(key), Addon.ClassName(class))
end

---Takes away a player's own blessing in a cell, from every paladin you may change.
---@param member AddonMember
---@param key string
local function ClearOverrides(member, key)
    for _, name in ipairs(Addon:PaladinsFor(key)) do
        if Addon.plan.paladins[name].overrides[member.name] == key then Addon:SetOverride(name, member, nil) end
    end
end

---Whether a paladin can be picked for a cell: a single player's only with that option.
---@param cell AddonCellFrame
---@return boolean
local function CanGive(cell)
    return not cell.member or Addon.AutoAssign.wishes.single == true
end

---Gives a cell to a paladin.
---@param cell AddonCellFrame
---@param name string
local function Give(cell, name)
    if not CanGive(cell) then return end
    if cell.member then
        Addon:SetOverride(name, cell.member, cell.key)
    else
        Addon:SetBlessing(name, cell.class, cell.key)
    end
end

---@param cell AddonCellFrame
local function Clear(cell)
    if cell.member then
        ClearOverrides(cell.member, cell.key)
    else
        Addon:ClearCell(cell.class, cell.key)
    end
end

---What a player always gets.
---@param row AddonRowFrame
---@param member AddonMember
local function OpenWishMenu(row, member)
    local name, wishes = member.name, Addon.AutoAssign.wishes
    if not wishes.single then return end
    MenuUtil.CreateContextMenu(row.frame, function(_, root)
        root:CreateTitle(L.WISH_TITLE:format(name))
        for _, key in ipairs(Addon.BLESSING_ORDER) do
            root:CreateRadio(Addon.BlessingName(key), function()
                return wishes.players[name] == key
            end, function()
                Addon:SetWish(name, key)
            end)
        end
        root:CreateRadio(L.WISH_NONE, function()
            return wishes.players[name] == nil
        end, function()
            Addon:SetWish(name, nil)
        end)
    end)
end

---The paladins who can fill a cell, and nobody.
---@param cell AddonCellFrame
local function OpenCellMenu(cell)
    if not CanGive(cell) then return end
    local class, key, member = cell.class, cell.key, cell.member
    MenuUtil.CreateContextMenu(cell.frame, function(_, root)
        root:CreateTitle(CellTitle(class, key, member))
        for _, name in ipairs(Addon:PaladinsFor(key)) do
            local paladin = Addon.plan.paladins[name]
            root:CreateRadio(name, function()
                if member then return Addon.plan.BlessingFor(paladin, member) == key end
                return paladin.assign[class] == key
            end, function()
                Give(cell, name)
            end)
        end
        root:CreateRadio(member and L.OVERRIDE_CLEAR or L.NONE, function()
            return not member and #Addon.coverage.byClass[class].cells[key].paladins == 0
        end, function()
            Clear(cell)
        end)
    end)
end

---A coloured box with a text at either side.
---@param parent Frame
---@return AddonBox
local function NewBox(parent)
    local frame = CreateFrame("Button", nil, parent, "BackdropTemplate") --[[@as Button]]
    frame:SetSize(CELL_WIDTH, ROW_HEIGHT)
    Skin.Box(frame)
    local cell = { frame = frame } --[[@as AddonBox]]
    cell.fill = frame:CreateTexture(nil, "BORDER")
    cell.fill:SetPoint("TOPLEFT", 1, -1)
    cell.fill:SetPoint("BOTTOMRIGHT", -1, 1)
    cell.who, cell.count = Skin.Text(frame), Skin.Text(frame)
    cell.who:SetPoint("LEFT", 5, 0)
    cell.count:SetPoint("RIGHT", -5, 0)
    frame:SetScript("OnLeave", Addon.CloseTooltip)
    return cell
end

---A cell; what it shows comes with each update.
---@param parent Frame
---@return AddonCellFrame
local function NewCell(parent)
    local cell = NewBox(parent) --[[@as AddonCellFrame]]
    local frame = cell.frame
    -- A player in the row gets something else than their class.
    cell.corner = frame:CreateTexture(nil, "OVERLAY")
    cell.corner:SetSize(5, 5)
    cell.corner:SetPoint("TOPRIGHT", -1, -1)
    cell.corner:SetColorTexture(0.3, 0.7, 1, 1)

    frame:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    ---@param _ Button
    ---@param button string
    frame:SetScript("OnClick", function(_, button)
        if button == "RightButton" then
            Clear(cell)
        else
            OpenCellMenu(cell)
        end
    end)
    frame:EnableMouseWheel(true)
    ---@param _ Button
    ---@param delta number
    frame:SetScript("OnMouseWheel", function(_, delta)
        if not cell.member then Addon:CycleBlessing(cell.class, cell.key, -delta) end
    end)
    frame:SetScript("OnEnter", function()
        local hint = not CanGive(cell) and L.SINGLE_OFF or cell.member and L.PLAYER_HINT or L.CELL_HINT
        Addon:ShowCellTooltip(frame, cell.class, cell.key, cell.member, hint)
    end)
    return cell
end

---A row, for a class or one of its players.
---@param window AddonWindow
---@return AddonRowFrame
local function NewRow(window)
    local frame = CreateFrame("Button", nil, window.frame) --[[@as Button]]
    frame:SetSize(LABEL_WIDTH, ROW_HEIGHT)
    local row = { frame = frame, cells = {} } --[[@as AddonRowFrame]]
    row.toggle = frame:CreateTexture(nil, "ARTWORK")
    row.toggle:SetSize(TOGGLE, TOGGLE)
    row.toggle:SetPoint("LEFT", 2, 0)
    row.icon = frame:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(ROW_HEIGHT - 4, ROW_HEIGHT - 4)
    row.icon:SetPoint("LEFT", TOGGLE + 6, 0)
    row.label = Skin.Text(frame)
    row.label:SetPoint("LEFT", TOGGLE + ROW_HEIGHT + 6, 0)
    row.label:SetPoint("RIGHT", -2, 0)
    row.label:SetJustifyH("LEFT")
    frame:SetScript("OnClick", function()
        if row.member then
            OpenWishMenu(row, row.member)
            return
        end
        expanded[row.class] = not expanded[row.class]
        Addon:UpdateMatrix()
        Addon.tour:Did(Addon.tourSteps.class)
    end)
    frame:SetScript("OnEnter", function()
        Addon.OpenTooltip(frame, row.label:GetText() or "")
        local single = Addon.AutoAssign.wishes.single
        Addon.AddHint(not row.member and L.CLASS_HINT or single and L.WISH_HINT or L.SINGLE_OFF)
        GameTooltip:Show()
    end)
    frame:SetScript("OnLeave", Addon.CloseTooltip)
    return row
end

---Fills a cell for a class or one player.
---@param cell AddonCellFrame
---@param class string
---@param key string
---@param member AddonMember?
local function FillCell(cell, class, key, member)
    cell.class, cell.key, cell.member = class, key, member
    ---@type string?, string, string, boolean
    local who, count, state, corner
    local others = ""
    if member then
        who = Addon.Giver(member, key)
        local status, expires = Addon.MemberStatus(member, key, who)
        state, count, corner = status, expires and Addon.TimeLeft(expires) or "", false
    else
        local data = Addon.coverage.byClass[class].cells[key]
        who, count = data.paladins[1] or data.giver, Addon.CellText(data)
        state, corner = data.status, data.exceptions > 0
        -- One is enough; more of them is a waste to see.
        if #data.paladins > 1 then others = " +" .. #data.paladins - 1 end
    end
    local color = Addon.STATUS_COLORS[state]
    cell.fill:SetColorTexture(color[1], color[2], color[3], color[4])
    cell.who:SetText(who and Addon.ShortName(who) .. others or "")
    if who then
        local name = Addon.PaladinColor(who)
        cell.who:SetTextColor(name[1], name[2], name[3])
    end
    cell.count:SetText(count)
    cell.corner:SetShown(corner)
    -- While dragging a paladin: where they can go.
    Skin.Border(cell.frame, dragged ~= nil and CanGive(cell) and Addon.plan.paladins[dragged].known[key] ~= nil)
end

---Fills the next row, made when there is none yet.
---@param window AddonWindow
---@param index number
---@param y number
---@param class string
---@param member AddonMember?
local function FillRow(window, index, y, class, member)
    local row = window.rows[index]
    if not row then
        row = NewRow(window)
        window.rows[index] = row
    end
    row.class, row.member = class, member
    row.frame:ClearAllPoints()
    row.frame:SetPoint("TOPLEFT", PAD, y)
    row.frame:Show()
    local wish = member and Addon.AutoAssign.wishes.players[member.name]
    row.icon:SetShown(not member or wish ~= nil)
    row.toggle:SetShown(not member)
    if member then
        row.label:SetText("  " .. member.name)
        if wish then
            row.icon:SetTexture(Addon.GiftIcon(Addon.blessingDefs[wish]))
            Skin.Crop(row.icon)
        end
    else
        Skin.Toggle(row.toggle, expanded[class] == true)
        Addon.SetClassIcon(row.icon, class)
        row.label:SetText(L.CLASS_ROW:format(Addon.ClassName(class), Addon.coverage.byClass[class].count))
    end
    local columns = Addon.coverage.columns
    for column, key in ipairs(columns) do
        local cell = row.cells[column]
        if not cell then
            cell = NewCell(row.frame)
            cell.frame:SetPoint("LEFT", row.frame, "RIGHT", (column - 1) * (CELL_WIDTH + GAP), 0)
            row.cells[column] = cell
        end
        FillCell(cell, class, key, member)
        cell.frame:Show()
    end
    for column = #columns + 1, #row.cells do
        row.cells[column].frame:Hide()
    end
end

---A menu of what a paladin knows of `order`, and none.
---@param chip AddonChip
---@param order string[]
---@param known table<string, AddonKnown>
---@param Label fun(key: string): string
---@param Get fun(): string?
---@param Set fun(key: string?)
local function OpenChoice(chip, order, known, Label, Get, Set)
    MenuUtil.CreateContextMenu(chip.frame, function(_, root)
        root:CreateTitle(chip.name)
        if not Addon:CanEdit(chip.name) then return end
        for _, key in ipairs(order) do
            if known[key] then
                root:CreateRadio(Label(key), function()
                    return Get() == key
                end, function()
                    Set(key)
                end)
            end
        end
        root:CreateRadio(L.NONE, function()
            return Get() == nil
        end, function()
            Set(nil)
        end)
    end)
end

---@param key string
---@return string
local function AuraLabel(key)
    return Addon.WithIcon(Addon.GiftIcon(Addon.auraDefs[key]), Addon.AuraName(key))
end

---@param key string
---@return string
local function SealLabel(key)
    return Addon.WithIcon(Addon.GiftIcon(Addon.sealDefs[key]), Addon.SealName(key))
end

---The auras a paladin knows, and none.
---@param chip AddonChip
local function OpenAuraMenu(chip)
    local name = chip.name
    local paladin = Addon.plan.paladins[name]
    OpenChoice(chip, Addon.AURA_ORDER, paladin.auras, AuraLabel, function()
        return paladin.aura
    end, function(key)
        Addon:SetAura(name, key)
    end)
end

---The Judgements a paladin can keep on the boss, and none.
---@param chip AddonChip
local function OpenSealMenu(chip)
    local name = chip.name
    local paladin = Addon.plan.paladins[name]
    OpenChoice(chip, Addon.SEAL_ORDER, paladin.seals, SealLabel, function()
        return paladin.seal
    end, function(key)
        Addon:SetSeal(name, key)
    end)
end

---A tooltip line for a spell a paladin knows.
---@param gift AddonGift
---@param label string
---@param spell AddonKnown
local function AddSpell(gift, label, spell)
    label = Addon.WithIcon(Addon.GiftIcon(gift), label)
    GameTooltip:AddDoubleLine(label, Addon.RankText(spell), 1, 1, 1, 0.8, 0.8, 0.8)
end

---What a paladin can do, and why you can't change them.
---@param chip AddonChip
local function ShowChipTooltip(chip)
    local paladin = Addon.plan.paladins[chip.name]
    Addon.OpenTooltip(chip.frame, chip.name)
    for _, key in ipairs(Addon.BLESSING_ORDER) do
        local spell = paladin.known[key]
        if spell then AddSpell(Addon.blessingDefs[key], Addon.BlessingName(key), spell) end
    end
    for _, key in ipairs(Addon.AURA_ORDER) do
        local spell = paladin.auras[key]
        if spell then AddSpell(Addon.auraDefs[key], Addon.AuraName(key), spell) end
    end
    if paladin.heard then
        local icon = C_Item.GetItemIconByID(Addon.SYMBOL_OF_KINGS)
        GameTooltip:AddLine(Addon.WithIcon(icon, L.SYMBOLS:format(paladin.symbols)), 1, 1, 1)
    else
        GameTooltip:AddLine(L.NO_ADDON_DESC, 1, 1, 1, true)
    end
    if Addon:FollowsOwnPlan(chip.name) then GameTooltip:AddLine(L.OWN_PLAN_DESC, 1, 0.4, 0.3, true) end
    if chip.conflict:IsShown() then GameTooltip:AddLine(L.AURA_CONFLICT, 1, 0.4, 0.3, true) end
    Addon.AddHint(Addon:CanEdit(chip.name) and L.PALADIN_HINT or L.PALADIN_LOCKED)
    GameTooltip:Show()
end

---Which Judgement a paladin keeps on the boss.
---@param chip AddonChip
local function ShowSealTooltip(chip)
    local paladin = Addon.plan.paladins[chip.name]
    Addon.OpenTooltip(chip.seal.frame, chip.name)
    GameTooltip:AddLine(paladin.seal and Addon.SealTask(paladin.seal) or L.SEAL_NONE, 1, 1, 1)
    if chip.seal.conflict:IsShown() then GameTooltip:AddLine(L.SEAL_CONFLICT, 1, 0.4, 0.3, true) end
    if paladin.seal and not paladin.sealsHeard and chip.name ~= Addon.player then
        GameTooltip:AddLine(L.SEAL_UNSEEN, 0.8, 0.8, 0.8, true)
    end
    Addon.AddHint(Addon:CanEdit(chip.name) and L.SEAL_HINT or L.PALADIN_LOCKED)
    GameTooltip:Show()
end

---The red over an icon: another paladin holds the same.
---@param frame Frame
---@param icon Texture
---@return Texture
local function NewConflict(frame, icon)
    local conflict = frame:CreateTexture(nil, "OVERLAY")
    conflict:SetAllPoints(icon)
    conflict:SetColorTexture(0.9, 0.1, 0.1, 0.45)
    return conflict
end

---The seal at the end of a chip, with clicks of its own.
---@param chip AddonChip
---@return AddonChipSeal
local function NewSeal(chip)
    local frame = CreateFrame("Button", nil, chip.frame) --[[@as Button]]
    frame:SetSize(ICON, ICON)
    frame:SetPoint("RIGHT", -3, 0)
    -- Also seen while there is none: here one can be given.
    local empty = frame:CreateTexture(nil, "BACKGROUND")
    empty:SetAllPoints(frame)
    empty:SetColorTexture(1, 1, 1, 0.06)
    local seal = { frame = frame, icon = Skin.Icon(frame, ICON) } --[[@as AddonChipSeal]]
    seal.icon:SetPoint("CENTER")
    seal.conflict = NewConflict(frame, seal.icon)
    frame:SetScript("OnClick", function()
        OpenSealMenu(chip)
    end)
    frame:EnableMouseWheel(true)
    ---@param _ Button
    ---@param delta number
    frame:SetScript("OnMouseWheel", function(_, delta)
        Addon:CycleSeal(chip.name, -delta)
    end)
    frame:SetScript("OnEnter", function()
        ShowSealTooltip(chip)
    end)
    frame:SetScript("OnLeave", Addon.CloseTooltip)
    return seal
end

---Gives the cell under the mouse to the dragged paladin.
---@param name string
local function Drop(name)
    for _, row in ipairs(Addon.window.rows) do
        for _, cell in ipairs(row.cells) do
            if cell.frame:IsVisible() and cell.frame:IsMouseOver() then
                Give(cell, name)
                return
            end
        end
    end
end

---The name that follows the mouse while a paladin is dragged.
---@return AddonGhost
local function NewGhost()
    local frame = CreateFrame("Frame", nil, UIParent)
    frame:SetFrameStrata("TOOLTIP")
    frame:SetSize(CHIP_WIDTH, ROW_HEIGHT)
    local label = Skin.Text(frame, 13)
    label:SetPoint("CENTER")
    frame:SetScript("OnUpdate", function()
        local x, y = GetCursorPosition()
        local scale = frame:GetEffectiveScale()
        frame:ClearAllPoints()
        frame:SetPoint("BOTTOM", UIParent, "BOTTOMLEFT", x / scale, y / scale + 4)
    end)
    frame:Hide()
    return { frame = frame, label = label }
end

---@param window AddonWindow
---@return AddonChip
local function NewChip(window)
    local frame = CreateFrame("Button", nil, window.frame, "BackdropTemplate") --[[@as Button]]
    frame:SetSize(CHIP_WIDTH, CHIP_HEIGHT)
    Skin.Box(frame)
    local chip = { frame = frame, icon = Skin.Icon(frame, ICON) } --[[@as AddonChip]]
    chip.icon:SetPoint("LEFT", 3, 0)
    -- Red over the aura: another paladin in reach holds the same one.
    chip.conflict = NewConflict(frame, chip.icon)
    chip.seal = NewSeal(chip)
    chip.label, chip.talents = Skin.Text(frame, 12), Skin.Text(frame, 9)
    chip.talents:SetPoint("BOTTOMLEFT", ICON + 8, 4)
    chip.talents:SetPoint("RIGHT", chip.seal.frame, "LEFT", -2, 0)
    chip.talents:SetJustifyH("LEFT")

    frame:SetScript("OnClick", function()
        OpenAuraMenu(chip)
    end)
    frame:EnableMouseWheel(true)
    ---@param _ Button
    ---@param delta number
    frame:SetScript("OnMouseWheel", function(_, delta)
        Addon:CycleAura(chip.name, -delta)
    end)
    frame:SetScript("OnEnter", function()
        ShowChipTooltip(chip)
    end)
    frame:SetScript("OnLeave", Addon.CloseTooltip)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function()
        if not Addon:CanEdit(chip.name) then return end
        dragged = chip.name
        window.ghost.label:SetText(chip.name)
        window.ghost.frame:Show()
        Addon:UpdateMatrix()
    end)
    frame:SetScript("OnDragStop", function()
        local name = dragged
        dragged = nil
        window.ghost.frame:Hide()
        if name then Drop(name) end
        Addon:UpdateMatrix()
    end)
    return chip
end

-- The improved blessings of one chip, or that the paladin has no addon.
---@type string[]
local talents = {}

---@param window AddonWindow
---@param index number
---@param name string
---@param perLine number
local function FillChip(window, index, name, perLine)
    local chip = window.chips[index]
    if not chip then
        chip = NewChip(window)
        window.chips[index] = chip
    end
    local paladin = Addon.plan.paladins[name]
    local color = Addon.PaladinColor(name)
    chip.name = name
    chip.frame:ClearAllPoints()
    local x = PAD + (index - 1) % perLine * (CHIP_WIDTH + GAP)
    chip.frame:SetPoint("TOPLEFT", x, -(TITLE + math.floor((index - 1) / perLine) * (CHIP_HEIGHT + GAP)))
    chip.frame:SetAlpha(Addon:CanEdit(name) and 1 or LOCKED_ALPHA)
    chip.label:SetText(Addon.ShortName(name))
    chip.label:SetTextColor(color[1], color[2], color[3])
    chip.icon:SetTexture(paladin.aura and Addon.GiftIcon(Addon.auraDefs[paladin.aura]) or nil)
    chip.conflict:SetShown(Addon.Coverage.AuraConflict(Addon.plan, name, Addon.GroupOf))
    local seals = Addon.db.profile.seals --[[@as boolean]]
    chip.seal.frame:SetShown(seals)
    chip.seal.frame:SetWidth(seals and ICON or 1) -- its room is for the talents
    chip.seal.icon:SetTexture(paladin.seal and Addon.GiftIcon(Addon.sealDefs[paladin.seal]) or nil)
    chip.seal.conflict:SetShown(Addon.Coverage.SealConflict(Addon.plan, name))
    wipe(talents)
    if Addon:FollowsOwnPlan(name) then
        talents[1] = L.OWN_PLAN
    elseif not paladin.heard then
        talents[1] = L.NO_ADDON
    end
    for _, key in ipairs(Addon.BLESSING_ORDER) do
        local spell = paladin.known[key]
        if spell and spell.talent > 0 then
            talents[#talents + 1] = ("%s +%d"):format(Addon.BlessingName(key), spell.talent)
        end
    end
    chip.talents:SetText(table.concat(talents, "  "))
    -- In the middle when there is nothing under it.
    chip.label:ClearAllPoints()
    chip.label:SetPoint("TOPLEFT", chip.frame, "TOPLEFT", ICON + 8, #talents > 0 and -4 or -9)
    chip.frame:Show()
end

---Puts the columns' icons and names above the rows.
---@param window AddonWindow
---@param y number
local function FillHeaders(window, y)
    local columns = Addon.coverage.columns
    for column, key in ipairs(columns) do
        local header = window.headers[column]
        if not header then
            local frame = CreateFrame("Frame", nil, window.frame)
            frame:SetSize(CELL_WIDTH, HEADER_HEIGHT)
            header = { frame = frame, icon = Skin.Icon(frame, HEADER_HEIGHT - 4), label = Skin.Text(frame) }
            header.icon:SetPoint("LEFT", 2, 0)
            header.label:SetPoint("LEFT", HEADER_HEIGHT + 2, 0)
            window.headers[column] = header
        end
        header.frame:ClearAllPoints()
        header.frame:SetPoint("TOPLEFT", PAD + LABEL_WIDTH + (column - 1) * (CELL_WIDTH + GAP), y)
        header.icon:SetTexture(Addon.GiftIcon(Addon.blessingDefs[key]))
        header.label:SetText(Addon.BlessingName(key))
        header.frame:Show()
    end
    for column = #columns + 1, #window.headers do
        window.headers[column].frame:Hide()
    end
end

---Hides what is left over from a larger group.
---@param list AddonRowFrame[]|AddonChip[]|AddonOtherFrame[]
---@param from number
local function HideFrom(list, from)
    for index = from, #list do
        list[index].frame:Hide()
    end
end

-- Who has nothing at all, while a tooltip is made.
---@type string[]
local without = {}

---How many have which boss mod, of how many it isn't known, and what missing a boss mod means.
---@param gap AddonGap
local function AddTold(gap)
    for _, mod in ipairs(Addon.BOSS_MOD_ORDER) do
        if gap.mods[mod] then GameTooltip:AddDoubleLine(mod, tostring(gap.mods[mod]), 1, 1, 1, 0.8, 0.8, 0.8) end
    end
    if gap.unknown > 0 then GameTooltip:AddDoubleLine(L.GAP_UNKNOWN, tostring(gap.unknown), 1, 1, 1, 0.8, 0.8, 0.8) end
    if gap.key == "bossMod" and #gap.missing > 0 then Addon.AddHint(L.BOSS_MOD_NONE) end
end

---Who misses what another class gives, or a flask or food; with what they have instead, and what yours is.
---@param frame Frame
---@param gap AddonGap
function Addon:ShowGapTooltip(frame, gap)
    self.OpenTooltip(frame, self.OtherName(gap.key))
    wipe(without)
    for index, name in ipairs(gap.missing) do
        if not gap.instead[index] then without[#without + 1] = name end
    end
    if #without > 0 then
        GameTooltip:AddLine(table.concat(without, ", "), 1, 1, 1, true)
    elseif gap.status == self.status.good and gap.unknown == 0 then
        GameTooltip:AddLine(L.GAP_NONE, 1, 1, 1, true)
    end
    for index, name in ipairs(gap.missing) do
        local instead = gap.instead[index]
        if instead then GameTooltip:AddDoubleLine(name, instead, 1, 1, 1, 0.8, 0.8, 0.8) end
    end
    if gap.yours then GameTooltip:AddDoubleLine(L.GAP_YOURS, gap.yours, 1, 1, 1, 0.8, 0.8, 0.8) end
    AddTold(gap)
    if self:CanTellGap(gap) then
        self.AddHint(gap.giver and L.GAP_HINT:format(self.ShortName(gap.giver)) or L.GAP_HINT_GROUP)
    end
    GameTooltip:Show()
end

---A box for what another class gives.
---@param window AddonWindow
---@param index number
---@return AddonOtherFrame
local function NewOther(window, index)
    local box = NewBox(window.frame) --[[@as AddonOtherFrame]]
    box.icon = Skin.Icon(box.frame, ROW_HEIGHT - 4)
    box.icon:SetPoint("LEFT", 2, 0)
    box.who:SetPoint("LEFT", ROW_HEIGHT + 2, 0)
    box.frame:SetScript("OnClick", function()
        Addon:TellGap(box.gap)
    end)
    box.frame:SetScript("OnEnter", function()
        Addon:ShowGapTooltip(box.frame, box.gap)
    end)
    window.others[index] = box
    return box
end

---Puts what isn't a blessing under the rows, as many on a line as there are columns.
---@param window AddonWindow
---@param y number
---@param perLine number
---@return number y under it
local function FillOthers(window, y, perLine)
    local gaps = Addon:Gaps()
    window.othersLabel:SetShown(#gaps > 0)
    HideFrom(window.others, #gaps + 1)
    if #gaps == 0 then return y end
    y = y - PAD
    window.othersLabel:SetPoint("TOPLEFT", PAD + 2, y - 5)
    for index, gap in ipairs(gaps) do
        local box = window.others[index] or NewOther(window, index)
        local color = Addon.STATUS_COLORS[gap.status]
        box.key, box.gap = gap.key, gap
        box.frame:ClearAllPoints()
        local column = (index - 1) % perLine
        if column == 0 and index > 1 then y = y - ROW_HEIGHT - GAP end
        box.frame:SetPoint("TOPLEFT", PAD + LABEL_WIDTH + column * (CELL_WIDTH + GAP), y)
        box.icon:SetTexture(Addon.GiftIcon(Addon.otherDefs[gap.key]))
        box.who:SetText(Addon.OtherLabel(gap.key))
        box.count:SetText(Addon.CellText(gap))
        box.fill:SetColorTexture(color[1], color[2], color[3], color[4])
        box.frame:Show()
    end
    return y - ROW_HEIGHT - GAP
end

-- The buttons for the blessings; the others at the bottom show when there is something to say.
local BLESSING_BUTTONS = { "auto", "clear", "setups" }

---Puts the parts for the blessings in the window, or leaves it to the rest of what the group misses.
---@param window AddonWindow
---@param on boolean
local function ShowBlessings(window, on)
    if window.blesses == on then return end
    window.blesses = on
    local buttons = window.buttons
    for _, key in ipairs(BLESSING_BUTTONS) do
        buttons[key]:SetShown(on)
    end
    buttons.options:ClearAllPoints()
    if on then
        buttons.options:SetPoint("LEFT", buttons.setups, "RIGHT", 4, 0)
        return
    end
    buttons.options:SetPoint("BOTTOMLEFT", PAD, PAD)
    buttons.chat:Hide()
    buttons.whisper:Hide()
    window.empty:Hide()
    HideFrom(window.chips, 1)
    HideFrom(window.rows, 1)
    for _, header in ipairs(window.headers) do
        header.frame:Hide()
    end
end

---Redraws the window when it is open.
function Addon:UpdateMatrix()
    local window = self.window
    if not window.frame:IsShown() then return end
    local columns, names = self.coverage.columns, self.plan:Names()
    local width = 2 * PAD + LABEL_WIDTH + #columns * (CELL_WIDTH + GAP)
    local blesses = self:Blesses() == true
    ShowBlessings(window, blesses)
    if not blesses then
        window.frame:SetSize(width, -FillOthers(window, -TITLE, #columns) + 2 * PAD + BUTTON_HEIGHT)
        return
    end
    local perLine = math.floor((width - 2 * PAD) / (CHIP_WIDTH + GAP))
    for index, name in ipairs(names) do
        FillChip(window, index, name, perLine)
    end
    HideFrom(window.chips, #names + 1)
    window.empty:SetShown(#names == 0)

    local y = -(TITLE + math.max(1, math.ceil(#names / perLine)) * (CHIP_HEIGHT + GAP) + GAP)
    FillHeaders(window, y)
    y = y - HEADER_HEIGHT
    local index = 0
    for _, data in ipairs(self.coverage.rows) do
        index = index + 1
        FillRow(window, index, y, data.class)
        y = y - ROW_HEIGHT - GAP
        for _, member in ipairs(expanded[data.class] and self.members or {}) do
            if member.class == data.class then
                index = index + 1
                FillRow(window, index, y, data.class, member)
                y = y - ROW_HEIGHT - GAP
            end
        end
    end
    HideFrom(window.rows, index + 1)
    y = FillOthers(window, y, #columns)
    window.frame:SetSize(width, -y + 2 * PAD + BUTTON_HEIGHT)
    window.buttons.chat:SetShown(self.Channel() ~= nil and not self.ChatClosed())
    self:UpdateWhisperButton()
end

---Shows the whisper button while there is something to say, with the seconds until it goes by itself.
function Addon:UpdateWhisperButton()
    local button, left = self.window.buttons.whisper, self.WhisperIn()
    button:SetShown(self:Blesses() == true and self:HasNews())
    button:SetText(left and L.WHISPER_IN:format(left) or L.WHISPER)
end

---A button at the bottom, next to the one before.
---@param window AddonWindow
---@param key string
---@param label string
---@param tip string?
---@param previous Button?
---@param onClick fun()
---@return Button
local function AddButton(window, key, label, tip, previous, onClick)
    local button = Skin.Button(window.frame, label)
    button:SetSize(BUTTON_WIDTH, BUTTON_HEIGHT)
    if previous then
        button:SetPoint("LEFT", previous, "RIGHT", 4, 0)
    else
        button:SetPoint("BOTTOMLEFT", PAD, PAD)
    end
    button:SetScript("OnClick", onClick)
    if tip then
        button:SetScript("OnEnter", function()
            Addon.OpenTooltip(button, label)
            Addon.AddHint(tip)
            GameTooltip:Show()
        end)
        button:SetScript("OnLeave", Addon.CloseTooltip)
    end
    window.buttons[key] = button
    return button
end

---Adds a chat to the menu: everyone, or only the paladins without an addon.
---@param root RootMenuDescriptionProxy
---@param channel string
local function AddReports(root, channel)
    local label = L["CHAT_" .. channel]
    root:CreateButton(L.REPORT_ALL:format(label), function()
        Addon:Report(channel, false)
    end)
    root:CreateButton(L.REPORT_SILENT:format(label), function()
        Addon:Report(channel, true)
    end)
end

---The chats to tell who gives what: the group's own, and for who may the raid warning.
---@param button Button
local function OpenReportMenu(button)
    local channel = Addon.Channel()
    if not channel then return end
    MenuUtil.CreateContextMenu(button, function(_, root)
        root:CreateTitle(L.TO_CHAT_TITLE)
        AddReports(root, channel)
        if channel == "RAID" and Addon.IsLead(Addon.player) then AddReports(root, "RAID_WARNING") end
        root:CreateButton(L.REPORT_WHISPER, function()
            Addon:WhisperMissing()
        end)
        root:CreateButton(L.REPORT_MISSING, function()
            Addon:PrintMissing()
        end)
    end)
end

---What the whisper button would say, and to whom.
---@param button Button
local function ShowWhisperTooltip(button)
    Addon.OpenTooltip(button, L.WHISPER)
    for _, name in ipairs(Addon.plan:Names()) do
        local part = Addon:News(name)
        if part then
            local color = Addon.PaladinColor(name)
            GameTooltip:AddLine(name, color[1], color[2], color[3])
            GameTooltip:AddLine(table.concat(part, "\n"), 1, 1, 1, true)
        end
    end
    Addon.AddHint(L.WHISPER_HINT)
    GameTooltip:Show()
end

---Puts the window at its saved place and scale.
function Addon:PlaceWindow()
    local frame = self.window.frame
    local saved = self.db.profile.window --[[@as AddonPlace]]
    local point = saved.point or "CENTER"
    frame:SetScale(self.db.profile.windowScale)
    frame:ClearAllPoints()
    frame:SetPoint(point, UIParent, point, saved.x or 0, saved.y or 0)
end

function Addon:SetupMatrix()
    local name = self.Global("Window")
    local frame = CreateFrame("Frame", name, UIParent, "BackdropTemplate")
    frame:SetFrameStrata("HIGH")
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:SetMovable(true)
    frame:Hide()
    Skin.Panel(frame)
    -- The game closes these with Escape.
    table.insert(UISpecialFrames, name)
    local window = { frame = frame, chips = {}, headers = {}, rows = {}, others = {}, buttons = {}, ghost = NewGhost() } --[[@as AddonWindow]]
    self.window = window

    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", function()
        frame:StopMovingOrSizing()
        local saved = self.db.profile.window --[[@as AddonPlace]]
        local point, _, _, x, y = frame:GetPoint(1)
        saved.point, saved.x, saved.y = point, x, y
        self:PlaceWindow()
    end)

    local title = Skin.Text(frame, 13)
    title:SetPoint("TOPLEFT", PAD, -6)
    title:SetText(self.NAME)
    window.close = Skin.CloseButton(frame)
    window.close:SetPoint("TOPRIGHT", 0, 0)
    window.close:SetScript("OnClick", function()
        frame:Hide()
    end)
    window.help = Skin.Button(frame, "?")
    window.help:SetSize(20, 18)
    window.help:SetPoint("RIGHT", window.close, "LEFT", 0, 0)
    window.help:SetScript("OnClick", function()
        self:OpenGuide()
    end)
    window.empty = Skin.Text(frame)
    window.empty:SetPoint("TOPLEFT", PAD, -(TITLE + 8))
    window.empty:SetText(L.NO_PALADINS)
    window.othersLabel = Skin.Text(frame)
    window.othersLabel:SetText(L.OTHERS_LABEL)

    local auto = AddButton(window, "auto", L.AUTO, L.AUTO_TIP .. " " .. L.UNDO_TIP, nil, function()
        self:AutoAssignAll()
    end)
    local clear = AddButton(window, "clear", L.CLEAR, L.CLEAR_TIP .. " " .. L.UNDO_TIP, auto, function()
        self:ClearAll()
    end)
    local setups ---@type Button
    setups = AddButton(window, "setups", L.SETUPS, L.SETUPS_TIP, clear, function()
        self:OpenSetupMenu(setups)
    end)
    local options = AddButton(window, "options", L.OPTIONS, nil, setups, function()
        self:OpenOptions()
        self.tour:Did(self.tourSteps.options)
    end)
    local chat ---@type Button
    chat = AddButton(window, "chat", L.TO_CHAT, L.TO_CHAT_TIP, options, function()
        OpenReportMenu(chat)
    end)
    local whisper = AddButton(window, "whisper", L.WHISPER, nil, chat, function()
        self.CloseTooltip()
        self:WhisperNews()
    end)
    whisper:SetScript("OnEnter", function()
        ShowWhisperTooltip(whisper)
    end)
    whisper:SetScript("OnLeave", self.CloseTooltip)
    self:PlaceWindow()
end

---Opens the window, or closes it when open; the options when there is nothing to see in it.
function Addon:ToggleWindow()
    local frame, blesses = self.window.frame, self:Blesses()
    if not blesses and not frame:IsShown() and #self:Gaps() == 0 then
        self:OpenOptions()
        return
    end
    frame:SetShown(not frame:IsShown())
    self:UpdateMatrix()
    if blesses and frame:IsShown() then self:OfferTutorial() end
end
