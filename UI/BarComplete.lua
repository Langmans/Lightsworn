local _, ns = ...

-- The bar's complete look: your own aura and Righteous Fury, and next to them the matrix as small squares that cast,
-- whole or only what you give. It grows up or down from your own row, away from the edge it is near.
-- After the classes, if you want, how the group does for flasks and food, and a letter to the other paladins.
-- Left-click on a square of yours gives the class its blessing, right-click the one player who needs it most.

---@type Addon
local Addon = ns
local L = Addon.L
local Skin = Addon.Skin
local status = Addon.status
local Parts = Addon.BarParts
local GAP, NewSquare, ResizeSquare, Paint = Parts.GAP, Parts.NewSquare, Parts.ResizeSquare, Parts.Paint

local LABEL_WIDTH, PAD = 34, 3
local SUPPLIES = { "flask", "food" }

---A square of the matrix.
---@param row AddonRowFrame
---@return AddonCellFrame
local function NewCell(row)
    local cell ---@type AddonCellFrame
    cell = NewSquare(row.frame, function()
        local data = Addon.coverage.byClass[row.class]
        local mine = data and data.cells[cell.key].mine
        Addon:ShowCellTooltip(cell.frame, row.class, cell.key, nil, mine and L.BAR_HINT or nil)
    end) --[[@as AddonCellFrame]]
    return cell
end

---The squares before the classes: your own aura, seal and Righteous Fury, with its time left beside it, and the
---number of your symbols. The rest of that row opens the window.
---@param bar Frame
---@return AddonOwnRow
local function NewOwnRow(bar)
    local own = {} --[[@as AddonOwnRow]]
    own.aura = NewSquare(bar, function()
        Parts.ShowAuraTooltip(own.aura.frame)
    end)
    own.seal = NewSquare(bar, function()
        Parts.ShowSealTooltip(own.seal.frame)
    end)
    own.fury = NewSquare(bar, function()
        Parts.ShowFuryTooltip(own.fury.frame, L.OWN_FURY_HINT)
    end)
    own.fury.frame:SetAttribute("type2", "cancelaura")
    own.label = Skin.Text(bar)
    own.label:SetPoint("LEFT", own.fury.frame, "RIGHT", 4, 0)
    local rest = CreateFrame("Button", nil, bar) --[[@as Button]]
    rest:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    rest:SetScript("OnClick", Parts.OnSymbolsClick)
    own.symbols = Skin.Text(bar)
    rest:SetScript("OnEnter", function()
        Addon.OpenTooltip(rest, Addon.NAME)
        local symbols = Parts.HasOwn("symbols") and Addon:Symbols()
        if symbols then
            GameTooltip:AddLine(L.SYMBOLS:format(symbols), 1, 1, 1)
            Addon.AddHint(L.OWN_SYMBOLS_HINT)
        end
        Addon.AddHint(L.OWN_REST_HINT)
        GameTooltip:Show()
        Parts.UpdateHandle()
    end)
    rest:SetScript("OnLeave", Parts.OnLeave)
    own.rest = rest
    own.social = NewSquare(bar, function()
        Parts.ShowStrangerTooltip(own.social.frame)
    end)
    local social = own.social.frame
    social:SetFrameLevel(rest:GetFrameLevel() + 1)
    ---@param _ Frame
    ---@param button string
    ---@param down boolean
    social:SetScript("PostClick", function(_, button, down)
        Addon:StrangerClicked(button, down)
    end)
    social:Hide()
    own.symbols:SetPoint("RIGHT", social, "LEFT", -2, 0)
    own.squares = { own.aura, own.seal, own.fury }
    return own
end

---The squares for who has a flask and has eaten. They cast nothing: a click tells the group.
---@param bar Frame
---@return table<string, AddonSquare>
local function NewSupplies(bar)
    ---@type table<string, AddonSquare>
    local squares = {}
    for _, key in ipairs(SUPPLIES) do
        local square ---@type AddonSquare
        square = NewSquare(bar, function()
            local gap = Addon:GapOf(key)
            if gap then Addon:ShowGapTooltip(square.frame, gap) end
        end, true)
        square.icon:SetTexture(Addon.GiftIcon(Addon.otherDefs[key]))
        Skin.Border(square.frame, false)
        square.frame:SetScript("OnClick", function()
            local gap = Addon:GapOf(key)
            if gap then Addon:TellGap(gap) end
        end)
        square.frame:Hide()
        squares[key] = square
    end
    return squares
end

---The letter: it whispers the other paladins what they still have to give, or tells only you.
---@param bar Frame
---@return AddonSquare
local function NewLetter(bar)
    local square ---@type AddonSquare
    square = NewSquare(bar, function()
        Addon:ShowLetterTooltip(square.frame)
    end, true)
    square.icon:SetTexture(Addon.ICONS.letter)
    Skin.Border(square.frame, false)
    square.frame:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    ---@param _ Frame
    ---@param button string
    square.frame:SetScript("OnClick", function(_, button)
        if button == "RightButton" then
            Addon:PrintMissing()
        else
            Addon:RemindOthers()
        end
    end)
    square.frame:Hide()
    return square
end

---The symbols you carry beside their icon, the number red when it is few; nothing when you use none.
---@return string
local function SymbolText()
    local symbols = Parts.HasOwn("symbols") and Addon:Symbols()
    if not symbols then return "" end
    local text = Addon:SymbolsLow() and "|T%s:10|t|cffff4d4d%d|r" or "|T%s:10|t%d"
    return text:format(C_Item.GetItemIconByID(Addon.SYMBOL_OF_KINGS), symbols)
end

---Puts your own row at the side of the bar it grows from.
---@param own AddonOwnRow
---@param side string "TOP" or "BOTTOM"
---@param inward number 1 when that is upwards, else -1
local function PlaceOwn(own, side, inward)
    local left, right = side .. "LEFT", side .. "RIGHT"
    local last ---@type Frame?
    for _, square in ipairs(own.squares) do
        if square.frame:IsShown() then
            square.frame:ClearAllPoints()
            if last then
                square.frame:SetPoint("LEFT", last, "RIGHT", GAP, 0)
            else
                square.frame:SetPoint(left, PAD, inward * PAD)
            end
            last = square.frame
        end
    end
    own.rest:ClearAllPoints()
    if last then
        own.rest:SetPoint(left, last, right, GAP, 0)
    else
        own.rest:SetPoint(left, PAD, inward * PAD)
    end
    own.rest:SetPoint(right, -PAD, inward * PAD)
    own.social.frame:ClearAllPoints()
    own.social.frame:SetPoint(right, -PAD, inward * PAD)
end

---Whether there is anything for your own row: yours may be on a bar of their own.
---@param own AddonOwnRow
---@return boolean
local function HasRow(own)
    for _, square in ipairs(own.squares) do
        if square.frame:IsShown() then return true end
    end
    return Parts.HasOwn("symbols") and Addon:Symbols() ~= nil or Addon:OffersStrangers() == true
end

-- What the bar shows, made anew on each lay-out: of a class, and the classes.
---@type string[]
local keys = {}
---@type AddonRow[]
local rows = {}

---The blessings to show for a class: all, or only yours.
---@param data AddonRow
---@param mineOnly boolean
---@return string[]
local function KeysOf(data, mineOnly)
    if not mineOnly then return Addon.coverage.columns end
    wipe(keys)
    for _, key in ipairs(Addon.coverage.columns) do
        if data.cells[key].mine then keys[#keys + 1] = key end
    end
    return keys
end

---The classes to show: all, or only those you bless.
---@param mineOnly boolean
---@return AddonRow[]
---@return number widest the most blessings one of them shows
local function RowsToShow(mineOnly)
    if not mineOnly then return Addon.coverage.rows, #Addon.coverage.columns end
    wipe(rows)
    local widest = 0
    for _, data in ipairs(Addon.coverage.rows) do
        local count = #KeysOf(data, true)
        if count > 0 then rows[#rows + 1] = data end
        widest = math.max(widest, count)
    end
    return rows, widest
end

---@param bar AddonBar
---@return AddonRowFrame
local function NewRow(bar)
    local frame = CreateFrame("Frame", nil, bar.frames[Addon.barLooks.complete])
    local row = { frame = frame, cells = {} } --[[@as AddonRowFrame]]
    row.icon = frame:CreateTexture(nil, "ARTWORK")
    row.icon:SetPoint("CENTER")
    row.label = Skin.Text(frame)
    return row
end

---Colours the squares and writes the labels of the rows as they were laid out.
---@param bar AddonBar
local function Colour(bar)
    local own = bar.own
    Paint(own.aura, (Addon:OwnStatus(Addon.me and Addon.me.aura, true)), own.aura.frame:GetAttribute("spell1") ~= nil)
    local fury, expires = Addon:OwnStatus("fury", Addon:WantsFury())
    Paint(own.fury, fury, true)
    own.label:SetText(expires and own.fury.frame:IsShown() and Addon.TimeLeft(expires) or "")
    own.symbols:SetText(SymbolText())
    for key, square in pairs(bar.supplies) do
        if square.frame:IsShown() then
            local gap = Addon:GapOf(key)
            Paint(square, gap and gap.status or status.none, true)
        end
    end
    if bar.letter.frame:IsShown() then Paint(bar.letter, Addon:OthersMissing()) end
    for index = 1, bar.count do
        local row = bar.rows[index]
        -- Gone when the class left during combat.
        local data = Addon.coverage.byClass[row.class]
        for _, square in ipairs(row.cells) do
            local state = data and data.cells[square.key].status or status.none
            Paint(square, state, square.frame:GetAttribute("spell2") ~= nil)
        end
        local mine = data and Addon.me and data.cells[Addon.me.assign[row.class] or ""]
        row.label:SetText(mine and Addon.CellText(mine) or "")
    end
end

---Gives your own squares their size and casts.
---@param own AddonOwnRow
---@param width number
---@param height number
local function LayOutOwn(own, width, height)
    ResizeSquare(own.aura, width, height)
    ResizeSquare(own.seal, width, height)
    ResizeSquare(own.fury, width, height)
    own.seal.frame:SetShown(Parts.DressSeal(own.seal) and Parts.HasOwn("seal"))
    Skin.Border(own.seal.frame, true)
    own.rest:SetHeight(height)
    local key = Addon.me and Addon.me.aura
    local aura, fury = Addon:OwnAuraSpell(), Addon:FurySpell()
    Parts.SetCast(own.aura.frame, "1", aura, aura and "player")
    own.aura.icon:SetTexture(key and Addon.GiftIcon(Addon.auraDefs[key]) or nil)
    Skin.Border(own.aura.frame, aura ~= nil)
    own.aura.frame:SetShown(Parts.HasOwn("aura"))
    Parts.SetCast(own.fury.frame, "1", fury, fury and "player")
    own.fury.frame:SetAttribute("spell2", fury)
    own.fury.icon:SetTexture(C_Spell.GetSpellTexture(Addon.RIGHTEOUS_FURY))
    Skin.Border(own.fury.frame, true)
    own.fury.frame:SetShown(fury ~= nil and Parts.HasOwn("fury"))
end

---Gives the square for somebody outside the group its cast, or hides it when there is nobody. Who would
---get you flagged for PvP gets a dark one without a cast.
---@param square AddonSquare
---@param width number
---@param height number
local function LayOutSocial(square, width, height)
    ResizeSquare(square, width, height)
    local stranger, frame = Addon.stranger, square.frame
    frame:SetShown(stranger ~= nil)
    if not stranger then return end
    local casts = not stranger.flags
    Parts.SetStrangerCast(frame, "1", stranger)
    square.icon:SetTexture(Addon.GiftIcon(Addon.blessingDefs[stranger.key]))
    Paint(square, status.none, casts)
    Skin.Border(frame, casts)
end

---Whether the letter shows: the settings want it, and there is another paladin to write to.
---@return boolean
local function WantsLetter()
    if not Addon.db.profile.barLetter then return false end
    for _, name in ipairs(Addon.plan:Names()) do
        if name ~= Addon.player and Addon.memberByName[name] then return true end
    end
    return false
end

---Puts a square in the row after the classes, or hides it.
---@param bar AddonBar
---@param square AddonSquare
---@param before number how many squares are in that row already
---@param shown boolean
---@param width number
---@param height number
---@return number squares how many are in it now
local function PutLast(bar, square, before, shown, width, height)
    ResizeSquare(square, width, height)
    square.frame:SetShown(shown)
    if not shown then return before end
    square.frame:ClearAllPoints()
    local x, y = PAD + before * (width + GAP), PAD + (bar.before + bar.count) * (height + GAP)
    square.frame:SetPoint(bar.side .. "LEFT", x, bar.side == "BOTTOM" and y or -y)
    return before + 1
end

---Puts the squares for flasks and food and the letter after the classes, where the settings want them.
---@param bar AddonBar
---@param width number
---@param height number
---@return number squares how many show
local function LayOutLast(bar, width, height)
    local count = 0
    local supplies = Addon:SuppliesOnBar() --[[@as boolean]]
    for _, key in ipairs(SUPPLIES) do
        count = PutLast(bar, bar.supplies[key], count, supplies, width, height)
    end
    return PutLast(bar, bar.letter, count, WantsLetter(), width, height)
end

---How wide the bar has to be. What comes and goes in your own row has its room all the time, or the squares
---would move under the mouse.
---@param bar AddonBar
---@param widest number the most blessings a class shows
---@param width number of a square
---@return number
local function WidthFor(bar, widest, width)
    local step, text = width + GAP, 4 + LABEL_WIDTH
    local own = -GAP
    for _, square in ipairs(bar.own.squares) do
        if square.frame:IsShown() then own = own + step end
    end
    if bar.own.fury.frame:IsShown() then own = own + text end
    if Parts.HasOwn("symbols") and Addon:Symbols() then own = own + LABEL_WIDTH end
    if Addon:OffersStrangers() then own = own + step end
    return 2 * PAD + math.max(own, width + widest * step + text)
end

---Makes what this look is of, once.
---@param bar AddonBar
---@param frame Frame its own
local function Make(bar, frame)
    bar.own, bar.supplies, bar.letter = NewOwnRow(frame), NewSupplies(frame), NewLetter(frame)
    bar.rows, bar.count, bar.before = {}, 0, 1
end

---Lays out the rows and gives the squares their casts. Only out of combat.
---@param bar AddonBar
---@param next AddonNextCast
---@param side string "TOP" or "BOTTOM"
---@return number width
---@return number height
---@return Button? urgent the square that casts what is next
local function LayOut(bar, next, side)
    local profile = Addon.db.profile
    local width = profile.barSize --[[@as number]]
    local height = profile.barKeepRatio and width or profile.barHeight --[[@as number]]
    local stepX, stepY = width + GAP, height + GAP
    if bar.own.aura.width ~= width or bar.own.aura.height ~= height then Parts.DropGlow(bar) end
    LayOutSocial(bar.own.social, width, height)
    LayOutOwn(bar.own, width, height)
    local urgent = next.own and Parts.HasOwn(next.own) and bar.own[next.own].frame or nil --[[@as Button?]]
    local inward = side == "BOTTOM" and 1 or -1
    bar.side = side
    PlaceOwn(bar.own, side, inward)
    local before = HasRow(bar.own) and 1 or 0
    bar.before = before
    bar.own.rest:SetShown(before == 1)
    local mineOnly = profile.barMine --[[@as boolean]]
    local shown, widest = RowsToShow(mineOnly)
    bar.count = #shown
    for index, data in ipairs(shown) do
        local row = bar.rows[index]
        if not row then
            row = NewRow(bar)
            bar.rows[index] = row
        end
        if Parts.Resize(row, width, height) or row.side ~= side or row.before ~= before then
            row.side, row.before = side, before
            row.frame:ClearAllPoints()
            row.frame:SetPoint(side .. "LEFT", PAD, inward * (PAD + (index - 1 + before) * stepY))
            -- A class's icon is round: whole, in the middle.
            local round = math.min(width, height)
            row.icon:SetSize(round, round)
        end
        row.class = data.class
        Addon.SetClassIcon(row.icon, data.class)
        row.label:ClearAllPoints()
        row.label:SetPoint("LEFT", row.frame, "RIGHT", widest * stepX + 4, 0)
        row.frame:Show()
        local given = KeysOf(data, mineOnly)
        for column, key in ipairs(given) do
            local square = row.cells[column]
            if not square then
                square = NewCell(row)
                row.cells[column] = square
            end
            if ResizeSquare(square, width, height) then
                square.frame:ClearAllPoints()
                square.frame:SetPoint("LEFT", row.frame, "RIGHT", GAP + (column - 1) * stepX, 0)
            end
            square.class, square.key = data.class, key
            square.icon:SetTexture(Addon.GiftIcon(Addon.blessingDefs[key]))
            local cell = data.cells[key]
            Parts.SetCasts(square.frame, cell.left, cell.plain, cell.target and cell.target.unit)
            Skin.Border(square.frame, cell.mine)
            square.frame:Show()
            if cell == next.cell then urgent = square.frame end
        end
        for column = #given + 1, #row.cells do
            row.cells[column].frame:Hide()
        end
    end
    for index = bar.count + 1, #bar.rows do
        bar.rows[index].frame:Hide()
    end
    local last = LayOutLast(bar, width, height)
    -- Two squares are as wide as a class with one blessing.
    widest = math.max(widest, last - 1)
    local lines = before + bar.count + (last > 0 and 1 or 0)
    return WidthFor(bar, widest, width), 2 * PAD - GAP + lines * stepY, urgent
end

---The first square that casts, for the tour.
---@param bar AddonBar
---@return Frame?
local function FirstCasting(bar)
    for _, row in ipairs(bar.rows) do
        for _, square in ipairs(row.cells) do
            if square.frame:IsVisible() and square.frame:GetAttribute("spell1") then return square.frame end
        end
    end
end

---Takes away who was offered outside the group.
---@param bar AddonBar
local function DropStranger(bar)
    bar.own.social.frame:Hide()
end

Parts.looks[Addon.barLooks.complete] =
    { Make = Make, LayOut = LayOut, Colour = Colour, FirstCasting = FirstCasting, DropStranger = DropStranger }
