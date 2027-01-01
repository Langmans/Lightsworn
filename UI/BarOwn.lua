local _, ns = ...

-- What you keep on yourself: your aura, Righteous Fury, the seal for the boss and your Symbols of Kings. As part of the
-- bar the PallyPower and the complete look have them in their own way, and the slim look gets them as the row made
-- here. Apart, that row is a bar of its own for every look, with its own place and its own say on when it shows.

---@type Addon
local Addon = ns
local L = Addon.L
local Skin = Addon.Skin
local Parts = Addon.BarParts
local GAP, barModes = Parts.GAP, Addon.barModes

local SQUARE, STEP, LABEL = 28, 34, 12
local HEIGHT = SQUARE + LABEL
local DEFAULT_PLACE = { x = 260, y = -30 } -- above where the bar starts, from the middle of the screen
local ORDER = { "aura", "fury", "seal", "symbols" }
-- The setting that leaves each out.
local SETTINGS = { aura = "ownAura", fury = "ownFury", seal = "ownSeal", symbols = "ownSymbols" }

local Own = { squares = {}, held = false } --[[@as AddonOwnBar]]
Addon.ownBar = Own

---Whether the settings want one of these at all.
---@param key string
---@return boolean
function Own.Wants(key)
    return Addon.db.profile[SETTINGS[key]] --[[@as boolean]]
end

---Whether yours are on a bar of their own.
---@return boolean
function Own.IsApart()
    return Addon.db.profile.ownBar == Addon.ownBars.apart
end

---Gives each square its cast and icon, and says whether there is one to show.
---@type table<string, fun(square: AddonSquare): boolean>
local DRESS = {
    ---@param square AddonSquare
    ---@return boolean
    aura = function(square)
        local key, spell = Addon.me and Addon.me.aura, Addon:OwnAuraSpell()
        Parts.SetCast(square.frame, "1", spell, spell and "player")
        square.icon:SetTexture(key and Addon.GiftIcon(Addon.auraDefs[key]) or nil)
        return key ~= nil
    end,
    ---@param square AddonSquare
    ---@return boolean
    fury = function(square)
        local spell = Addon:FurySpell()
        Parts.SetCast(square.frame, "1", spell, spell and "player")
        square.frame:SetAttribute("spell2", spell)
        return spell ~= nil
    end,
    seal = Parts.DressSeal,
    symbols = function()
        return Addon:Symbols() ~= nil
    end,
}

---The tooltip of your symbols.
---@param owner Frame
local function ShowSymbolsTooltip(owner)
    Addon.OpenTooltip(owner, L.SYMBOLS:format(Addon:Symbols() or 0))
    Addon.AddHint(L.OWN_SYMBOLS_HINT)
    Addon.AddHint(L.OWN_REST_HINT)
    GameTooltip:Show()
end

---@param key string
---@param ShowTooltip fun(owner: Frame, hint: string?)
---@param hint string?
---@return AddonOwnSquare
local function NewSquare(key, ShowTooltip, hint)
    local square ---@type AddonOwnSquare
    square = Parts.NewSquare(Own.frame, function()
        ShowTooltip(square.frame, hint)
    end, key == "symbols") --[[@as AddonOwnSquare]]
    Parts.ResizeSquare(square, SQUARE, SQUARE)
    Skin.Border(square.frame, key ~= "symbols")
    square.label = Skin.Text(square.frame, 9)
    square.label:SetPoint("TOP", square.frame, "BOTTOM", 0, -1)
    square.label:SetWidth(STEP)
    Own.squares[key] = square
    return square
end

---Makes the squares, once: the first time out of combat, as after a reload in a fight the game allows no new ones.
local function Make()
    NewSquare("aura", Parts.ShowAuraTooltip)
    local fury = NewSquare("fury", Parts.ShowFuryTooltip, L.OWN_FURY_HINT)
    fury.icon:SetTexture(C_Spell.GetSpellTexture(Addon.RIGHTEOUS_FURY))
    fury.frame:SetAttribute("type2", "cancelaura")
    NewSquare("seal", Parts.ShowSealTooltip)
    local symbols = NewSquare("symbols", ShowSymbolsTooltip)
    symbols.icon:SetTexture(C_Item.GetItemIconByID(Addon.SYMBOL_OF_KINGS))
    symbols.frame:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    symbols.frame:SetScript("OnClick", Parts.OnSymbolsClick)
end

---Puts the squares that show next to each other. Only out of combat.
---@return number width 0 without any
local function Arrange()
    if not Own.squares.aura then Make() end
    local count = 0
    for _, key in ipairs(ORDER) do
        local square = Own.squares[key]
        -- The seal's shows and hides itself as well.
        local Dress = DRESS[key] --[[@as fun(square: AddonSquare): boolean]]
        local shown = Dress(square) and Own.Wants(key)
        square.frame:SetShown(shown)
        if shown then
            square.frame:ClearAllPoints()
            square.frame:SetPoint("TOPLEFT", count * STEP, 0)
            count = count + 1
        end
    end
    return count > 0 and count * STEP - (STEP - SQUARE) or 0
end

---Lays the row out in the slim look. Only out of combat.
---@param parent Frame
---@param side string "TOP" or "BOTTOM": where the bar starts
---@param offset number how far from there
---@return number width
---@return number height 0 without a row
function Own.LayOutIn(parent, side, offset)
    local frame = Own.frame
    local width = Own.IsApart() and 0 or Arrange()
    if width == 0 then return 0, 0 end
    if frame:GetParent() ~= parent then
        frame:SetParent(parent)
        frame:SetScale(1)
    end
    frame:SetSize(width, HEIGHT)
    frame:SetClampedToScreen(false)
    frame:ClearAllPoints()
    frame:SetPoint(side .. "LEFT", parent, side .. "LEFT", 0, side == "BOTTOM" and offset or -offset)
    Own.inLook = true
    return width, HEIGHT
end

---Where the mover starts: where the settings have the bar, in the screen's scale.
---@return LibPutItThereSpot
local function Start()
    local profile = Addon.db.profile
    local saved, scale =
        profile.ownPlace, --[[@as AddonPlace]]
        profile.barScale --[[@as number]]
    return {
        point = "CENTER",
        x = (saved.x or DEFAULT_PLACE.x) * scale,
        y = (saved.y or DEFAULT_PLACE.y) * scale,
    }
end

---With ElvUI or EllesmereUI, a mover of its own beside the bar's.
local function UseMover()
    local lib = LibStub("LibPutItThere-1.0") --[[@as LibPutItThere]]
    local place = lib:New({
        frame = Own.frame,
        key = Addon.Global("OwnBarMover"),
        addon = Addon.NAME,
        title = ("%s: %s"):format(Addon.NAME, L.OWN_BOX),
        ways = Parts.MOVER_WAYS,
        width = 4 * STEP,
        height = HEIGHT,
        default = Start(),
        ---@param spot string
        ---@return LibPutItThereSpot?
        get = function(spot)
            return Addon.db.profile.ownSpots[spot] --[[@as LibPutItThereSpot?]]
        end,
        ---@param spot string
        ---@param where LibPutItThereSpot?
        set = function(spot, where)
            Addon.db.profile.ownSpots[spot] = where
        end,
        ---@param holder Frame
        hang = function(holder)
            Own.holder = holder
        end,
    })
    Own.mover = place
    place:Use()
    if place.way then Skin.Clip(Own.handle, Own.grip) end
end

---Puts the bar at its saved place.
local function Place()
    local frame, saved = Own.frame, Addon.db.profile.ownPlace --[[@as AddonPlace]]
    if frame:GetParent() ~= UIParent then
        frame:SetParent(UIParent)
        frame:SetFrameStrata("MEDIUM")
    end
    frame:SetScale(Addon.db.profile.barScale)
    frame:SetClampedToScreen(true)
    frame:ClearAllPoints()
    if Own.holder then
        frame:SetPoint("CENTER", Own.holder, "CENTER")
    else
        frame:SetPoint("CENTER", UIParent, "CENTER", saved.x or DEFAULT_PLACE.x, saved.y or DEFAULT_PLACE.y)
    end
end

---Whether the settings want the bar of its own here.
---@return boolean
local function IsWanted()
    local mode = Addon.db.profile.ownShow
    return Addon.me ~= nil and (mode == barModes.always or mode == barModes.group and IsInGroup())
end

---Brings the squares up to date, and out of combat the place too. After the bar, whose look may have them.
function Own.Update()
    local frame = Own.frame
    if not InCombatLockdown() and not Own.held then
        if Own.IsApart() then
            Own.inLook = false
            local width = Arrange()
            if not Own.mover then
                UseMover()
            elseif Own.stale then
                Own.mover:Use(nil, Start())
            end
            Own.stale = false
            frame:SetSize(math.max(width, SQUARE), HEIGHT)
            Place()
            frame:SetShown(width > 0 and IsWanted())
        else
            frame:SetShown(Own.inLook)
        end
    end
    Own.Colour()
    Own.UpdateHandle()
end

---Colours the squares and writes what is under them.
function Own.Colour()
    local squares = Own.squares
    if not squares.aura then return end
    local aura = Addon:OwnStatus(Addon.me and Addon.me.aura, true)
    Parts.Paint(squares.aura, aura, squares.aura.frame:GetAttribute("spell1") ~= nil)
    local fury, expires = Addon:OwnStatus("fury", Addon:WantsFury())
    Parts.Paint(squares.fury, fury, true)
    squares.fury.label:SetText(expires and Addon.TimeLeft(expires) or "")
    local symbols = Addon:Symbols()
    Parts.Paint(squares.symbols, Addon.status.none, true)
    local text = Addon:SymbolsLow() and "|cffff4d4d%d|r" or "%d"
    squares.symbols.label:SetText(symbols and text:format(symbols) or "")
end

---The square that casts what is next, for the glow; nil while it doesn't show.
---@param key string "aura" or "fury"
---@return Button?
function Own.Showing(key)
    local square = Own.squares[key]
    return Own.IsApart() and Own.Wants(key) and square and square.frame or nil
end

---Hides the bar of its own: without the blessings there is none. Only out of combat.
function Own.PutAway()
    Own.frame:Hide()
end

---Lets the handle be seen while the mouse is on the bar, as the bar's own.
function Own.UpdateHandle()
    local handle = Own.handle
    local usable = Own.IsApart() and not Addon.db.profile.barLocked and not InCombatLockdown()
    local seen = usable and (Own.held or Own.frame:IsMouseOver() or handle:IsMouseOver())
    handle:SetShown(usable)
    handle:SetAlpha(seen and 1 or 0)
    handle:SetMouseClickEnabled(seen)
end

---Ends dragging, and saves the place. Also just before combat locks the bar.
function Own.LetGo()
    if not Own.held then return end
    Own.held = false
    local frame = Own.frame
    frame:StopMovingOrSizing()
    local left, right, top, bottom = frame:GetLeft(), frame:GetRight(), frame:GetTop(), frame:GetBottom()
    local saved, scale =
        Addon.db.profile.ownPlace, --[[@as AddonPlace]]
        frame:GetScale()
    saved.x = (left + right) / 2 - UIParent:GetWidth() / scale / 2
    saved.y = (top + bottom) / 2 - UIParent:GetHeight() / scale / 2
    Place()
end

function Own.Setup()
    local frame = CreateFrame("Frame", Addon.Global("OwnBar"), UIParent)
    Own.frame, Own.inLook = frame, false
    frame:SetFrameStrata("MEDIUM")
    frame:SetMovable(true)
    frame:Hide()
    frame:SetScript("OnEnter", Parts.UpdateHandle)
    frame:SetScript("OnLeave", Parts.OnLeave)
    frame:SetMouseClickEnabled(false)
    frame:SetMouseMotionEnabled(true)

    local handle = Parts.NewHandle(frame, function()
        return Own.mover
    end, L.OWN_BOX)
    handle:SetPoint("BOTTOMRIGHT", frame, "TOPLEFT", -GAP, 0)
    Own.handle, Own.grip = handle, Skin.Grip(handle)
    handle:RegisterForDrag("LeftButton")
    handle:SetScript("OnDragStart", function()
        if Own.holder or not handle:IsShown() or InCombatLockdown() then return end
        Own.held = true
        frame:StartMoving()
    end)
    handle:SetScript("OnDragStop", Own.LetGo)
end
