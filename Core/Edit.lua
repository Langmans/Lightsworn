local _, ns = ...

-- Changing the plan from the window: each change is made here, told to the group, and refused when
-- the group's addons would refuse it too.

---@type Addon
local Addon = ns
local L = Addon.L
local Wire = Addon.Wire

---Whether you may change a paladin's assignments, by the rule the receivers apply. In a group the
---game made (battleground, group finder) its leader has no say.
---@param name string
---@return boolean
function Addon:CanEdit(name)
    if name == self.player then return true end
    if self.plan.paladins[name].free then return true end
    return not IsInGroup(LE_PARTY_CATEGORY_INSTANCE) and self.IsLead(self.player)
end

---@param name string
---@return boolean
local function CanEdit(name)
    return Addon:CanEdit(name)
end

---The paladins you may change who know a blessing, in order.
---@param key string
---@return string[]
function Addon:PaladinsFor(key)
    ---@type string[]
    local names = {}
    for _, name in ipairs(self.plan:Names()) do
        if self.plan.paladins[name].known[key] and self:CanEdit(name) then names[#names + 1] = name end
    end
    return names
end

---@param name string
---@param class string
---@param key string? nil for none
local function Assign(name, class, key)
    Addon.plan.paladins[name].assign[class] = key
    Addon:Send(Wire.Assign(name, class, key))
end

---Gives a class a blessing from a paladin, or takes theirs away. A cell needs one paladin: who had it
---gets what this one gave before, when they know it. False when it may not or can't be.
---@param name string
---@param class string
---@param key string? nil for none
---@return boolean
function Addon:SetBlessing(name, class, key)
    local paladin = self.plan.paladins[name]
    if not self:CanEdit(name) or (key and not paladin.known[key]) then return false end
    local before = paladin.assign[class]
    if key then
        for other, theirs in pairs(self.plan.paladins) do
            if other ~= name and theirs.assign[class] == key and self:CanEdit(other) then
                Assign(other, class, before and theirs.known[before] and before or nil)
            end
        end
    end
    Assign(name, class, key)
    self:PlanChanged()
    if key then self.tour:Did(self.tourSteps.give) end
    return true
end

---The first of these paladins who gives a class this blessing.
---@param names string[]
---@param class string
---@param key string
---@return number index 0 for nobody
local function Holder(names, class, key)
    for index, name in ipairs(names) do
        if Addon.plan.paladins[name].assign[class] == key then return index end
    end
    return 0
end

---Nobody you may change gives a class this blessing any more.
---@param class string
---@param key string
function Addon:ClearCell(class, key)
    for _, name in ipairs(self:PaladinsFor(key)) do
        if self.plan.paladins[name].assign[class] == key then self:SetBlessing(name, class, nil) end
    end
end

---The next paladin who can, then nobody, then the first again.
---@param class string
---@param key string
---@param step number 1 or -1
function Addon:CycleBlessing(class, key, step)
    local names = self:PaladinsFor(key)
    local index = (Holder(names, class, key) + step) % (#names + 1)
    if index == 0 then
        self:ClearCell(class, key)
    else
        self:SetBlessing(names[index], class, key)
    end
end

---Gives one player a blessing of their own from a paladin; the one of their class ends it.
---@param name string
---@param member AddonMember
---@param key string?
---@return boolean
function Addon:SetOverride(name, member, key)
    local paladin = self.plan.paladins[name]
    if not self:CanEdit(name) or (key and not paladin.known[key]) then return false end
    ---@type string?
    local override = key ~= paladin.assign[member.class] and key or nil
    paladin.overrides[member.name] = override
    -- A choice of yours, also while your row is not filled in by itself.
    if override and name == self.player then self.db.char.picks.players[member.name] = nil end
    self:SendOverrides(name, { [member.name] = override or false })
    self:PlanChanged()
    return true
end

---What a player always gets from Auto-assign and where your row fills itself in, by their whole name. It takes
---the place of a blessing of yours for them alone.
---@param player string
---@param key string? nil for nothing special
function Addon:SetWish(player, key)
    self.db.profile.wishes.players[player] = key
    self.db.char.picks.players[player] = true
    self:FillPart()
    self:UpdateMatrix()
end

---@param name string
---@param aura string? nil for none
---@return boolean
function Addon:SetAura(name, aura)
    local paladin = self.plan.paladins[name]
    if not self:CanEdit(name) or (aura and not paladin.auras[aura]) then return false end
    paladin.aura = aura
    self:Send(Wire.Aura(name, aura))
    self:PlanChanged()
    return true
end

---The next aura or seal of those somebody knows, then none, then the first again.
---@param order string[]
---@param known table<string, AddonKnown>
---@param current string?
---@param step number 1 or -1
---@return string? key nil for none
function Addon.NextKnown(order, known, current, step)
    ---@type string[]
    local keys = {}
    local index = 0
    for _, key in ipairs(order) do
        if known[key] then
            keys[#keys + 1] = key
            if key == current then index = #keys end
        end
    end
    return keys[(index + step) % (#keys + 1)]
end

---The next aura a paladin knows, then none, then the first again.
---@param name string
---@param step number 1 or -1
function Addon:CycleAura(name, step)
    local paladin = self.plan.paladins[name]
    self:SetAura(name, self.NextKnown(self.AURA_ORDER, paladin.auras, paladin.aura, step))
end

---Makes a paladin's whole part as given, and tells the group what changed. Ask CanEdit first, and end
---with PlanChanged.
---@param name string
---@param assign table<string, string>
---@param overrides table<string, string>
---@param aura string?
---@param seal string?
function Addon:SetPart(name, assign, overrides, aura, seal)
    local paladin = self.plan.paladins[name]
    local before = Wire.Row(name, paladin.assign)
    self.plan:SetRow(name, assign)
    local row = Wire.Row(name, paladin.assign)
    if row ~= before then self:Send(row) end

    ---@type table<string, string|false>
    local changes = {}
    for player in pairs(paladin.overrides) do
        if not overrides[player] then changes[player] = false end
    end
    for player, key in pairs(overrides) do
        if paladin.overrides[player] ~= key then changes[player] = key end
    end
    for player, key in pairs(changes) do
        paladin.overrides[player] = key or nil
    end
    self:SendOverrides(name, changes)

    if paladin.aura ~= aura then
        paladin.aura = aura
        self:Send(Wire.Aura(name, aura))
    end
    if paladin.seal ~= seal then
        paladin.seal = seal
        self:SendSeal(name, seal)
    end
end

---Hands out the blessings, auras and seals over the paladins you may change. The only paladin keeps the aura that
---is on, unless the options name one, and the seal they had.
function Addon:AutoAssignAll()
    local rows = self.AutoAssign.Blessings(self.plan, self.CLASS_ORDER, self.members, CanEdit)
    if not next(rows) then
        self:Print(L.NOTHING_TO_ASSIGN)
        return
    end
    local before = self:Snapshot()
    local overrides = self.AutoAssign.Overrides(self.plan, rows, self.members)
    local auras = self.AutoAssign.Auras(self.plan, self.GroupOf, CanEdit)
    if not self.AutoAssign.wishes.aura and self:IsOnlyPaladin() then
        auras[self.player] = self:AuraOn() or auras[self.player]
    end
    local handsOut = self.db.profile.seals and #self.plan:Names() > 1 --[[@as boolean]]
    local seals = self.AutoAssign.Seals(self.plan, CanEdit)
    for name, assign in pairs(rows) do
        local paladin = self.plan.paladins[name]
        if not handsOut then seals[name] = paladin.seal end
        self:SetPart(name, assign, overrides[name], auras[name], seals[name])
    end
    self:ForgetPicks()
    self:PlanChanged()
    self:KeepUndo(before, L.AUTO)
    self.tour:Did(self.tourSteps.auto)
end

---Takes away every assignment of the paladins you may change.
function Addon:ClearAll()
    self:ForgetReload()
    local before = self:Snapshot()
    for _, name in ipairs(self.plan:Names()) do
        if self:CanEdit(name) then self:SetPart(name, {}, {}) end
    end
    self:PlanChanged()
    self:KeepUndo(before, L.CLEAR)
end
