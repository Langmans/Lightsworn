local _, ns = ...

-- A hint near the middle of the screen, if you want it: what the next turn of the wheel, press of the
-- jump key or press of your key casts, and on whom, with the wheel or key moving beside it. Only while
-- one of those would cast something (UI/Borrow.lua says when), and never in combat.

---@type Addon
local Addon = ns
local L = Addon.L
local Skin = Addon.Skin
local modes = Addon.borrowModes

local ICON = 32
local DEFAULT_PLACE = { point = "CENTER", x = 0, y = -160 }

---@type AddonHint
local hint

---A spell's name without its rank.
---@param spell string
---@return string
local function Plain(spell)
    return (spell:gsub("%s*%(.-%)$", ""))
end

---Text in a colour.
---@param color {r: number, g: number, b: number}?
---@param text string
---@return string
local function Paint(color, text)
    if not color then return text end
    return ("|cff%02x%02x%02x%s|r"):format(color.r * 255, color.g * 255, color.b * 255, text)
end

---Who a press blesses: their level in the colour of how far it is from yours, left out at the highest,
---and their name in their class's colour.
---@param name string
---@param class string?
---@param level number
---@return string
local function Who(name, class, level)
    local text = Paint(class and RAID_CLASS_COLORS[class], Addon.ShortName(name))
    if level > 0 and level < GetMaxPlayerLevel() then
        text = Paint(GetQuestDifficultyColor(level), tostring(level)) .. " " .. text
    end
    return text
end

---The wheel bobbing, or a key cap being pressed with the key's name on it.
---@param input string "wheel" or "key"
---@param key string?
local function Animate(input, key)
    if hint.input == input and hint.cap.text == key then return end
    hint.input = input
    hint.cap:SetText(key or "")
    hint.mouse:SetShown(input == "wheel")
    hint.keycap:SetShown(input == "key")
    hint.cap:SetShown(input == "key")
    hint.bob:Stop()
    hint.press:Stop()
    if input == "wheel" then
        hint.bob:Play()
    else
        hint.press:Play()
    end
end

---Puts the hint where it was dragged to.
local function Place()
    local saved = Addon.db.profile.hintPlace --[[@as AddonPlace]]
    hint.frame:ClearAllPoints()
    hint.frame:SetPoint(
        saved.point or DEFAULT_PLACE.point,
        UIParent,
        saved.point or DEFAULT_PLACE.point,
        saved.x or DEFAULT_PLACE.x,
        saved.y or DEFAULT_PLACE.y
    )
end

---Says what the next press casts, or hides.
---@param wheel AddonPress? what the borrowed wheel or jump key casts
---@param key AddonPress? what your key casts
function Addon:ShowHint(wheel, key)
    if hint.moving then return end
    local bound = key and GetBindingKey(self.BLESS_COMMAND)
    local press = wheel or bound and key
    if not self.db.profile.barHint or InCombatLockdown() or not press then
        hint.frame:Hide()
        return
    end
    local inputs = ""
    if wheel then
        local jump = wheel.mode == modes.jump
        inputs = jump and L.HINT_JUMP or L.HINT_WHEEL
        Animate(jump and "key" or "wheel", jump and GetBindingText(GetBindingKey("JUMP") or "") or nil)
        if bound and not wheel.stranger then inputs = L.HINT_OR:format(inputs, GetBindingText(bound)) end
    else
        inputs = GetBindingText(bound --[[@as string]])
        Animate("key", inputs)
    end
    hint.text:SetText(L.HINT_LINE:format(inputs, Plain(press.spell)))
    hint.icon:SetTexture(C_Spell.GetSpellTexture(press.spell))
    -- Nobody named for yourself: your own aura, Righteous Fury or blessing.
    local stranger, unit = press.stranger, press.unit or "player"
    if stranger then
        hint.who:SetText(Who(stranger.name, stranger.class, stranger.level))
    elseif unit == "player" then
        hint.who:SetText("")
    else
        local _, class = UnitClass(unit)
        hint.who:SetText(Who(Addon.FullName(unit) --[[@as string]], class, UnitLevel(unit)))
    end
    hint.frame:Show()
end

---Shows the hint with an example, to drag it to its place; a right-click ends it.
function Addon.ShowHintToMove()
    hint.moving = true
    Animate("wheel")
    hint.text:SetText(L.HINT_LINE:format(L.HINT_WHEEL, Addon.BlessingName("kings")))
    hint.who:SetText(L.HINT_MOVING)
    hint.icon:SetTexture(Addon.GiftIcon(Addon.blessingDefs.kings))
    hint.frame:EnableMouse(true)
    hint.frame:Show()
end

---Ends dragging: the hint goes back to saying what a press does.
local function StopMoving()
    hint.moving = false
    hint.frame:EnableMouse(false)
    hint.frame:Hide()
    Addon:QueueRefresh()
end

function Addon:SetupHint()
    local frame = CreateFrame("Frame", self.Global("Hint"), UIParent)
    frame:SetFrameStrata("HIGH")
    frame:SetSize(ICON * 2 + 200, ICON)
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    frame:EnableMouse(false)
    frame:Hide()

    local mouse = frame:CreateTexture(nil, "ARTWORK")
    mouse:SetAtlas("newplayertutorial-icon-mouse-middlebutton")
    mouse:SetSize(ICON * 0.75, ICON)
    mouse:SetPoint("LEFT")
    local bob = mouse:CreateAnimationGroup()
    bob:SetLooping("BOUNCE")
    local slide = bob:CreateAnimation("Translation")
    slide:SetOffset(0, -4)
    slide:SetDuration(0.35)

    local keycap = frame:CreateTexture(nil, "ARTWORK")
    keycap:SetAtlas("newplayertutorial-icon-key")
    keycap:SetSize(ICON * 1.15, ICON)
    keycap:SetPoint("LEFT")
    local cap = Skin.Text(frame, 11)
    cap:SetPoint("CENTER", keycap, "CENTER", 0, 2)
    local press = keycap:CreateAnimationGroup()
    press:SetLooping("BOUNCE")
    local squeeze = press:CreateAnimation("Scale")
    squeeze:SetScaleTo(0.85, 0.85)
    squeeze:SetDuration(0.3)

    local icon = Skin.Icon(frame, ICON)
    icon:SetPoint("LEFT", keycap, "RIGHT", 6, 0)
    local text = Skin.Text(frame, 15)
    text:SetPoint("BOTTOMLEFT", icon, "RIGHT", 6, 1)
    local who = Skin.Text(frame, 13)
    who:SetPoint("TOPLEFT", icon, "RIGHT", 6, -1)
    for _, line in ipairs({ text, who, cap }) do
        line:SetShadowOffset(1, -1)
    end

    frame:SetScript("OnMouseDown", function(_, button)
        if button == "LeftButton" then frame:StartMoving() end
    end)
    ---@param _ Frame
    ---@param button string
    frame:SetScript("OnMouseUp", function(_, button)
        frame:StopMovingOrSizing()
        if button == "RightButton" then
            StopMoving()
            return
        end
        local saved = self.db.profile.hintPlace --[[@as AddonPlace]]
        local point, _, _, x, y = frame:GetPoint(1)
        saved.point, saved.x, saved.y = point, x, y
    end)

    hint = {
        frame = frame,
        mouse = mouse,
        keycap = keycap,
        cap = cap,
        bob = bob,
        press = press,
        icon = icon,
        text = text,
        who = who,
        moving = false,
    } --[[@as AddonHint]]
    self.hint = hint
    Place()
end

---Hides the hint just before combat: no press casts anything then.
function Addon.HideHint()
    if hint.moving then StopMoving() end
    hint.frame:Hide()
end
