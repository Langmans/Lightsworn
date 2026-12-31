local _, ns = ...

-- The bar: its place, its handle and mover, when it shows and fades, the button of the key, and which of its looks
-- is on it. The looks are in BarSlim.lua, BarPally.lua and BarComplete.lua; who is next is in BarCasts.lua. The game
-- allows no change to a casting button in combat, so then only colours and texts follow.

---@type Addon
local Addon = ns
local L = Addon.L
local Skin = Addon.Skin
local Parts, Casts = Addon.BarParts, Addon.BarCasts
local barModes, barStyles, growModes, growSides = Addon.barModes, Addon.barStyles, Addon.growModes, Addon.growSides

local HANDLE = 14
local MOVER_WIDTH, MOVER_HEIGHT = 120, 40
---@type LibPutItThereWay[]
local MOVER_WAYS = { "elvui", "ellesmere" }
local DEFAULT_PLACE = { point = "CENTER", x = 260, y = -120 }
local FADE_DELAY, FADE_TIME = 1, 0.5 -- seconds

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

---Puts the look of the settings on the bar, made the first time, and the one before it out of sight.
---@param bar AddonBar
---@return AddonBarLook
local function UseLook(bar)
    local look = Addon.db.profile.barLook --[[@as string]]
    local parts = Parts.looks[look]
    if bar.look == look then return parts end
    Parts.DropGlow(bar)
    if bar.look then bar.frames[bar.look]:Hide() end
    bar.look = look
    if not bar.frames[look] then
        -- The game's own handlers reach only a frame that is protected itself.
        local frame = CreateFrame("Frame", nil, bar.frame, "SecureHandlerBaseTemplate")
        frame:SetAllPoints()
        bar.frames[look] = frame
        parts.Make(bar, frame)
    end
    bar.frames[look]:Show()
    return parts
end

---Lays out the bar and gives its buttons, and the key's, their casts. Only out of combat.
---@param bar AddonBar
local function LayOut(bar)
    local parts = UseLook(bar)
    Addon:FindStranger()
    local next = Casts.Read()
    bar.calm = Casts.calm
    local side = (Addon.db.profile.barPlace.point or ""):find("^BOTTOM") and "BOTTOM" or "TOP"
    local width, height, urgent = parts.LayOut(bar, next, side)
    bar.frame:SetSize(width, height)

    local spell, unit = next.spell, next.unit
    -- With nothing for the group, the key blesses who the bar offers outside it.
    bar.blessesStranger = not spell and Addon.stranger ~= nil
    if bar.blessesStranger then
        Parts.SetStrangerCast(bar.bless, "", Addon.stranger)
    else
        Parts.SetCast(bar.bless, "", spell, unit)
    end
    Addon:BorrowKeys(spell, unit)
    local glow = LibStub("LibButtonGlow-1.0") --[[@as AddonLibButtonGlow]]
    local glowing = Addon.db.profile.glow and urgent or nil --[[@as Button?]]
    if bar.glowing and bar.glowing ~= glowing then glow.HideOverlayGlow(bar.glowing) end
    if glowing and bar.glowing ~= glowing then glow.ShowOverlayGlow(glowing) end
    bar.glowing = glowing
end

---Has the bar put in place again, at once or after combat.
function Addon:BarMoved()
    self.bar.placed = false
    self:UpdateBar()
end

---How solid the settings want the bar's background; nil for as solid as the window's. Only the complete look has one:
---the others are of buttons with their own.
---@return number?
local function Solidity()
    local profile = Addon.db.profile
    if profile.barLook ~= Addon.barLooks.complete then return 0 end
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
    Parts.SetCast(bar.bless, "", nil, nil)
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
    if bar.look then Parts.looks[bar.look].Colour(bar) end
    Parts.UpdateTooltip()
    Parts.UpdateHandle()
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
        Parts.UpdateHandle()
    end)
    -- Just before combat locks the bar, or it would hang on the mouse.
    Addon:RegisterEvent("PLAYER_REGEN_DISABLED", function()
        LetGo()
        bar.handle:Hide()
        Addon.EndReadyCheck()
        -- Until after the fight: it could not follow another target.
        Addon.stranger = nil
        if bar.look then Parts.looks[bar.look].DropStranger(bar) end
        bar.frame:SetShown(Addon:BarWanted())
        bar.calm = false
        Parts.UpdateFade(false)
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
    frame:SetScript("OnEnter", Parts.UpdateHandle)
    frame:SetScript("OnLeave", Parts.OnLeave)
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
        Parts.UpdateHandle()
    end)
    handle:SetScript("OnLeave", Parts.OnLeave)

    -- The key's button: shown, or the game would not click it, but without a size.
    local bless = Parts.NewCaster(self.Global("Bless"), UIParent, "SecureActionButtonTemplate")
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
        frames = {},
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
