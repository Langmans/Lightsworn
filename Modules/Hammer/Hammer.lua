local _, ns = ...

-- A painted hammer that flies in when Hammer of Wrath can be cast: the target is low, you have the mana, and it is not
-- on cooldown. It hangs there until you cast it, and then flies on. LibAnimate moves it.

---@type Addon
local Addon = ns
local L = Addon.L
local Animate = LibStub("LibAnimate") --[[@as AddonLibAnimate]]

---@type AddonHammer
local M = Addon:NewModule("Hammer")
M.title, M.description = L.HAMMER, L.HAMMER_DESC
M.paladinOnly = true
M.defaults = { profile = { move = true, sound = Addon.NO_SOUND, scale = 1, x = 0, y = 190 } }

local RANKS = { 24275, 24274, 24239 }
local COOLDOWN = 6 -- seconds; by your own cast, as the game hides it in combat
local TICK = 0.1 -- seconds between two looks
local PREVIEW_TURN = 2.2 -- seconds the preview's hammer stays, and stays away
local SIZE = 130

---@type table<number, boolean>
local isWrath = {}
for _, id in ipairs(RANKS) do
    isWrath[id] = true
end
local readyAt = 0

local function Hide()
    M.hammer:Hide()
end

---Puts it back in its place, whatever moved it.
local function Rest()
    Animate:Stop(M.hammer)
    M.hammer:ClearAllPoints()
    M.hammer:SetPoint("CENTER")
    M.hammer:SetScale(1)
    M.hammer:SetAlpha(1)
end

local function Hover()
    Animate:Animate(M.hammer, "pulse", { duration = 0.9, repeatCount = 0 })
end

---It comes from the lower left, or is just there.
function M:Come()
    self.up = true
    Rest()
    self.hammer:Show()
    if not self.previewing then Addon.PlaySound(self.db.profile.sound) end
    if self.db.profile.move then
        Animate:Animate(self.hammer, "fadeInBottomLeft", { duration = 0.3, distance = 260, onFinished = Hover })
    end
end

---It flies on to the upper right as you cast it, or fades.
---@param thrown boolean
function M:Leave(thrown)
    self.up = false
    if not self.db.profile.move then
        Hide()
        return
    end
    Rest()
    local name = thrown and "fadeOutTopRight" or "fadeOut"
    Animate:Animate(self.hammer, name, { duration = 0.35, distance = 420, onFinished = Hide })
end

---Whether you can cast it right now.
---@return boolean
local function CanCast()
    local id = Addon.HighestKnown(RANKS)
    return id ~= nil and GetTime() >= readyAt and Addon.Yes((C_Spell.IsSpellUsable(id)))
end

---Lets it come or leave, by what `now` says.
---@param now boolean
local function Set(now)
    if now == M.up then return end
    if now then
        M:Come()
    else
        M:Leave(false)
    end
end

---Looks at the spell as long as there is somebody to hit.
function M:UpdateShown()
    if self.previewing then return end
    local on = Addon.ShowsNow(Addon.showModes.target, false)
    if on and not self.ticker then
        self.ticker = C_Timer.NewTicker(TICK, function()
            Set(CanCast())
        end)
    elseif not on and self.ticker then
        self.ticker:Cancel()
        self.ticker = nil
    end
    Set(on and CanCast())
end

---Brings it in line with the settings.
function M:QueueUpdate()
    if not self:IsEnabled() then return end
    local profile = self.db.profile
    self.frame:SetScale(profile.scale)
    self.frame:ClearAllPoints()
    self.frame:SetPoint("CENTER", UIParent, "CENTER", profile.x / profile.scale, profile.y / profile.scale)
    self:UpdateShown()
end

---Shows it coming and going while you set it up.
---@param on boolean
function M:SetPreview(on)
    if self.ticker then self.ticker:Cancel() end
    self.ticker = nil
    self.previewing = on
    if not on then
        self:UpdateShown()
        return
    end
    self:Come()
    self.ticker = C_Timer.NewTicker(PREVIEW_TURN, function()
        if self.up then
            self:Leave(true)
        else
            self:Come()
        end
    end)
end

function M:OnEnable()
    if not self.frame then
        self.frame = CreateFrame("Frame", nil, UIParent)
        self.frame:SetFrameStrata("LOW")
        self.frame:SetSize(SIZE, SIZE)
        self.hammer = CreateFrame("Frame", nil, self.frame)
        self.hammer:SetSize(SIZE, SIZE)
        self.hammer:SetPoint("CENTER")
        local texture = self.hammer:CreateTexture(nil, "ARTWORK")
        texture:SetAllPoints()
        texture:SetTexture(Addon.Skin.ART .. "hammer")
        self.hammer:Hide()
    end
    self.up, self.previewing = false, false
    self:RegisterEvent("PLAYER_TARGET_CHANGED", "UpdateShown")
    self:RegisterEvent("PLAYER_REGEN_DISABLED", "OnFight")
    self:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED", "OnSpellCast")
    self:QueueUpdate()
end

function M:OnDisable()
    if self.ticker then self.ticker:Cancel() end
    self.ticker, self.previewing, self.up = nil, false, false
    Rest()
    Hide()
end

function M:OnFight()
    if self.previewing then self:SetPreview(false) end
end

---@param _ string the event
---@param unit string
---@param _cast string
---@param spell number
function M:OnSpellCast(_, unit, _cast, spell)
    if unit ~= "player" or not Addon.Readable(spell) or not isWrath[spell] then return end
    readyAt = GetTime() + COOLDOWN
    if self.up then self:Leave(true) end
end
