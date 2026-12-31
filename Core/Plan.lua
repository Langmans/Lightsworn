local _, ns = ...

-- Who gives what: per paladin the blessings and auras they know, a blessing per class, overrides for
-- single players and the aura they hold. Takes the group's messages and applies PallyPower's rule of
-- who may change whom. Pure: no game calls.

---@type Addon
local Addon = ns
local kinds = Addon.Wire.kinds

---@class AddonPlan
local Plan = {}
Plan.__index = Plan
Addon.Plan = Plan

---@param me string the player's own name
---@return AddonPlan
function Plan.New(me)
    return setmetatable({ me = me, paladins = {}, names = {} }, Plan) --[[@as AddonPlan]]
end

---Lists the names again, after a paladin came or went.
function Plan:ListNames()
    wipe(self.names)
    for name in pairs(self.paladins) do
        self.names[#self.names + 1] = name
    end
    table.sort(self.names)
end

---A paladin of the plan, added when new.
---@param name string
---@return AddonPaladin
function Plan:Paladin(name)
    local paladin = self.paladins[name]
    if not paladin then
        paladin =
            { name = name, known = {}, auras = {}, seals = {}, assign = {}, overrides = {}, free = false, symbols = 0 }
        paladin.heard, paladin.rescues = name == self.me, {}
        self.paladins[name] = paladin
        self:ListNames()
    end
    return paladin
end

---The paladins' names in alphabetical order: the plan's own list, to read only.
---@return string[]
function Plan:Names()
    return self.names
end

---Forgets the paladins who left the group; never yourself.
---@param inGroup fun(name: string): boolean
function Plan:Prune(inGroup)
    for name in pairs(self.paladins) do
        if name ~= self.me and not inGroup(name) then self.paladins[name] = nil end
    end
    self:ListNames()
end

---What a paladin gives a player: their override, else the blessing of their class.
---@param paladin AddonPaladin
---@param member AddonMember
---@return string? key
function Plan.BlessingFor(paladin, member)
    return paladin.overrides[member.name] or paladin.assign[member.class]
end

---Fills a table with another's content. The table itself stays: your own are the saved ones.
---@param target table<string, string>
---@param source table<string, string>
local function Replace(target, source)
    wipe(target)
    for key, value in pairs(source) do
        target[key] = value
    end
end

---Gives a paladin this blessing per class, and no other.
---@param name string
---@param assign table<string, string>
function Plan:SetRow(name, assign)
    Replace(self:Paladin(name).assign, assign)
end

---Takes away every assignment of a paladin.
---@param name string
---@param keepAura boolean? the seal too
function Plan:Clear(name, keepAura)
    local paladin = self:Paladin(name)
    wipe(paladin.assign)
    wipe(paladin.overrides)
    if not keepAura then
        paladin.aura, paladin.seal = nil, nil
    end
end

-- What a message about one paladin changes, for a sender who may.
---@type table<string, fun(paladin: AddonPaladin, message: AddonMessage)>
local edits = {
    ---@param paladin AddonPaladin
    ---@param message AddonMessage
    [kinds.assign] = function(paladin, message)
        paladin.assign[message.class] = message.key
    end,
    ---@param paladin AddonPaladin
    ---@param message AddonMessage
    [kinds.passign] = function(paladin, message)
        Replace(paladin.assign, message.assign)
    end,
    ---@param paladin AddonPaladin
    ---@param message AddonMessage
    [kinds.massign] = function(paladin, message)
        for _, class in ipairs(Addon.CLASS_ORDER) do
            paladin.assign[class] = message.key
        end
    end,
    ---@param paladin AddonPaladin
    ---@param message AddonMessage
    [kinds.aassign] = function(paladin, message)
        paladin.aura = message.aura
    end,
}

-- What a paladin says about themselves.
---@type table<string, fun(paladin: AddonPaladin, message: AddonMessage)>
local reports = {
    ---@param paladin AddonPaladin
    ---@param message AddonMessage
    [kinds.self] = function(paladin, message)
        paladin.known = message.known
        Replace(paladin.assign, message.assign)
    end,
    ---@param paladin AddonPaladin
    ---@param message AddonMessage
    [kinds.auras] = function(paladin, message)
        paladin.auras, paladin.aura = message.known, message.aura
    end,
    ---@param paladin AddonPaladin
    ---@param message AddonMessage
    [kinds.status] = function(paladin, message)
        paladin.free = message.free
        paladin.symbols = message.symbols or paladin.symbols
        Addon.TakeRescues(paladin, message.cooldowns)
    end,
}

---Whether a group member may change a paladin. PallyPower's rule: your own row is yours; a leader or
---assistant may change everyone's, and anyone may change one with free assign on.
---@param sender string
---@param name string
---@param isLead fun(name: string): boolean
---@return boolean
function Plan:MayChange(sender, name, isLead)
    local paladin = self.paladins[name]
    return name == sender or isLead(sender) or (paladin ~= nil and paladin.free)
end

---Takes a message from a group member.
---@param sender string
---@param message AddonMessage
---@param isLead fun(name: string): boolean
---@return boolean changed
---@return boolean mine your own row changed
function Plan:Apply(sender, message, isLead)
    local report = reports[message.kind]
    if report then
        local paladin = self:Paladin(sender)
        if not paladin.heard then
            -- Their addon says it all; what was guessed and given until now goes.
            paladin.heard = true
            paladin.known, paladin.auras = {}, {}
            -- But not the seal, of which most addons say nothing.
            local seal = paladin.seal
            self:Clear(sender)
            paladin.seal = seal
        end
        report(paladin, message)
        return true, sender == self.me
    end

    local changed, mine = false, false
    ---@param name string
    local function Changed(name)
        changed, mine = true, mine or name == self.me
    end

    local edit = edits[message.kind]
    if edit and self:MayChange(sender, message.name, isLead) then
        edit(self:Paladin(message.name), message)
        Changed(message.name)
    elseif message.kind == kinds.nassign then
        for _, entry in ipairs(message.entries) do
            local name = entry.name
            if name and self:MayChange(sender, name, isLead) then
                self:Paladin(name).overrides[entry.player] = entry.key
                Changed(name)
            end
        end
    elseif message.kind == kinds.clear then
        for name in pairs(self.paladins) do
            if self:MayChange(sender, name, isLead) then
                self:Clear(name, message.keepAuras)
                Changed(name)
            end
        end
    end
    return changed, mine
end
