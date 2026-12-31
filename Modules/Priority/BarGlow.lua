local _, ns = ...

-- What to press next on your own action bars and in the Cooldown Manager: a glow on the button or icon of it. In
-- combat the addon cannot see what is ready, only have the game draw by it, and a frame is as bright as its own alpha
-- times those of its parents. So every spell has a gate, which is open while the spell is not ready, and hangs in the
-- gate of the spell before it: a glow only comes through when everything before it still has to wait.

---@type Addon
local Addon = ns
local M = Addon:GetModule("Priority") --[[@as AddonPriority]]

-- What glows: nothing, the next spell, or the spells that are only possible at times, whenever they are.
M.GLOW_MODE_ORDER = { "off", "next", "chance" }
M.glowModes = Addon.SelfKeyed(M.GLOW_MODE_ORDER)

local LEVELS_ABOVE = 5 -- frame levels above the button, so that it lies over its cooldown and border
local HALO, ANTS = 1.4, 1.19 -- how much larger than the button
local SHEET, CELL, CELLS, FRAME_TIME = 256, 48, 22, 0.01 -- the picture of the dots that run around
---@type AddonLibActionButtonButton[]
local NONE = {}

---@type fun(texture: Texture, width: number, height: number, cellWidth: number, cellHeight: number, cells: number, elapsed: number, time: number)
local AnimateTexCoords = TextureUtil.AnimateTexCoords

---The buttons the other addon's spell glows on now; false: to be laid again.
---@type AddonLibActionButtonButton[]|false|nil
local laid
local byOther = false -- whether that addon says what is next

---@param parent Frame
---@return AddonPriorityGlow
function M.NewGlow(parent)
    return { frame = CreateFrame("Frame", nil, parent), rings = {} }
end

---As bright as the button itself, for a bar that fades or is gone.
---@param ring AddonPriorityRing
---@param elapsed number
local function OnUpdate(ring, elapsed)
    AnimateTexCoords(ring.ants, SHEET, SHEET, CELL, CELL, CELLS, elapsed, FRAME_TIME)
    ring:SetAlpha(ring.button:IsVisible() and ring.button:GetEffectiveAlpha() or 0)
end

---A glow around a button. It only lies over it: the button itself is the game's to change in combat.
---@param parent Frame
---@param button Frame
---@return AddonPriorityRing
local function NewRing(parent, button)
    local ring = CreateFrame("Frame", nil, parent) --[[@as AddonPriorityRing]]
    ring:SetAllPoints(button)
    ring.button = button
    ring.halo = ring:CreateTexture(nil, "ARTWORK")
    ring.halo:SetTexture("Interface\\SpellActivationOverlay\\IconAlert")
    ring.halo:SetTexCoord(0.0078125, 0.5078125, 0.27734375, 0.52734375)
    ring.ants = ring:CreateTexture(nil, "OVERLAY")
    ring.ants:SetTexture("Interface\\SpellActivationOverlay\\IconAlertAnts")
    for _, texture in ipairs({ ring.halo, ring.ants }) do
        texture:SetPoint("CENTER")
        texture:SetDesaturated(true)
    end
    ring:SetScript("OnUpdate", OnUpdate)
    return ring
end

---Puts a glow on these buttons and on no others.
---@param glow AddonPriorityGlow
---@param buttons AddonLibActionButtonButton[]?
local function Lay(glow, buttons)
    for _, ring in pairs(glow.rings) do
        ring:Hide()
    end
    local color = M.db.profile.glowColor
    for _, button in ipairs(buttons or NONE) do
        local ring = glow.rings[button] or NewRing(glow.frame, button)
        glow.rings[button] = ring
        ring:SetFrameStrata(button:GetFrameStrata())
        ring:SetFrameLevel(button:GetFrameLevel() + LEVELS_ABOVE)
        local width, height = ring:GetSize()
        ring.halo:SetSize(width * HALO, height * HALO)
        ring.ants:SetSize(width * ANTS, height * ANTS)
        ring.halo:SetVertexColor(color.r, color.g, color.b)
        ring.ants:SetVertexColor(color.r, color.g, color.b)
        ring:Show()
    end
end

---Puts the glows on the buttons and icons there are now, and the gates in the order of the list.
function M:LayGlows()
    local mode, parent = self.db.profile.glow, self.ownGlow
    for _, shown in ipairs(self.shown) do
        local wanted = mode == self.glowModes.next or mode == self.glowModes.chance and shown.spell.chance
        shown.gate:SetParent(parent)
        shown.glow.frame:SetParent(parent)
        shown.glow.frame:Show()
        Lay(shown.glow, wanted and self:ButtonsOf(shown.id) or nil)
        parent = shown.gate
    end
    laid = false
    self:GlowPick(byOther)
end

---Lets a spell's glow through, or what comes after it. In combat both numbers are secret: they are only passed on.
---@param shown AddonPriorityIcon
---@param ready number 1 when it is ready
---@param waiting number 1 when it is not
function M:Shine(shown, ready, waiting)
    shown.glow.frame:SetAlpha(ready)
    shown.gate:SetAlpha(self.db.profile.glow == self.glowModes.chance and 1 or waiting)
end

---Whether the own list has to be looked at for the glow, also while another addon says what is next.
---@return boolean
function M:GlowsByChance()
    return self.db.profile.glow == self.glowModes.chance
end

---Chooses whose next spell glows.
---@param theirs boolean the other addon's, and not that of the own list
function M:GlowPick(theirs)
    byOther = theirs
    local instead = theirs and self.db.profile.glow == self.glowModes.next
    self.ownGlow:SetShown(not instead)
    local buttons = instead and self:ButtonsOf(self.pickSpell) or nil
    if buttons == laid then return end
    laid = buttons
    Lay(self.pickGlow, buttons)
end

---@param on boolean whether what to press next shows now
function M:ShowGlows(on)
    self.glowFrame:SetShown(on and self.db.profile.glow ~= self.glowModes.off)
end

---The frames that hold them, once.
function M:MakeGlows()
    self.glowFrame = CreateFrame("Frame", nil, UIParent)
    self.ownGlow = CreateFrame("Frame", nil, self.glowFrame)
    self.pickGlow = self.NewGlow(self.glowFrame)
end
