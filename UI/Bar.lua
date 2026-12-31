local _, ns = ...

-- The bar: your own aura and Righteous Fury, and next to them the matrix as small squares that cast,
-- whole or only what you give. It grows up or down from your own row, away from the edge it is near.
-- After the classes, if you want, how the group does for flasks and food, and a letter to the other paladins.
-- Left-click on a square of yours gives the class its blessing, right-click the one player who needs
-- it most; a key does the most urgent thing. The game allows no change to a casting button in combat,
-- so then only colours and texts follow.

---@type Addon
local Addon = ns
local L = Addon.L
local Skin = Addon.Skin
local status = Addon.status
local barModes, barStyles, growModes, growSides = Addon.barModes, Addon.barStyles, Addon.growModes, Addon.growSides

local GAP, HANDLE, LABEL_WIDTH, PAD = 2, 14, 34, 3
local MOVER_WIDTH, MOVER_HEIGHT = 120, 40
---@type LibPutItThereWay[]
local MOVER_WAYS = { "elvui", "ellesmere" }
local SUPPLIES = { "flask", "food" }
local DEFAULT_PLACE = { point = "CENTER", x = 260, y = -120 }
local FADE_DELAY, FADE_TIME = 1, 0.5 -- seconds
local RUNNING_OUT = 100 -- how much less it counts that somebody's blessing runs out than that it is gone
local HIDDEN = 10000 -- the same for somebody out of sight: less than one in sight, however large the raid
local DARK = 0.4 -- an icon whose square casts nothing, as dark as an unusable one on an action bar

---Opens the tooltip of the square under the mouse; nil when it is on none.
---@type fun()?
local ShowHovered

---Lets the bar fade out while nothing on it asks for you, and has it back at once when something does.
---@param over boolean the mouse is on it, or it is held
local function UpdateFade(over)
    local bar = Addon.bar
    local calm = bar.calm and not over and not bar.own.social.frame:IsShown()
    local faded = Addon.db.profile.barFade and calm and bar.frame:IsVisible() --[[@as boolean]]
    if faded == bar.faded then return end
    bar.faded = faded
    if faded then
        bar.fade:Play()
    else
        bar.fade:Stop()
        bar.frame:SetAlpha(1)
    end
end

---The bar's way out: a moment after the mouse left it or the last cast landed.
---@param frame Frame
---@return AnimationGroup
local function NewFade(frame)
    local group = frame:CreateAnimationGroup()
    group:SetToFinalAlpha(true)
    local alpha = group:CreateAnimation("Alpha")
    alpha:SetFromAlpha(1)
    alpha:SetToAlpha(0)
    alpha:SetStartDelay(FADE_DELAY)
    alpha:SetDuration(FADE_TIME)
    return group
end

---Lets the handle at the bar's corner be seen while the mouse is on either, out of combat and unless
---locked. Unseen it is still there, or it would not notice the mouse, but clicks go through it. It stays
---while it is held: the mouse may leave it before the game calls that a drag. The tour shows it without a
---mouse, also while locked.
local function UpdateHandle()
    local bar = Addon.bar
    local unlocked = bar.touring or not Addon.db.profile.barLocked
    local usable = unlocked and not InCombatLockdown()
    local held = bar.touring or bar.held or bar.moving
    local over = held or bar.frame:IsMouseOver() or bar.handle:IsMouseOver()
    local seen = usable and over
    bar.handle:SetShown(usable)
    bar.handle:SetAlpha(seen and 1 or 0)
    bar.handle:SetMouseClickEnabled(seen)
    UpdateFade(over)
end

---The mouse left a part of the bar.
local function OnLeave()
    ShowHovered = nil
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
    button:SetScript("PreClick", Addon.NoteAim)
    return button
end

---Makes a square or a row as large as the settings say.
---@param part AddonSquare|AddonRowFrame
---@param width number
---@param height number
---@return boolean changed its place has to follow
local function Resize(part, width, height)
    if part.width == width and part.height == height then return false end
    part.width, part.height = width, height
    part.frame:SetSize(width, height)
    return true
end

---Makes a square as large as the settings say, its icon cropped to it.
---@param square AddonSquare
---@param width number
---@param height number
---@return boolean changed its place has to follow
local function ResizeSquare(square, width, height)
    if not Resize(square, width, height) then return false end
    Skin.CropTo(square.icon, width, height)
    return true
end

---A square without a size yet.
---@param parent Frame
---@param ShowTooltip fun()
---@param plain boolean? it casts nothing
---@return AddonSquare
local function NewSquare(parent, ShowTooltip, plain)
    local frame = plain and CreateFrame("Button", nil, parent, "BackdropTemplate") --[[@as Button]]
        or NewCaster(nil, parent, "SecureActionButtonTemplate,BackdropTemplate")
    Skin.Box(frame)
    local square = { frame = frame } --[[@as AddonSquare]]
    square.icon = frame:CreateTexture(nil, "ARTWORK")
    square.icon:SetPoint("TOPLEFT", 1, -1)
    square.icon:SetPoint("BOTTOMRIGHT", -1, 1)
    -- The colour lies over the icon.
    square.fill = frame:CreateTexture(nil, "ARTWORK", nil, 1)
    square.fill:SetPoint("TOPLEFT", 1, -1)
    square.fill:SetPoint("BOTTOMRIGHT", -1, 1)
    frame:SetScript("OnEnter", function()
        ShowHovered = ShowTooltip
        ShowTooltip()
        UpdateHandle()
    end)
    frame:SetScript("OnLeave", OnLeave)
    return square
end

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

---Your aura's state, or Righteous Fury's, in the tooltip of its square.
---@param state string
---@param expires number?
local function AddOwnState(state, expires)
    local text = expires and Addon.TimeLeft(expires)
        or state == status.unknown and L.STATE_UNKNOWN
        or (state == status.good or state == status.some) and L.STATE_HAS
        or L.STATE_MISSING
    GameTooltip:AddLine(text, 1, 1, 1)
end

---The squares before the classes: your own aura and Righteous Fury, with its time left beside it, and the
---number of your symbols. The rest of that row opens the window.
---@param bar Frame
---@return AddonOwnRow
local function NewOwnRow(bar)
    local own = {} --[[@as AddonOwnRow]]
    own.aura = NewSquare(bar, function()
        local key = Addon.me and Addon.me.aura
        Addon.OpenTooltip(own.aura.frame, key and Addon.AuraName(key) or L.OWN_AURA_NONE)
        if key then
            AddOwnState(Addon:OwnStatus(key, true))
            Addon.AddHint(L.OWN_AURA_HINT)
        end
        GameTooltip:Show()
    end)
    own.fury = NewSquare(bar, function()
        local state, expires = Addon:OwnStatus("fury", Addon:WantsFury())
        Addon.OpenTooltip(own.fury.frame, C_Spell.GetSpellName(Addon.RIGHTEOUS_FURY) or "")
        AddOwnState(state, expires)
        if state == status.some then GameTooltip:AddLine(L.OWN_FURY_EXTRA, 1, 0.8, 0.2, true) end
        Addon.AddHint(L.OWN_FURY_HINT)
        GameTooltip:Show()
    end)
    own.fury.frame:SetPoint("LEFT", own.aura.frame, "RIGHT", GAP, 0)
    own.fury.frame:SetAttribute("type2", "cancelaura")
    own.label = Skin.Text(bar)
    own.label:SetPoint("LEFT", own.fury.frame, "RIGHT", 4, 0)
    local rest = CreateFrame("Button", nil, bar) --[[@as Button]]
    rest:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    ---@param _ Frame
    ---@param button string
    rest:SetScript("OnClick", function(_, button)
        if button == "LeftButton" then
            Addon:GoToSymbols()
        else
            Addon:ToggleWindow()
        end
    end)
    own.symbols = Skin.Text(bar)
    rest:SetScript("OnEnter", function()
        Addon.OpenTooltip(rest, Addon.NAME)
        local symbols = Addon:Symbols()
        if symbols then
            GameTooltip:AddLine(L.SYMBOLS:format(symbols), 1, 1, 1)
            Addon.AddHint(L.OWN_SYMBOLS_HINT)
        end
        Addon.AddHint(L.OWN_REST_HINT)
        GameTooltip:Show()
        UpdateHandle()
    end)
    rest:SetScript("OnLeave", OnLeave)
    own.rest = rest
    own.social = NewSquare(bar, function()
        local stranger = Addon.stranger
        if not stranger then return end
        local title = L.SOCIAL_TITLE:format(Addon.BlessingName(stranger.key), stranger.name)
        Addon.OpenTooltip(own.social.frame, title)
        local why = stranger.flags and L.SOCIAL_FLAGS or stranger.till and L.SOCIAL_GIFT or L.SOCIAL_STRANGER
        GameTooltip:AddLine(why, 1, 1, 1)
        Addon.AddHint(stranger.flags and L.SOCIAL_FLAGS_HINT or L.SOCIAL_HINT)
        GameTooltip:Show()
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
    local symbols = Addon:Symbols()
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
    for _, frame in ipairs({ own.aura.frame, own.rest, own.social.frame }) do
        frame:ClearAllPoints()
    end
    own.aura.frame:SetPoint(left, PAD, inward * PAD)
    own.rest:SetPoint(left, own.fury.frame, right, GAP, 0)
    own.rest:SetPoint(right, -PAD, inward * PAD)
    own.social.frame:SetPoint(right, -PAD, inward * PAD)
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
    local frame = CreateFrame("Frame", nil, bar.frame)
    local row = { frame = frame, cells = {} } --[[@as AddonRowFrame]]
    row.icon = frame:CreateTexture(nil, "ARTWORK")
    row.icon:SetPoint("CENTER")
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

---The player of a class who needs your blessing most: one without it, else the first to run out. Who was
---out of sight comes after all others who need it.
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
                if Addon.OutOfSight(member.unit) then
                    expires = math.max(expires, GetTime() + Addon:BlessingLasting(member, key))
                end
                if not best or expires < bestExpires then
                    best, bestSpell, bestExpires = member, spell, expires
                end
            end
        end
    end
    return best, bestSpell
end

---Whether a player misses your blessing now, or has it for too short.
---@param member AddonMember
---@param key string
---@return boolean
local function IsDue(member, key)
    return not Addon.Coverage.Has(Addon.buffs[member.name], key, GetTime() + Addon:BlessingLasting(member, key))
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
    frame:SetAttribute("macrotext" .. suffix, nil)
end

---Sets a button to bless somebody outside the group: on their unit, or by a macro that targets them by
---name. Nothing for who would get you flagged for PvP.
---@param frame Button
---@param suffix string
---@param stranger AddonStranger?
local function SetStrangerCast(frame, suffix, stranger)
    local casts = stranger and not stranger.flags
    frame:SetAttribute("type" .. suffix, casts and (stranger.unit and "spell" or "macro") or nil)
    frame:SetAttribute("spell" .. suffix, casts and stranger.spell or nil)
    frame:SetAttribute("unit" .. suffix, casts and stranger.unit or nil)
    frame:SetAttribute("macrotext" .. suffix, casts and not stranger.unit and Addon.StrangerMacro(stranger) or nil)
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
    local greater = member and Addon:WantsGreater(square.class, square.key) and Addon:CastFor(square.key, member, true)
    local unit = member and member.unit
    SetCast(square.frame, "1", greater or plain, unit)
    SetCast(square.frame, "2", plain, unit)
    return member
end

---Colours a square, its icon dark when it casts nothing.
---@param square AddonSquare
---@param state string
---@param casts boolean
local function Paint(square, state, casts)
    local color = Addon.STATUS_COLORS[state]
    square.fill:SetColorTexture(color[1], color[2], color[3], color[4])
    local light = casts and 1 or DARK
    square.icon:SetVertexColor(light, light, light)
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

---How many players need a blessing of yours: they miss it, or have it for too short.
---@param data AddonCell
---@return number
local function Needing(data)
    return data.total - data.have - data.unknown + Addon:CountShort(data.class, data.key)
end

---How much less a class counts for whom its square would bless: behind every class with somebody without the
---blessing when they still have it, and behind every class with somebody in sight when they are not.
---@param member AddonMember
---@param key string
---@return number
local function Behind(member, key)
    local less = Addon.OutOfSight(member.unit) and HIDDEN or 1
    return Addon.Coverage.Has(Addon.buffs[member.name], key, GetTime()) and less * RUNNING_OUT or less
end

---Gives your own squares their size and casts. Returns the one that needs a click now.
---@param own AddonOwnRow
---@param width number
---@param height number
---@return AddonSquare?
local function LayOutOwn(own, width, height)
    ResizeSquare(own.aura, width, height)
    ResizeSquare(own.fury, width, height)
    own.rest:SetHeight(height)
    local key = Addon.me and Addon.me.aura
    local aura, fury = Addon:OwnAuraSpell(), Addon:FurySpell()
    SetCast(own.aura.frame, "1", aura, aura and "player")
    own.aura.icon:SetTexture(key and Addon.GiftIcon(Addon.auraDefs[key]) or nil)
    Skin.Border(own.aura.frame, aura ~= nil)
    SetCast(own.fury.frame, "1", fury, fury and "player")
    own.fury.frame:SetAttribute("spell2", fury)
    own.fury.icon:SetTexture(C_Spell.GetSpellTexture(Addon.RIGHTEOUS_FURY))
    Skin.Border(own.fury.frame, true)
    own.fury.frame:SetShown(fury ~= nil)
    if aura and Addon:OwnDue(key, true) then return own.aura end
    if fury and Addon:OwnDue("fury", Addon:WantsFury()) then return own.fury end
    return nil
end

---Gives the square for somebody outside the group its cast, or hides it when there is nobody. Who would
---get you flagged for PvP gets a dark one without a cast.
---@param square AddonSquare
---@param width number
---@param height number
local function LayOutSocial(square, width, height)
    ResizeSquare(square, width, height)
    Addon:FindStranger()
    local stranger, frame = Addon.stranger, square.frame
    frame:SetShown(stranger ~= nil)
    if not stranger then return end
    local casts = not stranger.flags
    SetStrangerCast(frame, "1", stranger)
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
    local x, y = PAD + before * (width + GAP), PAD + (1 + bar.count) * (height + GAP)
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
    local own = width
    if bar.own.fury.frame:IsShown() then own = own + step + text end
    if Addon:Symbols() then own = own + LABEL_WIDTH end
    if Addon:OffersStrangers() then own = own + step end
    return 2 * PAD + math.max(own, width + widest * step + text)
end

---Takes the glow off before its square changes size: it keeps the size it was made at. On a hidden
---square it goes at once, without fading.
---@param bar AddonBar
local function DropGlow(bar)
    local frame = bar.glowing
    if not frame then return end
    frame:Hide()
    local glow = LibStub("LibButtonGlow-1.0") --[[@as AddonLibButtonGlow]]
    glow.HideOverlayGlow(frame)
    frame:Show()
    bar.glowing = nil
end

---Lays out the rows and gives the squares their casts. Only out of combat.
---@param bar AddonBar
local function LayOut(bar)
    local profile = Addon.db.profile
    local width = profile.barSize --[[@as number]]
    local height = profile.barKeepRatio and width or profile.barHeight --[[@as number]]
    local stepX, stepY = width + GAP, height + GAP
    if bar.own.aura.width ~= width or bar.own.aura.height ~= height then DropGlow(bar) end
    LayOutSocial(bar.own.social, width, height)
    local mine = LayOutOwn(bar.own, width, height)
    ---@type AddonSquare?, string?, number
    local urgent, unit, most = mine, mine and "player", mine and math.huge or 0
    local side = (profile.barPlace.point or ""):find("^BOTTOM") and "BOTTOM" or "TOP"
    local inward = side == "BOTTOM" and 1 or -1
    if bar.side ~= side then
        bar.side = side
        PlaceOwn(bar.own, side, inward)
    end
    local mineOnly = profile.barMine --[[@as boolean]]
    local shown, widest = RowsToShow(mineOnly)
    bar.count = #shown
    -- Nothing of yours is missing, also with who is out of reach now.
    bar.calm = mine == nil
    for index, data in ipairs(shown) do
        local row = bar.rows[index]
        if not row then
            row = NewRow(bar)
            bar.rows[index] = row
        end
        if Resize(row, width, height) or row.side ~= side then
            row.side = side
            row.frame:ClearAllPoints()
            row.frame:SetPoint(side .. "LEFT", PAD, inward * (PAD + index * stepY))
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
            local member = SetCasts(square, cell.mine)
            Skin.Border(square.frame, cell.mine)
            square.frame:Show()
            local needing = cell.mine and Needing(cell) or 0
            if needing > 0 then bar.calm = false end
            if member then needing = needing / Behind(member, key) end
            -- Not for who has it already, when all who need it are out of reach.
            if member and needing > most and IsDue(member, key) then
                urgent, unit, most = square, member.unit, needing
            end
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
    local lines = 1 + bar.count + (last > 0 and 1 or 0)
    bar.frame:SetSize(WidthFor(bar, widest, width), 2 * PAD - GAP + lines * stepY)

    local spell = urgent and urgent.frame:GetAttribute("spell1") --[[@as string?]]
    -- With nothing for the group, the key blesses who the square for outside the group offers.
    bar.blessesStranger = not spell and Addon.stranger ~= nil
    if bar.blessesStranger then
        SetStrangerCast(bar.bless, "", Addon.stranger)
    else
        SetCast(bar.bless, "", spell, unit)
    end
    Addon:BorrowKeys(spell, unit)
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

---How solid the settings want the bar's background; nil for as solid as the window's.
---@return number?
local function Solidity()
    local profile = Addon.db.profile
    local style = profile.barStyle --[[@as string]]
    if style == barStyles.transparent then return 0 end
    return style == barStyles.translucent and profile.barAlpha --[[@as number]] or nil
end

---Puts the bar at its saved place, and its handle at the corner it grows from: outside it, above when it
---grows down and below when it grows up, so the bar hangs from it.
---@param bar AddonBar
local function Anchor(bar)
    local saved = Addon.db.profile.barPlace --[[@as AddonPlace]]
    local point = saved.point or DEFAULT_PLACE.point
    bar.frame:ClearAllPoints()
    if bar.holder then
        bar.frame:SetPoint(point, bar.holder, point)
    else
        bar.frame:SetPoint(point, UIParent, point, saved.x or DEFAULT_PLACE.x, saved.y or DEFAULT_PLACE.y)
    end
    local up = point:find("^BOTTOM") ~= nil
    local side = point:find("RIGHT$") and "RIGHT" or "LEFT"
    bar.handle:ClearAllPoints()
    if up then
        bar.handle:SetPoint("TOP" .. side, bar.frame, "BOTTOM" .. side)
        bar.frame:SetClampRectInsets(0, 0, 0, -HANDLE)
    else
        bar.handle:SetPoint("BOTTOM" .. side, bar.frame, "TOP" .. side)
        bar.frame:SetClampRectInsets(0, 0, HANDLE, 0)
    end
end

---Puts the bar at its saved place and scale, with the background the settings want.
---@param bar AddonBar
local function Place(bar)
    Skin.Panel(bar.frame, Solidity())
    bar.frame:SetScale(Addon.db.profile.barScale)
    Anchor(bar)
    bar.placed = true
end

---The corner the bar hangs from, for a point x, y of it on a screen wide by high, and saves it with the
---settings it was found for: it grows up in the lower half and wider to the left in the right half, unless
---the settings say.
---@param x number
---@param y number
---@param wide number
---@param high number
---@return boolean up, boolean onRight
local function Corner(x, y, wide, high)
    local profile = Addon.db.profile
    local mode = profile.barGrow --[[@as string]]
    local side = profile.barGrowSide --[[@as string]]
    local up = mode == growModes.up or mode == growModes.auto and y < high / 2
    local onRight = side == growSides.left or side == growSides.auto and x > wide / 2
    local saved = profile.barPlace --[[@as AddonPlace]]
    saved.grow, saved.side = mode, side
    saved.point = (up and "BOTTOM" or "TOP") .. (onRight and "RIGHT" or "LEFT")
    return up, onRight
end

---Saves the bar's place anew where it is now, by the corner it must grow from: the side your own row is
---on, up in the lower half of the screen unless the settings say, and the edge it is nearest to. With
---a mover, by where that is.
---@param bar AddonBar
local function Pin(bar)
    local profile = Addon.db.profile
    local frame = bar.holder or bar.frame
    local left, right, top, bottom = frame:GetLeft(), frame:GetRight(), frame:GetTop(), frame:GetBottom()
    if not left or not right or not top or not bottom then return end
    local scale = profile.barScale --[[@as number]]
    if bar.holder then
        left, right, top, bottom = left / scale, right / scale, top / scale, bottom / scale
    end
    -- As large as the screen is in the bar's own scale.
    local wide, high = UIParent:GetWidth() / scale, UIParent:GetHeight() / scale
    local up, onRight = Corner((left + right) / 2, (top + bottom) / 2, wide, high)
    local saved = profile.barPlace --[[@as AddonPlace]]
    saved.x = onRight and right - wide or left
    saved.y = up and bottom or top - high
    Place(bar)
    LayOut(bar)
end

---Where the mover starts: where the settings have the bar, in the screen's scale.
---@return LibPutItThereSpot
local function Start()
    local profile = Addon.db.profile
    local saved, scale =
        profile.barPlace, --[[@as AddonPlace]]
        profile.barScale --[[@as number]]
    return {
        point = (saved.point or DEFAULT_PLACE.point) --[[@as FramePoint]],
        x = (saved.x or DEFAULT_PLACE.x) * scale,
        y = (saved.y or DEFAULT_PLACE.y) * scale,
    }
end

---Whether ElvUI's or EllesmereUI's mover moves the bar, and not its handle.
---@return boolean
function Addon.BarHasMover()
    return Addon.bar.holder ~= nil
end

---Whether the settings want the bar here.
---@return boolean
function Addon:BarInUse()
    local mode = self.db.profile.bar
    return self.me ~= nil
        and self:Blesses() == true
        and (mode == barModes.always or mode == barModes.group and IsInGroup())
end

---Whether the bar should show. Hidden outside a group, it still comes up for who gave you something.
---@return boolean
function Addon:BarWanted()
    if self.bar.touring or self:BarInUse() then return true end
    if self.db.profile.bar == barModes.never or not self.me or not self:Blesses() then return false end
    return self.stranger ~= nil and self.stranger.till ~= nil
end

---Shows the bar and its handle for the tour, whatever the settings say, or no longer. At once, with what
---was just handed out.
---@param on boolean
function Addon:TourBar(on)
    self.bar.touring = on
    self:Refresh()
end

---Without the blessings: nothing on the bar, and nothing for the keys to cast.
---@param bar AddonBar
local function PutAway(bar)
    if InCombatLockdown() then return end
    bar.frame:Hide()
    Addon.stranger, bar.blessesStranger = nil, false
    SetCast(bar.bless, "", nil, nil)
    Addon:BorrowKeys(nil, nil)
end

function Addon:UpdateBar()
    local bar = self.bar
    if not self:Blesses() then
        PutAway(bar)
        return
    end
    if not InCombatLockdown() then
        if bar.moverStale then
            bar.moverStale = false
            bar.mover:Use(nil, Start())
        end
        if not bar.placed then Place(bar) end
        LayOut(bar)
        bar.frame:SetShown(self:BarWanted())
        -- Hidden it may be without its rows yet.
        local profile, saved = self.db.profile, self.db.profile.barPlace --[[@as AddonPlace]]
        local turned = saved.grow ~= profile.barGrow or saved.side ~= profile.barGrowSide
        if bar.frame:IsShown() and turned then Pin(bar) end
    end
    Colour(bar)
    if ShowHovered then ShowHovered() end
    UpdateHandle()
end

---Moves the bar along with the mouse, which holds the handle by its middle. The bar turns over as the
---mouse crosses the middle of the screen: it grows up in the lower half unless the settings say, and
---hangs to the right in the right half, so it always stays away from the nearest edges.
---@param bar AddonBar
local function FollowMouse(bar)
    local profile = Addon.db.profile
    local scale = profile.barScale --[[@as number]]
    local x, y = GetCursorPosition()
    local per = UIParent:GetEffectiveScale() * scale
    x, y = x / per, y / per
    -- As large as the screen is in the bar's own scale.
    local wide, high = UIParent:GetWidth() / scale, UIParent:GetHeight() / scale
    local saved = profile.barPlace --[[@as AddonPlace]]
    local before = saved.point
    local up, onRight = Corner(x, y, wide, high)
    local turned = saved.point ~= before
    -- The corner the handle hangs from, half a handle away from its middle.
    local half = HANDLE / 2
    x, y = x + (onRight and half or -half), y + (up and half or -half)
    saved.x = onRight and x - wide or x
    saved.y = up and y or y - high
    Anchor(bar)
    if turned then LayOut(bar) end
end

---The handle drags the bar.
---@param bar AddonBar
local function UseDragging(bar)
    bar.handle:RegisterForDrag("LeftButton")
    bar.handle:SetScript("OnDragStart", function()
        -- Without the button down nothing would end it, and the bar would hang on the mouse.
        local unlocked = bar.touring or not Addon.db.profile.barLocked
        if not bar.held or not unlocked or bar.holder or InCombatLockdown() then return end
        bar.moving = true
        bar.handle:SetScript("OnUpdate", function()
            FollowMouse(bar)
        end)
    end)
    local function LetGo()
        bar.held = false
        if not bar.moving then return end
        bar.moving = false
        bar.handle:SetScript("OnUpdate", nil)
        Addon:BarMoved()
        Addon.tour:Did(Addon.tourSteps.drag)
    end
    bar.handle:SetScript("OnDragStop", LetGo)
    ---@param _ Frame
    ---@param button string
    bar.handle:SetScript("OnMouseDown", function(_, button)
        bar.held = button == "LeftButton"
    end)
    bar.handle:SetScript("OnMouseUp", function()
        LetGo()
        UpdateHandle()
    end)
    -- Just before combat locks the bar, or it would hang on the mouse.
    Addon:RegisterEvent("PLAYER_REGEN_DISABLED", function()
        LetGo()
        bar.handle:Hide()
        Addon.EndReadyCheck()
        -- Until after the fight: it could not follow another target.
        Addon.stranger = nil
        bar.own.social.frame:Hide()
        bar.frame:SetShown(Addon:BarWanted())
        bar.calm = false
        UpdateFade(false)
        Addon.GiveKeysBack()
        Addon.HideHint()
    end)
end

---With ElvUI or EllesmereUI, a mover of its own moves the bar among its other frames, and the handle becomes
---a paperclip that turns their move mode on, or off again: with ElvUI for this mover alone. The mover moves a
---frame of its size, starting where the bar was; the bar hangs from that frame's corner the settings and the
---half of the screen it is in say. BlizzMove and Edit Mode have no part in it: the handle does as much.
---@param bar AddonBar
local function UseMover(bar)
    local lib = LibStub("LibPutItThere-1.0") --[[@as LibPutItThere]]
    local place = lib:New({
        frame = bar.frame,
        key = Addon.Global("BarMover"),
        addon = Addon.NAME,
        title = Addon.NAME,
        ways = MOVER_WAYS,
        width = MOVER_WIDTH,
        height = MOVER_HEIGHT,
        default = Start(),
        ---@param spot string
        ---@return LibPutItThereSpot?
        get = function(spot)
            return Addon.db.profile.barSpots[spot] --[[@as LibPutItThereSpot?]]
        end,
        ---@param spot string
        ---@param where LibPutItThereSpot?
        set = function(spot, where)
            Addon.db.profile.barSpots[spot] = where
        end,
        ---@param holder Frame
        hang = function(holder)
            bar.holder = holder
        end,
        onMoved = function()
            -- Turned over anew, at once or after combat.
            Addon.db.profile.barPlace.grow = nil
            Addon:BarMoved()
        end,
    })
    bar.mover = place
    place:Use()
    if not place.way then return end
    for _, dot in ipairs(bar.grip) do
        dot:Hide()
    end
    local clip = bar.handle:CreateTexture(nil, "OVERLAY")
    clip:SetTexture(Skin.ART .. "paperclip")
    clip:SetPoint("TOPLEFT", -2, 2)
    clip:SetPoint("BOTTOMRIGHT", 2, -2)
    bar.clip = clip
end

---The addon that moves the bar and how to see all it moves, for a text; nil when the handle does.
---@return string? name
---@return string? how
function Addon.BarMover()
    local way = Addon.bar.mover.way
    if not way then return end
    local lib = LibStub("LibPutItThere-1.0") --[[@as LibPutItThere]]
    return lib.names[way], way == "elvui" and "/moveui" or "Unlock Mode"
end

function Addon:SetupBar()
    local frame = CreateFrame("Frame", self.Global("Bar"), UIParent, "BackdropTemplate")
    frame:SetFrameStrata("MEDIUM")
    -- With room on the screen for the handle: Anchor says on which side.
    frame:SetClampedToScreen(true)
    frame:Hide()
    -- Only to see the mouse come and go: clicks between the squares go through.
    frame:SetScript("OnEnter", UpdateHandle)
    frame:SetScript("OnLeave", OnLeave)
    frame:SetMouseClickEnabled(false)
    frame:SetMouseMotionEnabled(true)

    local handle = CreateFrame("Button", nil, frame, "BackdropTemplate") --[[@as Button]]
    Skin.Panel(handle)
    handle:SetSize(HANDLE, HANDLE)
    handle:Hide()
    handle:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    ---@param _ Frame
    ---@param button string
    handle:SetScript("OnClick", function(_, button)
        local bar = self.bar
        if bar.holder and button == "LeftButton" then
            bar.mover:Toggle()
        else
            self:Launch(button)
        end
    end)
    handle:SetScript("OnEnter", function()
        self.OpenTooltip(handle, self.NAME)
        local mover = self.BarMover()
        self.AddHint(mover and L.BAR_HANDLE_MOVER:format(mover) or L.BAR_HANDLE)
        GameTooltip:Show()
        UpdateHandle()
    end)
    handle:SetScript("OnLeave", OnLeave)

    -- The key's button: shown, or the game would not click it, but without a size.
    local bless = NewCaster(self.Global("Bless"), UIParent, "SecureActionButtonTemplate")
    bless:SetScript("PostClick", function()
        if self.bar.blessesStranger then self:StrangerClicked("LeftButton", true) end
    end)
    local header = self.NAME:upper()
    _G["BINDING_HEADER_" .. header] = self.NAME
    _G["BINDING_NAME_CLICK " .. self.Global("Bless") .. ":LeftButton"] = L.BINDING_BLESS
    -- A key to move the bar: its mover on and off, or else the lock.
    local move = CreateFrame("Button", self.Global("Move"), UIParent)
    move:SetScript("OnClick", function()
        if self.bar.holder then
            self.bar.mover:Toggle()
        else
            self.db.profile.barLocked = not self.db.profile.barLocked
            self:UpdateBar()
        end
    end)
    _G["BINDING_NAME_CLICK " .. self.Global("Move") .. ":LeftButton"] = L.BAR_MOVE

    local bar = {
        frame = frame,
        handle = handle,
        grip = Skin.Grip(handle),
        fade = NewFade(frame),
        calm = false,
        faded = false,
        bless = bless,
        own = NewOwnRow(frame),
        supplies = NewSupplies(frame),
        letter = NewLetter(frame),
        rows = {},
        count = 0,
        placed = false,
        held = false,
        moving = false,
        touring = false,
        moverStale = false,
    } --[[@as AddonBar]]
    self.bar = bar
    UseDragging(bar)
    UseMover(bar)
end
