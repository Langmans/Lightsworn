local _, ns = ...

-- The only paladin of a group gives everything without a click: what Auto-assign would hand out, but for
-- what you chose yourself while you were the only one. Those choices (db.char.picks) are kept for the next
-- group; what you emptied stays so until you leave this one.

---@type Addon
local Addon = ns

-- Your part as it was last seen here; what differs from it since is a choice of yours, or of a leader's.
-- nil while you are not the only paladin.
---@type AddonPart?
local seen

---@param name string
---@return boolean
local function IsMe(name)
    return name == Addon.player
end

local function Remember()
    local me = Addon.me --[[@as AddonPaladin]]
    seen = { assign = CopyTable(me.assign), overrides = CopyTable(me.overrides), aura = me.aura }
end

---Forgets what was emptied.
---@param picks AddonPicks
local function DropEmptied(picks)
    for _, choices in ipairs({ picks.assign, picks.players }) do
        for key, choice in pairs(choices) do
            if choice == false then choices[key] = nil end
        end
    end
    picks.aura = picks.aura or nil
end

---Notes what changed in your part since it was last seen.
function Addon:NotePicks()
    if not seen then return end
    local me = self.me --[[@as AddonPaladin]]
    local picks = self.db.char.picks
    for _, class in ipairs(self.CLASS_ORDER) do
        local key = me.assign[class]
        if key ~= seen.assign[class] then picks.assign[class] = key or false end
    end
    for player in pairs(seen.overrides) do
        if not me.overrides[player] then picks.players[player] = false end
    end
    for player, key in pairs(me.overrides) do
        if key ~= seen.overrides[player] then picks.players[player] = nil end
    end
    if me.aura ~= seen.aura then picks.aura = me.aura or false end
    if not IsInGroup() then DropEmptied(picks) end
    Remember()
end

---The blessing per class: what you chose, else the best.
---@param picks AddonPicks
---@return table<string, string>
local function Blessings(picks)
    local me = Addon.me --[[@as AddonPaladin]]
    local assign = Addon.AutoAssign.Blessings(Addon.plan, Addon.CLASS_ORDER, Addon.members, IsMe)[me.name]
    for class, key in pairs(picks.assign) do
        if not key then
            assign[class] = nil
        elseif me.known[key] then
            assign[class] = key
        end
    end
    return assign
end

---The blessings for one player: yours stay, and who hits things gets Might.
---@param picks AddonPicks
---@param assign table<string, string>
---@return table<string, string>
local function Overrides(picks, assign)
    local me = Addon.me --[[@as AddonPaladin]]
    local overrides = CopyTable(me.overrides)
    for player, filled in pairs(picks.players) do
        if filled then
            overrides[player], picks.players[player] = nil, nil
        end
    end
    local wanted = Addon.AutoAssign.Overrides(Addon.plan, { [me.name] = assign }, Addon.members)
    for player, key in pairs(wanted[me.name]) do
        if picks.players[player] == nil and not overrides[player] then
            overrides[player], picks.players[player] = key, true
        end
    end
    return overrides
end

---The aura that is on you and yours; nil when none is, or when that is not known.
---@return string?
local function AuraOn()
    for _, key in ipairs(Addon.AURA_ORDER) do
        if Addon:OwnStatus(key, true) == Addon.status.good then return key end
    end
    return nil
end

---The aura: what you chose, else the one that is on, else the one you had, else the best.
---@param picks AddonPicks
---@return string?
local function Aura(picks)
    if picks.aura == false then return nil end
    local me = Addon.me --[[@as AddonPaladin]]
    for _, key in ipairs({ picks.aura or "", AuraOn() or "", me.aura or "" }) do
        if me.auras[key] then
            return key --[[@as string]]
        end
    end
    return Addon.AutoAssign.Auras(Addon.plan, Addon.GroupOf, IsMe)[me.name]
end

---Fills in your part, when you are the group's only paladin.
function Addon:FillPart()
    local me = self.me
    if not me then return end
    if not self.db.profile.soloAssign or not self:IsOnlyPaladin() then
        seen = nil
        return
    end
    local picks = self.db.char.picks
    if not IsInGroup() then
        DropEmptied(picks)
        Remember()
        return
    end
    -- The client may not have told your spells yet.
    if not next(me.known) then return end
    local assign = Blessings(picks)
    self:SetPart(me.name, assign, Overrides(picks, assign), Aura(picks))
    Remember()
    self:PlanChanged()
end

---Auto-assign was pressed: what it gave you takes the place of your choices.
function Addon:ForgetPicks()
    if not seen then return end
    local me = self.me --[[@as AddonPaladin]]
    local picks = self.db.char.picks
    wipe(picks.assign)
    wipe(picks.players)
    picks.aura = nil
    for player in pairs(me.overrides) do
        picks.players[player] = true
    end
    Remember()
end
