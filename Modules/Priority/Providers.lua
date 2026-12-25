local _, ns = ...

-- Who says what to press next. Lightsworn's own list is always there; a provider is another source with an answer
-- ready made, such as a rotation addon. It gives textures, which are drawn here in the look of the list. While it
-- has no answer the list shows. Any addon can add its own with RegisterProvider; see docs/modules/what-to-press-next.md.

---@type Addon
local Addon = ns
local M = Addon:GetModule("Priority") --[[@as AddonPriority]]

M.OWN = "own" -- the setting for no provider
---@type AddonPriorityProvider[]
M.providers = {}
---@type AddonPriorityPick[]
M.picks = {}

local PLACES = 4 -- the big icon and what comes after it
local LEAD = 0.5 -- seconds before its time that an icon is no longer grey

---@type AddonPriorityProvider?
local connected

---Adds a source, in place of an earlier one with the same key.
---@param provider AddonPriorityProvider
function M:RegisterProvider(provider)
    local place = #self.providers + 1
    for index, other in ipairs(self.providers) do
        if other.key == provider.key then place = index end
    end
    self.providers[place] = provider
    if self.frame then self:QueueUpdate() end
end

---The source of the settings, as long as it is there.
---@return AddonPriorityProvider?
function M:Provider()
    for _, provider in ipairs(self.providers) do
        if provider.key == self.db.profile.source and provider.IsAvailable() then return provider end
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
---@param provider AddonPriorityProvider? nil for the own list
function M:Connect(provider)
    if provider ~= connected then
        if connected and connected.Stop then connected.Stop() end
        connected = provider
        if provider and provider.Start then provider.Start() end
    end
    self:HideTheirs()
end

---Makes the icons for a source's answer: a big one, and in small what comes after it.
function M:MakePicks()
    for place = 1, PLACES do
        local big = place == 1
        local box, icon = self.Box(self.picksFrame, big and self.SIZE or self.SMALL)
        if big then
            box:SetPoint("CENTER")
        else
            local x = (place - (PLACES + 2) / 2) * (self.SMALL + self.GAP)
            box:SetPoint("TOP", self.picksFrame, "CENTER", x, -self.SIZE / 2 - self.GAP)
        end
        self.picks[place] = { box = box, icon = icon, key = big and self.KeyText(box, icon) or nil }
    end
end

---Draws what the chosen source answers.
---@param now number
---@return boolean answered false when it is up to the own list
function M:DrawPicks(now)
    local answers = connected ~= nil and connected.IsReady()
    self.picksFrame:SetShown(answers)
    self.listFrame:SetShown(not answers)
    if not connected then return false end
    self:HideTheirs() -- again, as some make their display in the fight
    if not answers then return false end
    for place, pick in ipairs(self.picks) do
        ---@type AddonPriorityTexture?, number?, number?
        local texture, readyAt, spell = nil, nil, nil
        if place == 1 or self.db.profile.list then
            texture, readyAt, spell = connected.GetIcon(place)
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

---The texture of a spell another addon names, which can be hidden, or no spell at all.
---@param spell GameValue
---@return number?
local function SpellIcon(spell)
    if not Addon.Readable(spell) or type(spell) ~= "number" or spell <= 0 then return nil end
    return (C_Spell.GetSpellTexture(spell))
end

-- Hekili Forever: its own door for other addons, which keeps the display counting while it is not shown.
do
    ---@type table<number, string|number>
    local textures = {}
    ---@type table<number, number>
    local times = {}
    ---@type table<number, number>
    local spells = {}

    ---@param _ string the display
    ---@param payload AddonHekiliPick[]
    local function Listen(_, payload)
        for place = 1, PLACES do
            local pick = payload[place]
            textures[place] = pick and pick.texture or nil
            times[place] = pick and pick.exact_time or nil
            spells[place] = pick and pick.actionID or nil
        end
    end

    ---@return AddonHekili?
    local function Theirs()
        return _G.Hekili --[[@as AddonHekili?]]
    end

    M:RegisterProvider({
        key = "hekili",
        name = "Hekili",
        frame = "HekiliDisplayPrimary",
        IsAvailable = function()
            local hekili = Theirs()
            return hekili ~= nil and hekili.RegisterRecommendationListener ~= nil
        end,
        IsReady = function()
            local hekili = Theirs()
            return textures[1] ~= nil and hekili ~= nil and hekili.DB.profile.enabled
        end,
        GetIcon = function(place)
            return textures[place], times[place], spells[place]
        end,
        Start = function()
            local hekili = Theirs()
            if hekili then hekili:RegisterRecommendationListener(Listen, "Primary") end
        end,
        Stop = function()
            local hekili = Theirs()
            if hekili then hekili:UnregisterRecommendationListener(Listen) end
            wipe(textures)
        end,
    })
end

-- MaxDps: the spell is in the open; none of them is "nothing now".
do
    ---@return AddonMaxDps?
    local function Theirs()
        return _G.MaxDps --[[@as AddonMaxDps?]]
    end

    M:RegisterProvider({
        key = "maxdps",
        name = "MaxDps",
        frame = "MaxDpsSpellFrame",
        IsAvailable = function()
            return Theirs() ~= nil
        end,
        IsReady = function()
            local maxDps = Theirs()
            return maxDps ~= nil and maxDps.rotationEnabled == true
        end,
        GetIcon = function(place)
            local maxDps = place == 1 and Theirs()
            if maxDps then return SpellIcon(maxDps.Spell), nil, maxDps.Spell end
        end,
    })
end

-- The game's own helper.
do
    ---@return number? texture
    ---@return nil
    ---@return number? spell
    local function Icon()
        local spell = C_AssistedCombat.GetNextCastSpell(false)
        return SpellIcon(spell), nil, spell
    end

    M:RegisterProvider({
        key = "blizzard",
        name = Addon.L.PRIORITY_BLIZZARD,
        IsAvailable = function()
            return (C_AssistedCombat.IsAvailable())
        end,
        IsReady = function()
            return Icon() ~= nil
        end,
        GetIcon = function(place)
            if place == 1 then return Icon() end
        end,
    })
end
