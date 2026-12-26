local _, ns = ...

-- Who says what to press next. Lightsworn's own list is always there; a provider is another source with an answer
-- ready made, such as a rotation addon (OtherAddons.lua). It gives textures, which are drawn here in the look of the
-- list. While it has no answer the list shows. Any addon can add its own with RegisterProvider; see
-- docs/modules/what-to-press-next.md.

---@type Addon
local Addon = ns
local M = Addon:GetModule("Priority") --[[@as AddonPriority]]

M.OWN = "own" -- the setting for no provider
---@type AddonPrioritySource[]
M.providers = {}
---@type AddonPriorityPick[]
M.picks = {}

M.PLACES = 4 -- the big icon and what comes after it
local LEAD = 0.5 -- seconds before its time that an icon is no longer grey

---@type AddonPrioritySource?
local connected

---Adds a source, in place of an earlier one with the same key.
---@param provider AddonPriorityProvider
function M:RegisterProvider(provider)
    local place = #self.providers + 1
    for index, other in ipairs(self.providers) do
        if other.key == provider.key then place = index end
    end
    self.providers[place] = self.NewSource(provider)
    if self.frame then self:QueueUpdate() end
end

---The source of the settings, as long as it is there.
---@return AddonPrioritySource?
function M:Provider()
    for _, provider in ipairs(self.providers) do
        if provider.key == self.db.profile.source and provider:IsAvailable() then return provider end
    end
end

-- Where another addon's display goes: whatever that addon does to it, in a hidden frame it does not show.
local attic = CreateFrame("Frame")
attic:Hide()
---@type { frame: Frame?, parent: Frame?, strata: FrameStrata?, level: number? }
local away = {}

---@param frame Frame
---@param parent Frame?
local function Move(frame, parent)
    frame:SetParent(parent)
end

---Puts the display of the chosen source away, or back. What the game locks in combat waits for its end.
function M:HideTheirs()
    local name = connected and self.db.profile.hideTheirs and connected.frame
    local frame = name and _G[name] --[[@as Frame?]]
    if away.frame == frame then return end
    if InCombatLockdown() and (frame and frame:IsProtected() or away.frame and away.frame:IsProtected()) then return end
    local back = away.frame
    if back then
        Move(back, away.parent)
        back:SetFrameStrata(away.strata or "MEDIUM")
        back:SetFrameLevel(away.level or 0)
    end
    away.frame = frame
    if frame then
        away.parent, away.strata, away.level = frame:GetParent(), frame:GetFrameStrata(), frame:GetFrameLevel()
        Move(frame, attic)
    end
end

---Starts listening to a source and stops with the one before it.
---@param provider AddonPrioritySource? nil for the own list
function M:Connect(provider)
    if provider ~= connected then
        if connected then connected:Stop() end
        connected = provider
        if provider then provider:Start() end
    end
    self:HideTheirs()
end

---Makes the icons for a source's answer: a big one, and in small what comes after it.
function M:MakePicks()
    for place = 1, self.PLACES do
        local big = place == 1
        local box, icon = self.Box(self.picksFrame, big and self.SIZE or self.SMALL)
        if big then
            box:SetPoint("CENTER")
        else
            local x = (place - (self.PLACES + 2) / 2) * (self.SMALL + self.GAP)
            box:SetPoint("TOP", self.picksFrame, "CENTER", x, -self.SIZE / 2 - self.GAP)
        end
        self.picks[place] = { box = box, icon = icon, key = big and self.KeyText(box, icon) or nil }
    end
end

---Draws what the chosen source answers.
---@param now number
---@return boolean answered false when it is up to the own list
function M:DrawPicks(now)
    local answers = connected ~= nil and connected:IsReady()
    ---@type AddonPriorityTexture?, number?, number?
    local texture, readyAt, spell = nil, nil, nil
    if connected and answers then
        answers, texture, readyAt, spell = connected:GetIcon(1)
    end
    self.picksFrame:SetShown(answers)
    self.listFrame:SetShown(not answers)
    if not connected then return false end
    self:HideTheirs() -- again, as some make their display in the fight
    if not answers then return false end
    for place, pick in ipairs(self.picks) do
        if place > 1 then
            texture = nil
            if self.db.profile.list then
                local _ ---@type boolean
                _, texture, readyAt, spell = connected:GetIcon(place)
            end
        end
        pick.box:SetShown(texture ~= nil)
        if texture then
            pick.icon:SetTexture(texture)
            pick.icon:SetDesaturated(readyAt ~= nil and readyAt - now > LEAD)
            if pick.key then pick.key:SetText(self:KeyOf(spell) or "") end
        end
    end
    return true
end
