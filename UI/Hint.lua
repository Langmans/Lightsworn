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
-- The drawings of the wheel and the key: strips of square frames, made by tools/sprites.mjs.
local ART = Skin.ART
local FRAMES, FPS, SIZE = 8, 16, 64
-- How deep the key's cap is pressed in each frame, in the drawing's pixels; as in tools/sprites.mjs.
local KEY_DEPTH = { 0, 2, 4, 5, 5, 4, 2, 0 }
-- How far the middle of the cap is above the drawing's, unpressed.
local CAP_HIGH = 5
-- How wide the key's name may be on the cap, in the hint's pixels: the cap's top is 40 of the 64.
local CAP_ROOM = 40 * ICON / SIZE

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

---Shows the frame of the drawing that is due, and moves the key's name down with its cap.
local function Step()
    local index = math.floor(hint.time * FPS) % FRAMES
    if index == hint.index then return end
    hint.index = index
    hint.art:SetTexCoord(index / FRAMES, (index + 1) / FRAMES, 0, 1)
    hint.tint:SetTexCoord(index / FRAMES, (index + 1) / FRAMES, 0, 1)
    local depth = hint.input == "key" and KEY_DEPTH[index + 1] or 0
    hint.cap:ClearAllPoints()
    hint.cap:SetPoint("CENTER", hint.art, "CENTER", 0, (CAP_HIGH - depth) * ICON / SIZE)
end

-- A key's name made short as ElvUI's action bars do it, in this order: CTRL-ALT-SHIFT-BUTTON4 is CASM4.
local SHORT_KEYS = {
    { "SHIFT%-", "S" },
    { "ALT%-", "A" },
    { "CTRL%-", "C" },
    { "META%-", "M" },
    { "BUTTON", "M" },
    { "MOUSEWHEELUP", "MwU" },
    { "MOUSEWHEELDOWN", "MwD" },
    { "NUMPAD", "N" },
    { "PAGEUP", "PU" },
    { "PAGEDOWN", "PD" },
    { "SPACE", "SpB" },
    { "INSERT", "Ins" },
    { "HOME", "Hm" },
    { "DELETE", "Del" },
    { "NDIVIDE", "N/" },
    { "NMULTIPLY", "N*" },
    { "NMINUS", "N-" },
    { "NPLUS", "N+" },
    { "NEQUALS", "N=" },
}

---A bound key's name, short enough for a key's cap or an icon.
---@param key string? as GetBindingKey gives it
---@return string
function Addon.ShortKey(key)
    key = key or ""
    for _, short in ipairs(SHORT_KEYS) do
        key = key:gsub(short[1], short[2])
    end
    return key
end

---The wheel turning, or a key being pressed with the key's name on it, from the first frame.
---@param input string "wheel" or "key"
---@param key string?
local function Animate(input, key)
    key = key or ""
    if hint.input == input and hint.cap.text == key then return end
    hint.input = input
    hint.cap:SetText(key)
    -- As large as the game makes it, unless that is wider than the cap.
    hint.cap:SetTextScale(1)
    local width = hint.cap:GetStringWidth()
    hint.cap:SetTextScale(width > CAP_ROOM and CAP_ROOM / width or 1)
    hint.cap:SetShown(input == "key")
    hint.art:SetTexture(ART .. input)
    hint.tint:SetTexture(ART .. input .. "-color")
    hint.time, hint.index = 0, nil
    Step()
end

---Colours the drawing's accent as the options say, as ElvUI's health bars: by the class of who is blessed
---(or your own), else in the colour picked, which is also yours when you bless yourself.
---@param class string? who is blessed
local function Tint(class)
    local profile = Addon.db.profile
    if profile.hintOwnClass then
        _, class = UnitClass("player")
    end
    local own = profile.hintColor --[[@as AddonColor]]
    local color = profile.hintClass and class and RAID_CLASS_COLORS[class] --[[@as AddonColor?]] or own
    hint.tint:SetVertexColor(color.r, color.g, color.b)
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
        Animate(jump and "key" or "wheel", jump and Addon.ShortKey(GetBindingKey("JUMP")) or nil)
        if bound and not wheel.stranger then inputs = L.HINT_OR:format(inputs, GetBindingText(bound)) end
    else
        inputs = GetBindingText(bound --[[@as string]])
        Animate("key", Addon.ShortKey(bound))
    end
    hint.text:SetText(L.HINT_LINE:format(inputs, Plain(press.spell)))
    hint.icon:SetTexture(C_Spell.GetSpellTexture(press.spell))
    -- Nobody named for yourself (your own aura, Righteous Fury or blessing), nor for someone whose name the game
    -- does not give yet.
    local stranger, unit = press.stranger, press.unit or "player"
    local name = unit ~= "player" and Addon.FullName(unit)
    ---@type string?
    local class
    if stranger then
        class = stranger.class
        hint.who:SetText(Who(stranger.name, class, stranger.level))
    elseif name then
        _, class = UnitClass(unit)
        hint.who:SetText(Who(name, class, UnitLevel(unit)))
    else
        hint.who:SetText("")
    end
    Tint(class)
    hint.frame:Show()
end

---Shows the hint with an example, to drag it to its place; a right-click ends it.
function Addon.ShowHintToMove()
    hint.moving = true
    Animate("wheel")
    Tint(nil)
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

    local art = frame:CreateTexture(nil, "ARTWORK")
    art:SetSize(ICON, ICON)
    art:SetPoint("LEFT")
    local tint = frame:CreateTexture(nil, "ARTWORK", nil, 1)
    tint:SetAllPoints(art)
    local cap = Skin.Text(frame, 11)
    ---@param _ Frame
    ---@param elapsed number
    frame:SetScript("OnUpdate", function(_, elapsed)
        hint.time = hint.time + elapsed
        Step()
    end)

    local icon = Skin.Icon(frame, ICON)
    icon:SetPoint("LEFT", art, "RIGHT", 6, 0)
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
        art = art,
        tint = tint,
        cap = cap,
        time = 0,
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
