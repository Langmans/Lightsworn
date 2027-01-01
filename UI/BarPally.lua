local _, ns = ...

-- The bar's look for who is used to PallyPower: a wide button for Righteous Fury, for your aura and your seal, and one
-- per class you bless, red, yellow or green, with who still needs it and the time left. The mouse on a class folds its
-- players out beside it. The game shows and hides those itself (its secure handlers), so that goes on in combat.

---@type Addon
local Addon = ns
local L = Addon.L
local Skin = Addon.Skin
local status = Addon.status
local Parts, Casts = Addon.BarParts, Addon.BarCasts
local GAP = Parts.GAP

local WIDTH, HEIGHT, ICON = 100, 30, 22
local CLASS_ICON = 22
local STEP = HEIGHT + GAP

-- Run by the game itself. The fold-outs are all in the frame of this look; one is out at a time. It folds in a moment
-- after the mouse left both it and its button.
local FOLD_OUT = [[
    local children = self:GetFrameRef("list"):GetChildList(newtable())
    for _, child in ipairs(children) do
        if child:GetAttribute("foldout") then child:Hide() end
    end
    local foldout = self:GetFrameRef("foldout")
    foldout:Show()
    foldout:RegisterAutoHide(0.25)
    foldout:AddToAutoHide(self)
]]

---A wide button with a time at the top right and a number under it.
---@param parent Frame
---@param ShowTooltip fun()
---@param left number where its blessing's icon starts
---@param template string?
---@return AddonPallyButton
local function NewButton(parent, ShowTooltip, left, template)
    local button = Parts.NewWide(parent, ShowTooltip, ICON, template) --[[@as AddonPallyButton]]
    button.frame:SetSize(WIDTH, HEIGHT)
    button.spot:SetPoint("LEFT", left, 0)
    button.time = Skin.Text(button.frame, 10)
    button.time:SetPoint("TOPRIGHT", -4, -4)
    button.count = Skin.Text(button.frame, 10)
    button.count:SetPoint("BOTTOMRIGHT", -4, 4)
    button.count:SetTextColor(1, 0.82, 0)
    button.name = Skin.Text(button.frame, 10)
    -- Below the time, in what is left of the width.
    button.name:SetPoint("BOTTOMLEFT", button.spot, "BOTTOMRIGHT", 4, 1)
    button.name:SetWidth(WIDTH - left - ICON - 8)
    button.name:SetJustifyH("LEFT")
    return button
end

---A player's button in a class's fold-out.
---@param class AddonPallyClass
---@return AddonPallyButton
local function NewPlayer(class)
    local button ---@type AddonPallyButton
    button = NewButton(class.foldout, function()
        local member = Addon.memberByName[button.member.name]
        -- Who left during combat.
        if not member then return end
        Addon:ShowCellTooltip(button.frame, member.class, button.key, member, L.SLIM_PLAYER_HINT)
    end, 4)
    return button
end

---A class's button, with the frame its players fold out in.
---@param list Frame this look's own
---@return AddonPallyClass
local function NewClass(list)
    local button ---@type AddonPallyClass
    button = NewButton(list, function()
        Addon:ShowCellTooltip(button.frame, button.class, button.key, nil, L.BAR_HINT)
    end, 6 + CLASS_ICON, ",SecureHandlerEnterLeaveTemplate") --[[@as AddonPallyClass]]
    button.badge = button.frame:CreateTexture(nil, "ARTWORK")
    button.badge:SetSize(CLASS_ICON, CLASS_ICON)
    button.badge:SetPoint("LEFT", 4, 0)
    button.players, button.shown = {}, 0
    local foldout = CreateFrame("Frame", nil, list, "SecureHandlerBaseTemplate")
    foldout:SetAttribute("foldout", true)
    foldout:SetFrameStrata("DIALOG")
    foldout:Hide()
    button.foldout = foldout
    local secure = button.frame --[[@as AddonSecureFrame]]
    secure:SetFrameRef("list", list)
    secure:SetFrameRef("foldout", foldout)
    secure:SetAttribute("_onenter", FOLD_OUT)
    return button
end

---Makes what this look is of, once.
---@param bar AddonBar
---@param frame Frame its own
local function Make(bar, frame)
    local pally = { frame = frame, classes = {}, count = 0 } --[[@as AddonPally]]
    pally.fury = NewButton(frame, function()
        Parts.ShowFuryTooltip(pally.fury.frame, L.OWN_FURY_HINT)
    end, 4)
    pally.fury.icon:SetTexture(C_Spell.GetSpellTexture(Addon.RIGHTEOUS_FURY))
    pally.fury.frame:SetAttribute("type2", "cancelaura")
    pally.aura = NewButton(frame, function()
        Parts.ShowAuraTooltip(pally.aura.frame)
    end, 4)
    pally.seal = NewButton(frame, function()
        Parts.ShowSealTooltip(pally.seal.frame)
    end, 4)
    pally.social = NewButton(frame, function()
        Parts.ShowStrangerTooltip(pally.social.frame)
    end, 4)
    ---@param _ Frame
    ---@param button string
    ---@param down boolean
    pally.social.frame:SetScript("PostClick", function(_, button, down)
        Addon:StrangerClicked(button, down)
    end)
    pally.social.frame:Hide()
    bar.pally = pally
end

---Puts a button in its place in the list, counted from the side it grows from, or hides it.
---@param button AddonPallyButton
---@param slot number how many are before it
---@param side string
---@param shown boolean
---@return number slot of the one after it
local function Put(button, slot, side, shown)
    button.frame:SetShown(shown)
    if not shown then return slot end
    if button.slot ~= slot or button.side ~= side then
        button.slot, button.side = slot, side
        button.frame:ClearAllPoints()
        button.frame:SetPoint(side .. "LEFT", 0, (side == "BOTTOM" and 1 or -1) * slot * STEP)
    end
    return slot + 1
end

---Lays out the players of a class that you bless, beside its button: at the side with room.
---@param class AddonPallyClass
---@param side string
---@param leftward boolean the bar hangs on the right
local function LayOutPlayers(class, side, leftward)
    local count = 0
    for _, member in ipairs(Addon.members) do
        local key = member.class == class.class and Addon.me and Addon.plan.BlessingFor(Addon.me, member)
        if key then
            local button = class.players[count + 1]
            if not button then
                button = NewPlayer(class)
                class.players[count + 1] = button
            end
            Put(button, count, side, true)
            count = count + 1
            button.member, button.key = member, key
            button.icon:SetTexture(Addon.GiftIcon(Addon.blessingDefs[key]))
            Parts.SetName(button.name, member.name, member.class)
            local left, plain = Casts.For(member, key)
            Parts.SetCasts(button.frame, left, plain, member.unit)
        end
    end
    for index = count + 1, #class.players do
        class.players[index].frame:Hide()
    end
    class.shown = count
    local foldout = class.foldout
    local from, to = leftward and "RIGHT" or "LEFT", leftward and "LEFT" or "RIGHT"
    foldout:ClearAllPoints()
    foldout:SetPoint(side .. from, class.frame, side .. to, leftward and -GAP or GAP, 0)
    foldout:SetSize(WIDTH, math.max(1, count * STEP - GAP))
end

---Lays out the buttons with their casts. Only out of combat.
---@param bar AddonBar
---@param next AddonNextCast
---@param side string "TOP" or "BOTTOM"
---@return number width
---@return number height
---@return Frame? urgent what the glow goes round
local function LayOut(bar, next, side)
    local pally = bar.pally
    local key = Addon.me and Addon.me.aura
    local aura, fury = Addon:OwnAuraSpell(), Addon:FurySpell()
    local slot = Put(pally.fury, 0, side, fury ~= nil and Parts.HasOwn("fury"))
    Parts.SetCast(pally.fury.frame, "1", fury, fury and "player")
    pally.fury.frame:SetAttribute("spell2", fury)
    slot = Put(pally.aura, slot, side, Parts.HasOwn("aura"))
    Parts.SetCast(pally.aura.frame, "1", aura, aura and "player")
    pally.aura.icon:SetTexture(key and Addon.GiftIcon(Addon.auraDefs[key]) or nil)
    slot = Put(pally.seal, slot, side, Parts.DressSeal(pally.seal) and Parts.HasOwn("seal"))
    local urgent = next.own and Parts.HasOwn(next.own) and pally[next.own].spot or nil --[[@as Frame?]]

    local leftward = (Addon.db.profile.barPlace.point or ""):find("RIGHT$") ~= nil
    pally.count = 0
    for _, row in ipairs(Addon.coverage.rows) do
        local cell = row.first
        if cell then
            pally.count = pally.count + 1
            local class = pally.classes[pally.count]
            if not class then
                class = NewClass(pally.frame)
                pally.classes[pally.count] = class
            end
            slot = Put(class, slot, side, true)
            class.class, class.key = row.class, cell.key
            Addon.SetClassIcon(class.badge, row.class)
            class.icon:SetTexture(Addon.GiftIcon(Addon.blessingDefs[cell.key]))
            Parts.SetCasts(class.frame, cell.left, cell.plain, cell.target and cell.target.unit)
            LayOutPlayers(class, side, leftward)
            if cell == next.cell then urgent = class.spot end
        end
    end
    for index = pally.count + 1, #pally.classes do
        pally.classes[index].frame:Hide()
        pally.classes[index].foldout:Hide()
    end

    local stranger, social = Addon.stranger, pally.social
    slot = Put(social, slot, side, stranger ~= nil)
    Parts.SetStrangerCast(social.frame, "1", stranger)
    if stranger then
        social.icon:SetTexture(Addon.GiftIcon(Addon.blessingDefs[stranger.key]))
        Parts.SetName(social.name, stranger.name, stranger.class)
        Parts.Paint(social, status.none, not stranger.flags)
    end
    -- Empty with yours on a bar of their own and nobody to bless.
    return WIDTH, math.max(slot * STEP - GAP, 1), urgent
end

---Colours the buttons and writes their numbers and times.
---@param bar AddonBar
local function Colour(bar)
    local pally = bar.pally
    local aura = Addon:OwnStatus(Addon.me and Addon.me.aura, true)
    Parts.Paint(pally.aura, aura, pally.aura.frame:GetAttribute("spell1") ~= nil)
    local fury, expires = Addon:OwnStatus("fury", Addon:WantsFury())
    Parts.Paint(pally.fury, fury, true)
    pally.fury.time:SetText(expires and Addon.TimeLeft(expires) or "")
    Casts.Count()
    for index = 1, pally.count do
        local class = pally.classes[index]
        local row = Addon.coverage.pool[class.class]
        Parts.Paint(class, Casts.RowState(row), class.frame:GetAttribute("spell2") ~= nil)
        class.count:SetText(row.due > 0 and tostring(row.due) or "")
        class.time:SetText(row.expires and Addon.TimeLeft(row.expires) or "")
        for place = 1, class.shown do
            local button = class.players[place]
            local state, ends = Casts.StateOf(Addon.memberByName[button.member.name], button.key)
            Parts.Paint(button, state, button.frame:GetAttribute("spell2") ~= nil)
            button.time:SetText(ends and Addon.TimeLeft(ends) or "")
        end
    end
end

---The first class's button that casts, for the tour.
---@param bar AddonBar
---@return Frame?
local function FirstCasting(bar)
    for _, class in ipairs(bar.pally.classes) do
        if class.frame:IsVisible() and class.frame:GetAttribute("spell1") then return class.frame end
    end
end

---Takes away who was offered outside the group.
---@param bar AddonBar
local function DropStranger(bar)
    bar.pally.social.frame:Hide()
end

Parts.looks[Addon.barLooks.pallypower] =
    { Make = Make, LayOut = LayOut, Colour = Colour, FirstCasting = FirstCasting, DropStranger = DropStranger }
