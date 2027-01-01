local _, ns = ...

-- The look of every frame of the addon: plain dark panels, or ElvUI's own when it is loaded and the
-- options want it (its Toolkit puts SetTemplate, FontTemplate and SetTexCoords on every frame, its Skins
-- module draws buttons), else EllesmereUI's (its global font, and its 1-pixel border, which it draws
-- pixel-perfect at any UI scale, on the dark panel). Both are in the .toc's OptionalDeps, so they have loaded
-- before this file. The status and paladin colours are the addon's own in all three.

---@type Addon
local Addon = ns

local Skin = {}
Addon.Skin = Skin
-- The addon's own drawings, made by tools/sprites.mjs.
Skin.ART = "Interface\\AddOns\\" .. Addon.NAME .. "\\Art\\"

local FONT_SIZE = 11
local BACKDROP = { bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 }
-- Under EllesmereUI's own border.
local FILL = { bgFile = "Interface\\Buttons\\WHITE8X8" }
local GOLD, BLACK = { 1, 0.82, 0 }, { 0, 0, 0 }

-- ElvUI's engine while its look is used.
---@type ElvUIEngine?
local E
-- EllesmereUI while its look is used, and the borders it drew, by frame.
---@type EllesmereUIApi?
local EUI
---@type table<Frame, AddonEllesmereBorder>
local borders = setmetatable({}, { __mode = "k" })

---Settles the look, before the first frame is made. It stays until the interface reloads: a frame keeps
---what it was made with.
function Skin.Setup()
    local profile = Addon.db.profile
    E = nil
    if profile.elvui and type(ElvUI) == "table" then
        E = (ElvUI --[[@as ElvUIEngine[] ]])[1]
    end
    EUI = nil
    local ellesmere = EllesmereUI --[[@as EllesmereUIApi?]]
    if not E and profile.ellesmere and type(ellesmere) == "table" and ellesmere.MakeBorder then EUI = ellesmere end
    Skin.plain = E == nil
end

---Gives a frame EllesmereUI's border in a colour: drawn the first time, coloured after.
---@param frame Frame
---@param r number
---@param g number
---@param b number
---@param a number
local function EllesmereBorder(frame, r, g, b, a)
    local border = borders[frame]
    if border then
        border:SetColor(r, g, b, a)
    else
        local MakeBorder = (EUI --[[@as EllesmereUIApi]]).MakeBorder --[[@as AddonMakeBorder]]
        borders[frame] = MakeBorder(frame, r, g, b, a)
    end
end

---Four dots in a square in the middle of a handle, in ElvUI's value colour or gold: here it can be dragged.
---@param handle Frame
---@return Texture[]
function Skin.Grip(handle)
    local color = E and E.media.rgbvaluecolor or GOLD
    ---@type Texture[]
    local dots = {}
    for i = 1, 4 do
        local dot = handle:CreateTexture(nil, "OVERLAY")
        dot:SetColorTexture(color[1], color[2], color[3], 1)
        dot:SetSize(2, 2)
        dot:SetPoint("CENTER", i % 2 == 1 and -2 or 2, i <= 2 and 2 or -2)
        dots[i] = dot
    end
    return dots
end

---Has the handle show a paperclip in place of its dots: a mover has the bar, and a click is for that.
---@param handle Frame
---@param dots Texture[]
---@return Texture
function Skin.Clip(handle, dots)
    for _, dot in ipairs(dots) do
        dot:Hide()
    end
    local clip = handle:CreateTexture(nil, "OVERLAY")
    clip:SetTexture(Skin.ART .. "paperclip")
    clip:SetPoint("TOPLEFT", -2, 2)
    clip:SetPoint("BOTTOMRIGHT", 2, -2)
    return clip
end

---A window's background.
---@param frame Frame
---@param alpha number? how solid it is, instead of the look's own; 0 for no background or border at all
function Skin.Panel(frame, alpha)
    if E then
        local panel = frame --[[@as ElvUIFrame]]
        -- ElvUI takes this over its template's.
        panel.customBackdropAlpha = alpha ~= 0 and alpha or nil
        panel:SetTemplate(alpha == 0 and "NoBackdrop" or "Transparent")
        return
    end
    local panel = frame --[[@as BackdropTemplate]]
    if EUI then EllesmereBorder(frame, 0, 0, 0, alpha == 0 and 0 or 1) end
    panel:SetBackdrop(alpha ~= 0 and (EUI and FILL or BACKDROP) or nil)
    if alpha == 0 then return end
    panel:SetBackdropColor(0.05, 0.05, 0.05, alpha or 0.9)
    panel:SetBackdropBorderColor(0, 0, 0, 1)
end

---A cell's, chip's or square's background.
---@param frame Frame
function Skin.Box(frame)
    if E then
        (frame --[[@as ElvUIFrame]]):SetTemplate("Default")
        return
    end
    local box = frame --[[@as BackdropTemplate]]
    if EUI then EllesmereBorder(frame, 0, 0, 0, 1) end
    box:SetBackdrop(EUI and FILL or BACKDROP)
    box:SetBackdropColor(0.12, 0.12, 0.12, 0.9)
    box:SetBackdropBorderColor(0, 0, 0, 1)
end

---The background of a box in an aura button, which the game closes to addons once it is made: so ElvUI is told
---to leave it alone when its colours change, and EllesmereUI's border, which follows the UI scale, stays out.
---@param frame Frame
function Skin.ClosedBox(frame)
    if E then
        (frame --[[@as ElvUIFrame]]):SetTemplate("Default", nil, true)
        return
    end
    local box = frame --[[@as BackdropTemplate]]
    box:SetBackdrop(BACKDROP)
    box:SetBackdropColor(0.12, 0.12, 0.12, 0.9)
    box:SetBackdropBorderColor(0, 0, 0, 1)
end

---The colour of a dark background that is a drawing instead of a box: ElvUI's own, or black.
---@return number[]
function Skin.Dark()
    return E and E.media.backdropfadecolor or BLACK
end

---A box's border: gold for one that stands out, else the look's own.
---@param frame Frame
---@param gold boolean
function Skin.Border(frame, gold)
    local color = gold and GOLD or E and E.media.bordercolor or BLACK
    local border = borders[frame]
    if border then
        border:SetColor(color[1], color[2], color[3], 1)
        return
    end
    local box = frame --[[@as BackdropTemplate]]
    box:SetBackdropBorderColor(color[1], color[2], color[3], 1)
end

---A text on a frame.
---@param frame Frame
---@param size number?
---@return FontString
function Skin.Text(frame, size)
    local text = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    if E then
        (text --[[@as ElvUIFontString]]):FontTemplate(nil, size or FONT_SIZE)
    elseif EUI then
        text:SetFont(EUI.GetFontPath(), size or FONT_SIZE, EUI.GetFontOutlineFlag())
        if EUI.PrimeFontShadow then EUI.PrimeFontShadow(text, EUI.GetFontUseShadow()) end
    else
        text:SetFont(STANDARD_TEXT_FONT, size or FONT_SIZE, "")
    end
    text:SetWordWrap(false)
    return text
end

-- Never seen: ElvUI keeps the settings of a countdown per cooldown.
local countdown ---@type Cooldown?

---What writes a time left as ElvUI does under its auras, in its colours and with its decimals. Nil without ElvUI's
---look or with its countdowns off.
---@return NumericRuleFormatter?
function Skin.TimeFormatter()
    if not E or not E.RegisterCooldown then return end
    if not countdown then
        countdown = CreateFrame("Cooldown", nil, UIParent, "CooldownFrameTemplate")
        countdown:Hide()
    end
    if not E.RegisteredCooldowns[countdown] then E:RegisterCooldown(countdown, "auras") end
    local kept = E.RegisteredCooldowns[countdown]
    return kept and kept.formatters and kept.formatters.text
end

---Cuts an icon's own border off, or as much as ElvUI's "Crop Icons" says.
---@param icon Texture
function Skin.Crop(icon)
    if E then
        (icon --[[@as ElvUITexture]]):SetTexCoords()
    else
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    end
end

---Crops an icon to the shape of its square, so it is not stretched.
---@param icon Texture
---@param width number
---@param height number
function Skin.CropTo(icon, width, height)
    Skin.Crop(icon)
    local left, top, _, bottom, right = icon:GetTexCoord()
    local trimX = (right - left) * math.max(0, 1 - width / height) / 2
    local trimY = (bottom - top) * math.max(0, 1 - height / width) / 2
    icon:SetTexCoord(left + trimX, right - trimX, top + trimY, bottom - trimY)
end

---A square icon on a frame, cropped.
---@param frame Frame
---@param size number
---@return Texture
function Skin.Icon(frame, size)
    local icon = frame:CreateTexture(nil, "ARTWORK")
    icon:SetSize(size, size)
    Skin.Crop(icon)
    return icon
end

---An icon in a box of its own, outside of ElvUI's updates as ClosedBox.
---@param parent Frame
---@param size number the box's
---@return Frame box
---@return Texture icon
function Skin.IconBox(parent, size)
    local box = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    box:SetSize(size, size)
    Skin.ClosedBox(box)
    local icon = Skin.Icon(box, size - 2)
    icon:SetPoint("CENTER")
    return box, icon
end

---Shows of a texture only a circle.
---@param frame Frame
---@param texture Texture
local function Round(frame, texture)
    local mask = frame:CreateMaskTexture()
    mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    mask:SetSize(texture:GetWidth(), texture:GetHeight())
    mask:SetPoint("CENTER", texture, "CENTER")
    texture:AddMaskTexture(mask)
end

---A round icon in the middle of a frame, on a disc in the colour of a border, a pixel wider.
---@param frame Frame
---@param size number the disc's
---@return Texture
function Skin.RoundIcon(frame, size)
    local color = E and E.media.bordercolor or BLACK
    local disc = frame:CreateTexture(nil, "BACKGROUND")
    disc:SetTexture("Interface\\Buttons\\WHITE8X8") -- a file, for the mask to cut
    disc:SetVertexColor(color[1], color[2], color[3])
    disc:SetSize(size, size)
    disc:SetPoint("CENTER")
    Round(frame, disc)
    local icon = Skin.Icon(frame, size - 2)
    icon:SetPoint("CENTER")
    Round(frame, icon)
    return icon
end

-- Without another addon's shadows to go by.
local SHADOW = { size = 4, color = { 0, 0, 0, 0.8 } }
-- What the player's own shadows are read from: never seen.
local shaded ---@type Frame?

---How wide the player's shadows are and in which colour: those of Eltruism or WindTools with ElvUI's look, else a soft
---black. Nil while such an addon has them off.
---@return number? size
---@return number[]? color
local function ShadowLook()
    local Look = LibStub("LibElvLook-1.0") --[[@as LibElvLook]]
    if not E or not Look:HasShadowAddon() then return SHADOW.size, SHADOW.color end
    if not shaded then
        shaded = CreateFrame("Frame", nil, UIParent)
        shaded:Hide()
    end
    if not Look:SetShadow(shaded) then return end
    local shadow = (shaded --[[@as LibElvLookFrame]]).shadow --[[@as BackdropTemplate]]
    return shadow:GetBackdrop().edgeSize, { shadow:GetBackdropBorderColor() }
end

---Lays a shadow behind an icon, as the player has them round other frames.
---@param frame Frame
---@param size number the icon's
---@param round boolean
function Skin.Shadow(frame, size, round)
    local wide, color = ShadowLook()
    if not wide or not color then return end
    local texture = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
    texture:SetTexture(Skin.ART .. (round and "shadow-round" or "shadow-square"))
    texture:SetVertexColor(color[1], color[2], color[3], color[4])
    texture:SetSize(size + 2 * wide, size + 2 * wide)
    texture:SetPoint("CENTER")
end

---Gives a texture the minus of what is folded out, or the plus of what is folded in.
---@param texture Texture
---@param open boolean
function Skin.Toggle(texture, open)
    if E then
        local media = E.Media.Textures
        texture:SetTexture(open and media.MinusButton or media.PlusButton)
    else
        texture:SetTexture("Interface\\Buttons\\UI-" .. (open and "Minus" or "Plus") .. "Button-Up")
    end
end

---A push button with a label.
---@param parent Frame
---@param label string
---@return Button
function Skin.Button(parent, label)
    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate") --[[@as Button]]
    button:SetText(label)
    if E then E:GetModule("Skins"):HandleButton(button) end
    return button
end

---A window's close button.
---@param parent Frame
---@return Button
function Skin.CloseButton(parent)
    local button = CreateFrame("Button", nil, parent, "UIPanelCloseButton") --[[@as Button]]
    if E then E:GetModule("Skins"):HandleCloseButton(button) end
    return button
end
