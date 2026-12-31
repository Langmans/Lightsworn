local _, ns = ...

-- Your part without a click: what Auto-assign would hand out, but for what you chose yourself.
-- The only paladin of a group gives everything. Those choices (db.char.picks) are kept for the next group;
-- what you emptied stays so until you leave this one.
-- With other paladins it goes by itself in a group the game made (battleground, group finder), where
-- nobody assigns anybody: each class gets the best that no other paladin gives. What you choose there is for
-- that group. Everyone's addon may do the same, so each waits for its own turn: two who move at once would
-- keep taking the same one.

---@type Addon
local Addon = ns

local SHARE_DELAY = 4 -- seconds before the first one's turn: after joining the others speak first
local TURN = 1 -- seconds between the turns

-- Your part as it was last seen here; what differs from it since is a choice of yours, or of a leader's.
-- nil while it is not filled in by itself.
---@type AddonPart?
local seen
-- Whether it is shared with other paladins, and whether the game made the group.
local sharing = false
---@type boolean?
local gameMade

---@param name string
---@return boolean
local function IsMe(name)
    return name == Addon.player
end

local function Remember()
    local me = Addon.me --[[@as AddonPaladin]]
    seen = { assign = CopyTable(me.assign), overrides = CopyTable(me.overrides), aura = me.aura }
end

---Forgets what was for one group only: what was emptied, and what somebody else gave you.
---@param picks AddonPicks
local function DropPassing(picks)
    for class in pairs(picks.lent) do
        picks.assign[class] = nil
    end
    wipe(picks.lent)
    for _, choices in ipairs({ picks.assign, picks.players }) do
        for key, choice in pairs(choices) do
            if choice == false then choices[key] = nil end
        end
    end
    picks.aura = picks.aura or nil
end

---Notes what changed in your part since it was last seen.
---@param byGroup boolean by somebody else's message
function Addon:NotePicks(byGroup)
    if not seen then return end
    local me = self.me --[[@as AddonPaladin]]
    local picks = self.db.char.picks --[[@as AddonPicks]]
    for _, class in ipairs(self.CLASS_ORDER) do
        local key = me.assign[class]
        if key ~= seen.assign[class] then
            picks.assign[class], picks.lent[class] = key or false, byGroup or sharing or nil
        end
    end
    for player in pairs(seen.overrides) do
        if not me.overrides[player] then picks.players[player] = false end
    end
    for player, key in pairs(me.overrides) do
        if key ~= seen.overrides[player] then picks.players[player] = nil end
    end
    if me.aura ~= seen.aura then picks.aura = me.aura or false end
    if not IsInGroup() then DropPassing(picks) end
    Remember()
end

---Whether another paladin gives a class this blessing.
---@param class string
---@param key string
---@return boolean
local function IsGiven(class, key)
    for name, paladin in pairs(Addon.plan.paladins) do
        if not IsMe(name) and paladin.assign[class] == key then return true end
    end
    return false
end

---The blessing per class: what you chose, else the best. A choice from an earlier group gives way to who
---gives the same here.
---@param picks AddonPicks
---@return table<string, string>
local function Blessings(picks)
    local me = Addon.me --[[@as AddonPaladin]]
    local assign = Addon.AutoAssign.Blessings(Addon.plan, Addon.CLASS_ORDER, Addon.members, IsMe)[me.name]
    for class, key in pairs(picks.assign) do
        if not key then
            assign[class] = nil
        elseif me.known[key] and (picks.lent[class] or not IsGiven(class, key)) then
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
function Addon:AuraOn()
    for _, key in ipairs(self.AURA_ORDER) do
        if self:OwnStatus(key, true) == self.status.good then return key end
    end
    return nil
end

---Whether another paladin's aura is the same and reaches you.
---@param key string
---@return boolean
local function IsAuraGiven(key)
    local Place, AuraOf, GroupOf = Addon.AutoAssign.Place, Addon.AutoAssign.AuraOf, Addon.GroupOf
    local here = Place(key, GroupOf(Addon.player) or 1)
    for name in pairs(Addon.plan.paladins) do
        local same = not IsMe(name) and AuraOf(Addon.plan, name) == key
        if same and Place(key, GroupOf(name) or 1) == here then return true end
    end
    return false
end

---The aura: what you chose, else of those nobody else gives the one in the options, else the one that is
---on, else the one you had, else the best.
---@param picks AddonPicks
---@return string?
local function Aura(picks)
    if picks.aura == false then return nil end
    local me = Addon.me --[[@as AddonPaladin]]
    if picks.aura and me.auras[picks.aura] then return picks.aura end
    local wish = Addon.AutoAssign.wishes.aura
    for _, key in ipairs({ wish or "", Addon:AuraOn() or "", me.aura or "" }) do
        if me.auras[key] and not IsAuraGiven(key) then
            return key --[[@as string]]
        end
    end
    return Addon.AutoAssign.Auras(Addon.plan, Addon.GroupOf, IsMe)[me.name]
end

---Fills in your part now, if it is still filled in by itself.
function Addon:FillNow()
    local me = self.me --[[@as AddonPaladin]]
    -- The client may not have told your spells yet.
    if not seen or not next(me.known) then return end
    local picks = self.db.char.picks --[[@as AddonPicks]]
    local assign = Blessings(picks)
    self:SetPart(me.name, assign, Overrides(picks, assign), Aura(picks), me.seal)
    Remember()
    self:PlanChanged()
end

---Fills in your part on your turn, when you share the blessings with other paladins: something of theirs
---changed. The turns go by name, and a bit of chance parts two whose addons count differently.
function Addon:FillShared()
    if not sharing then return end
    local turn = 0
    for index, name in ipairs(self.plan:Names()) do
        if IsMe(name) then turn = index - 1 end
    end
    self:Soon("FillNow", SHARE_DELAY + turn * TURN + math.random() * TURN / 2)
end

---Fills in your part: now as the group's only paladin, on your turn with others in a group the game made.
function Addon:FillPart()
    if not self.me then return end
    local picks = self.db.char.picks --[[@as AddonPicks]]
    local byGame = IsInGroup(LE_PARTY_CATEGORY_INSTANCE)
    if gameMade ~= nil and byGame ~= gameMade then DropPassing(picks) end
    gameMade = byGame

    local alone = self:IsOnlyPaladin()
    if not self.db.profile.soloAssign or not (alone or byGame) then
        seen, sharing = nil, false
        return
    end
    sharing = not alone
    if not IsInGroup() then
        DropPassing(picks)
        Remember()
        return
    end
    if not seen then Remember() end
    if alone then
        self:FillNow()
    else
        self:FillShared()
    end
end

---Auto-assign was pressed: what it gave you takes the place of your choices.
function Addon:ForgetPicks()
    if not seen then return end
    local me = self.me --[[@as AddonPaladin]]
    local picks = self.db.char.picks --[[@as AddonPicks]]
    wipe(picks.assign)
    wipe(picks.players)
    wipe(picks.lent)
    picks.aura = nil
    for player in pairs(me.overrides) do
        picks.players[player] = true
    end
    Remember()
end
