local _, ns = ...

-- Which blessings and other buffs the group's members have, and when they run out. Forever hides buffs
-- from addons at times (secret values, in combat and in battlegrounds): then the last ones read stand,
-- and they still run out on time.

---@type Addon
local Addon = ns

local READ_DELAY = 0.2 -- seconds to gather a burst of UNIT_AURA into one read

---Player -> blessing or other buff -> when it runs out, 0 for never. No entry for a player never read.
---@type table<string, table<string, number>>
Addon.buffs = {}
---Player -> what they have of flasks and food, by the same keys -> what it is, for a tooltip.
---@type table<string, table<string, string>>
Addon.supplies = {}

-- Camp Benefits (Forever): one buff whose tooltip has a line per thing at the camp. Three give a lesser
-- blessing, which yours replaces. The lines name the thing in English; elsewhere it counts as nothing.
local CAMP = 1229741
local CAMP_GIVES = { lodestone = "might", ["mana well"] = "wisdom", ["fish bowl"] = "kings" }

---Player -> the aura they cast on themselves, as last read: what a paladin runs.
---@type table<string, string>
Addon.running = {}
---Player -> the blessings they have only the camp's lesser version of, as last read.
---@type table<string, table<string, boolean>>
Addon.camp = {}

-- The members to read, and what is being read.
---@type table<AddonMember, boolean>
local changed = {}
---@type table<string, number>
local found = {}
---@type table<string, string>
local texts = {}
-- Of the unit read last: the aura it cast on itself, and the instance of its Camp Benefits.
---@type string?, number?
local ranAura, campInstance

---Reads a unit's buffs: key -> when it runs out, in a table the next call uses again. nil when the
---client won't say.
---@param unit string
---@param filter string
---@param keyBySpell table<number, string> the buffs to look for
---@return table<string, number>?
function Addon.ReadAuras(unit, filter, keyBySpell)
    wipe(found)
    wipe(texts)
    ranAura, campInstance = nil, nil
    local index = 1
    while true do
        -- The client may also refuse the call outright.
        local ok, aura = pcall(C_UnitAuras.GetAuraDataByIndex, unit, index, filter)
        if not ok then return nil end
        if aura == nil then return found end
        if not Addon.Readable(aura) or not Addon.Readable(aura.spellId) then return nil end
        local id = aura.spellId --[[@as number]]
        local key = keyBySpell[id]
        local def = key and Addon.otherDefs[key]
        local flawed = def and def.flawed
        if flawed then
            key = flawed[Addon.FlawOf(aura, unit) or ""] or key
            texts[key] = Addon.SupplyText(aura)
        end
        if key then
            found[key] = Addon.Readable(aura.expirationTime) and aura.expirationTime or 0
            if Addon.Readable(aura.sourceUnit) then Addon:SeenFrom(aura.sourceUnit, key, unit) end
        end
        local own = Addon.ownBySpell[id]
        local mine = Addon.Readable(aura.sourceUnit) and Addon.FullName(aura.sourceUnit) == Addon.FullName(unit)
        if own and Addon.auraDefs[own] and mine then ranAura = own end
        if id == CAMP and Addon.Readable(aura.auraInstanceID) then campInstance = aura.auraInstanceID end
        index = index + 1
    end
end

---A table with what was just read in it instead of what it had.
---@generic T
---@param kept table<string, T>? nil for a new one
---@param read table<string, T> `found` or `texts`
---@return table<string, T>
local function Keep(kept, read)
    kept = wipe(kept or {})
    for key, value in pairs(read) do
        kept[key] = value
    end
    return kept
end

---Which blessings a unit's Camp Benefits gives the lesser version of, into `gives`, from its tooltip.
---@param unit string
---@param instance number
---@param gives table<string, boolean>
local function ReadCamp(unit, instance, gives)
    local ok, data = pcall(C_TooltipInfo.GetUnitBuffByAuraInstanceID, unit, instance)
    if not ok or not data then return end
    for _, line in ipairs(data.lines) do
        local text = line.leftText --[[@as string]]
        if Addon.Readable(text) then
            for thing in text:gmatch("([^\n:]+):") do
                local key = CAMP_GIVES[strtrim(thing):lower()]
                if key then gives[key] = true end
            end
        end
    end
end

---Reads the members whose buffs changed. One out of sight keeps what they had.
function Addon:ReadBuffs()
    for member in pairs(changed) do
        if UnitIsVisible(member.unit) and self.ReadAuras(member.unit, "HELPFUL", self.buffBySpell) then
            local name = member.name
            self.buffs[name] = Keep(self.buffs[name], found)
            self.supplies[name] = Keep(self.supplies[name], texts)
            if self.running[name] ~= ranAura then
                self.running[name] = ranAura
                if name ~= self.player then self:FillShared() end
            end
            self.camp[name] = campInstance and wipe(self.camp[name] or {}) or nil
            if campInstance then ReadCamp(member.unit, campInstance, self.camp[name]) end
        end
        -- Another paladin's aura is on you as well; PLAYER leaves only what you cast.
        if member.name == self.player and self.ReadAuras("player", "HELPFUL|PLAYER", self.ownBySpell) then
            self.ownBuffs = Keep(self.ownBuffs, found)
        end
    end
    wipe(changed)
    self:QueueRefresh()
end

---Has a member's buffs read shortly.
---@param member AddonMember
function Addon:BuffsChanged(member)
    changed[member] = true
    self:Soon("ReadBuffs", READ_DELAY)
end

---Has everybody's buffs read again: what they count as may have changed.
function Addon:ReadAllBuffs()
    for _, member in ipairs(self.members) do
        self:BuffsChanged(member)
    end
end

---@param _ string the event
---@param unit string
function Addon:OnUnitAura(_, unit)
    local member = self.memberByUnit[unit]
    if member then self:BuffsChanged(member) end
    self:SocialAura(unit)
end
