local _, ns = ...

-- The bar's slim look: one large button for who is next, with how far the group is, and below it a square for each
-- player you bless in a party, or for each class in a raid. Your own aura, Righteous Fury and, with nothing left to do
-- for the group, somebody outside it come on the large button too. A right-click there skips a player. The seal whose
-- Judgement you keep on the boss is beside it.

---@type Addon
local Addon = ns
local L = Addon.L
local Skin = Addon.Skin
local status = Addon.status
local Parts, Casts = Addon.BarParts, Addon.BarCasts

local WIDTH, HEIGHT, ICON = 170, 42, 34
local SQUARE, STEP, LABEL = 28, 34, 12
local COUNT = 44 -- room for "40/40" at the end of the large button
local GOLD = { 1, 0.82, 0 }

---The large button's tooltip: of whatever is on it.
---@param hero AddonHero
local function ShowHero(hero)
    local member = hero.member
    if hero.own == "aura" then
        Parts.ShowAuraTooltip(hero.frame)
    elseif hero.own == "fury" then
        Parts.ShowFuryTooltip(hero.frame)
    elseif member and hero.key then
        local hint = L.SLIM_HINT:format(Casts.SKIP_MINUTES)
        Addon:ShowCellTooltip(hero.frame, member.class, hero.key, member, hint)
    elseif hero.stranger then
        Parts.ShowStrangerTooltip(hero.frame)
    else
        Addon.OpenTooltip(hero.frame, Addon.NAME)
        GameTooltip:AddLine(Addon.bar.calm and L.SLIM_DONE_DESC or L.SLIM_WAITING_DESC, 1, 1, 1, true)
        GameTooltip:Show()
    end
end

---@param parent Frame
---@return AddonHero
local function NewHero(parent)
    local hero ---@type AddonHero
    hero = Parts.NewWide(parent, function()
        ShowHero(hero)
    end, ICON) --[[@as AddonHero]]
    hero.spot:SetPoint("LEFT", 4, 0)
    hero.name = Skin.Text(hero.frame, 13)
    hero.what = Skin.Text(hero.frame)
    hero.count = Skin.Text(hero.frame, 12)
    hero.count:SetPoint("RIGHT", -6, 0)
    hero.name:SetPoint("TOPLEFT", hero.spot, "TOPRIGHT", 6, -3)
    hero.name:SetJustifyH("LEFT")
    hero.what:SetPoint("BOTTOMLEFT", hero.spot, "BOTTOMRIGHT", 6, 4)
    -- How far the group is, along the bottom.
    hero.done = hero.frame:CreateTexture(nil, "ARTWORK")
    hero.done:SetColorTexture(GOLD[1], GOLD[2], GOLD[3])
    hero.done:SetPoint("BOTTOMLEFT", 1, 1)
    hero.done:SetHeight(2)
    ---@param _ Frame
    ---@param button string
    ---@param down boolean
    hero.frame:SetScript("PostClick", function(_, button, down)
        if hero.stranger then
            Addon:StrangerClicked(button, down)
        elseif button == "RightButton" and not down and hero.member and not InCombatLockdown() then
            Casts.Skip(hero.member.name)
        end
    end)
    return hero
end

---A square for a player or a class, with a text under it.
---@param parent Frame
---@return AddonSlimSquare
local function NewSmall(parent)
    local square ---@type AddonSlimSquare
    square = Parts.NewSquare(parent, function()
        local member = square.name and Addon.memberByName[square.name]
        -- Who left during combat.
        if square.name and not member then return end
        local hint = square.name and L.SLIM_PLAYER_HINT or L.BAR_HINT
        Addon:ShowCellTooltip(square.frame, square.class, square.key, member, hint)
    end) --[[@as AddonSlimSquare]]
    Parts.ResizeSquare(square, SQUARE, SQUARE)
    Skin.Border(square.frame, false)
    square.label = Skin.Text(square.frame, 9)
    square.label:SetPoint("TOP", square.frame, "BOTTOM", 0, -1)
    square.label:SetWidth(STEP)
    square.badge = square.frame:CreateTexture(nil, "OVERLAY")
    square.badge:SetSize(14, 14)
    square.badge:SetPoint("TOPLEFT", -3, 3)
    return square
end

---Makes what this look is of, once.
---@param bar AddonBar
---@param frame Frame its own
local function Make(bar, frame)
    local slim = { frame = frame, hero = NewHero(frame), squares = {}, count = 0 } --[[@as AddonSlim]]
    slim.seal = Parts.NewSquare(frame, function()
        Parts.ShowSealTooltip(slim.seal.frame)
    end)
    Parts.ResizeSquare(slim.seal, HEIGHT, HEIGHT)
    slim.seal.frame:SetPoint("LEFT", slim.hero.frame, "RIGHT", Parts.GAP, 0)
    Skin.Border(slim.seal.frame, true)
    bar.slim = slim
end

---Has the large button say there is nobody to bless now.
---@param bar AddonBar
local function ShowNobody(bar)
    local hero = bar.slim.hero
    hero.name:SetText(bar.calm and L.SLIM_DONE or L.SLIM_WAITING)
    hero.name:SetTextColor(1, 1, 1)
    hero.what:SetText("")
end

---Puts what comes next on the large button.
---@param bar AddonBar
---@param next AddonNextCast
local function LayOutHero(bar, next)
    local hero = bar.slim.hero
    local me = Addon.me
    local stranger = not next.spell and Addon.stranger or nil
    hero.own, hero.member, hero.key, hero.stranger = next.own, next.member, next.cell and next.cell.key, stranger
    local aura = me and me.aura
    local icon = aura and Addon.GiftIcon(Addon.auraDefs[aura]) or Addon.GiftIcon(Addon.blessingDefs.might)
    local name, what, class ---@type string?, string?, string?
    if next.own then
        name = next.own == "aura" and aura and Addon.AuraName(aura) or C_Spell.GetSpellName(Addon.RIGHTEOUS_FURY) or ""
        what = L.SLIM_YOURS
        if next.own == "fury" then icon = C_Spell.GetSpellTexture(Addon.RIGHTEOUS_FURY) end
    elseif next.member and next.cell then
        name, what, class = next.member.name, Addon.BlessingName(next.cell.key), next.member.class
        icon = Addon.GiftIcon(Addon.blessingDefs[next.cell.key])
    elseif stranger then
        name, what, class = stranger.name, Addon.BlessingName(stranger.key), stranger.class
        icon = Addon.GiftIcon(Addon.blessingDefs[stranger.key])
    end
    ShowNobody(bar)
    if name and what then
        hero.what:SetText(what)
        if class then
            Parts.SetName(hero.name, name, class)
        else
            hero.name:SetText(name)
        end
    end
    hero.icon:SetTexture(icon)
    if stranger then
        Parts.SetStrangerCast(hero.frame, "1", stranger)
    else
        Parts.SetCast(hero.frame, "1", next.spell, next.unit)
    end
end

---The next square of the strip, made and put in its place when it is new or the bar turned over.
---@param slim AddonSlim
---@param side string
---@return AddonSlimSquare
local function NextSquare(slim, side)
    slim.count = slim.count + 1
    local square = slim.squares[slim.count]
    if not square then
        square = NewSmall(slim.frame)
        slim.squares[slim.count] = square
    end
    if square.side ~= side then
        square.side = side
        square.frame:ClearAllPoints()
        local x = (slim.count - 1) * STEP
        -- The text under a square keeps its place on either side.
        local y = side == "BOTTOM" and HEIGHT + 4 + LABEL or -(HEIGHT + 4)
        square.frame:SetPoint(side .. "LEFT", x, y)
    end
    square.frame:Show()
    return square
end

---Lays out a square per player you bless.
---@param slim AddonSlim
---@param side string
local function LayOutPlayers(slim, side)
    for _, member in ipairs(Addon.members) do
        local key = Addon.me and Addon.plan.BlessingFor(Addon.me, member)
        if key then
            local square = NextSquare(slim, side)
            square.name, square.class, square.key = member.name, member.class, key
            local left, plain = Casts.For(member, key)
            Parts.SetCasts(square.frame, left, plain, member.unit)
            Parts.SetName(square.label, member.name, member.class)
            square.badge:Hide()
        end
    end
end

---Lays out a square per class you bless.
---@param slim AddonSlim
---@param side string
local function LayOutClasses(slim, side)
    for _, row in ipairs(Addon.coverage.rows) do
        local cell = row.first
        if cell then
            local square = NextSquare(slim, side)
            square.name, square.class, square.key = nil, row.class, cell.key
            Parts.SetCasts(square.frame, cell.left, cell.plain, cell.target and cell.target.unit)
            square.label:SetTextColor(1, 1, 1)
            Addon.SetClassIcon(square.badge, row.class)
            square.badge:Show()
        end
    end
end

---Lays out the large button and the squares, with their casts. Only out of combat.
---@param bar AddonBar
---@param next AddonNextCast
---@param side string "TOP" or "BOTTOM"
---@return number width
---@return number height
---@return Frame? urgent what the glow goes round
local function LayOut(bar, next, side)
    local slim = bar.slim
    slim.count = 0
    if IsInRaid() then
        LayOutClasses(slim, side)
    else
        LayOutPlayers(slim, side)
    end
    for index = 1, #slim.squares do
        local square = slim.squares[index]
        if index > slim.count then
            square.frame:Hide()
        else
            square.icon:SetTexture(Addon.GiftIcon(Addon.blessingDefs[square.key]))
        end
    end
    local width = math.max(WIDTH, slim.count * STEP - (STEP - SQUARE))
    local hero = slim.hero
    if slim.side ~= side then
        slim.side = side
        hero.frame:ClearAllPoints()
        hero.frame:SetPoint(side .. "LEFT", 0, 0)
    end
    if Parts.Resize(hero, width, HEIGHT) then hero.name:SetWidth(width - ICON - COUNT - 10) end
    LayOutHero(bar, next)
    local strip = slim.count > 0 and 4 + SQUARE + LABEL or 0
    if Parts.DressSeal(slim.seal) then width = width + Parts.GAP + HEIGHT end
    return width, HEIGHT + strip, next.spell and hero.spot or nil
end

---Colours the squares and writes the counts.
---@param bar AddonBar
local function Colour(bar)
    local slim = bar.slim
    local hero = slim.hero
    local given, due = Casts.Count()
    hero.count:SetText(given > 0 and ("%d/%d"):format(given - due, given) or "")
    local part = given > 0 and (given - due) / given or 0
    hero.done:SetShown(part > 0)
    hero.done:SetWidth(part * hero.width)
    -- Green when who is on it has it, as in combat the next one has to wait.
    local state = hero.member and hero.key and Casts.StateOf(Addon.memberByName[hero.member.name], hero.key)
    local casts = hero.frame:GetAttribute("type1") ~= nil
    Parts.Paint(hero, state == status.good and status.good or status.none, casts or bar.calm)
    for index = 1, slim.count do
        local square = slim.squares[index]
        local row = Addon.coverage.pool[square.class]
        if square.name then
            state = Casts.StateOf(Addon.memberByName[square.name], square.key)
        else
            state = Casts.RowState(row)
            square.label:SetText(row.given > 0 and ("%d/%d"):format(row.given - row.due, row.given) or "")
        end
        Parts.Paint(square, state, square.frame:GetAttribute("spell2") ~= nil)
    end
end

---The large button when it casts, for the tour.
---@param bar AddonBar
---@return Frame?
local function FirstCasting(bar)
    local frame = bar.slim.hero.frame
    return frame:IsVisible() and frame:GetAttribute("spell1") and frame or nil
end

---Takes away who was offered outside the group.
---@param bar AddonBar
local function DropStranger(bar)
    local hero = bar.slim.hero
    if not hero.stranger then return end
    hero.stranger = nil
    Parts.SetStrangerCast(hero.frame, "1", nil)
    ShowNobody(bar)
end

Parts.looks[Addon.barLooks.slim] =
    { Make = Make, LayOut = LayOut, Colour = Colour, FirstCasting = FirstCasting, DropStranger = DropStranger }
