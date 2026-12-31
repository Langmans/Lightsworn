local _, ns = ...

-- Who says what to press next. Lightwork's own list is always there; a provider is another source with an answer
-- ready made, such as a rotation addon (OtherAddons.lua). It gives textures, which are drawn here in the look of the
-- list. While it has no answer the list shows. Any addon can add its own with RegisterProvider; see
-- docs/modules/what-to-press-next.md.

---@type Addon
local Addon = ns
local M = Addon:GetModule("Priority") --[[@as AddonPriority]]

M.OWN = "own" -- the setting for no provider
-- One that breaks costs only its own answer: that goes to the log, and the own list shows.
M.sources = (LibStub("LibAskAround-1.0") --[[@as LibAskAround]]):New({
    onError = function(source, question, message)
        -- By the name its function has in RegisterProvider.
        if question == "IsUsable" then question = "IsAvailable" end
        Addon.Log("priority", source.key .. " " .. question, message)
    end,
})
---@type AddonPriorityPick[]
M.picks = {}

M.PLACES = 4 -- the big icon and what comes after it
local LEAD = 0.5 -- seconds before its time that an icon is no longer grey

---@type AddonPrioritySource?
local connected

---Adds a source, in place of an earlier one with the same key.
---@param provider AddonPriorityProvider
function M:RegisterProvider(provider)
    -- The library's own words are filled in here; the rest is looked up in the provider's table at each question.
    self.sources:Add(setmetatable({
        Get = false,
        IsUsable = function()
            return provider.IsAvailable()
        end,
    }, { __index = provider }) --[[@as AddonPrioritySource]])
    if self.frame then self:QueueUpdate() end
end

---The source of the settings, as long as it is there.
---@return AddonPrioritySource?
function M:Provider()
    local source = self.sources:Find(self.db.profile.source) --[[@as AddonPrioritySource?]]
    return source and self.sources:IsUsable(source) and source or nil
end

---@param source AddonPrioritySource
---@param place number
---@return boolean ok false when it broke
---@return AddonPriorityTexture? texture
---@return number? readyAt
---@return number? spell
local function Icon(source, place)
    ---@diagnostic disable-next-line: unbalanced-assignments
    local ok, answer, at, id = M.sources:Call(source, "GetIcon", place)
    local texture = answer --[[@as AddonPriorityTexture?]]
    local readyAt = at --[[@as number?]]
    local spell = id --[[@as number?]]
    return ok, texture, readyAt, spell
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
        if connected then self.sources:Call(connected, "Stop") end
        connected = provider
        if provider then self.sources:Call(provider, "Start") end
    end
    self:HideTheirs()
end

---Makes the icons for a source's answer: a big one, and in small what comes after it.
function M:MakePicks()
    for place = 1, self.PLACES do
        local big = place == 1
        local box, icon = Addon.Skin.IconBox(self.picksFrame, big and self.SIZE or self.SMALL)
        if big then
            box:SetPoint("CENTER")
        else
            local x = (place - (self.PLACES + 2) / 2) * (self.SMALL + self.GAP)
            box:SetPoint("TOP", self.picksFrame, "CENTER", x, -self.SIZE / 2 - self.GAP)
        end
        self.picks[place] = { box = box, icon = icon, key = big and self.KeyText(box, icon) or nil }
    end
end

---Draws what the chosen source answers, and keeps its spell for the glow once it can be cast.
---@param now number
---@return boolean answered false when it is up to the own list
function M:DrawPicks(now)
    local answers = false
    ---@type AddonPriorityTexture?, number?, number?
    local texture, readyAt, spell = nil, nil, nil
    if connected then
        local _, isReady = self.sources:Call(connected, "IsReady")
        if isReady then
            answers, texture, readyAt, spell = Icon(connected, 1)
        end
    end
    self.picksFrame:SetShown(answers)
    self.listFrame:SetShown(not answers)
    if not connected then return false end
    self:HideTheirs() -- again, as some make their display in the fight
    if not answers then return false end
    self.pickSpell = nil
    if not readyAt or readyAt - now <= LEAD then self.pickSpell = spell end -- never tested, as it can be secret
    for place, pick in ipairs(self.picks) do
        if place > 1 then
            texture = nil
            if self.db.profile.list then
                local _ ---@type boolean
                _, texture, readyAt, spell = Icon(connected, place)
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
