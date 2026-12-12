local _, ns = ...

-- Which blessings the group's members have and when they run out. Forever hides buffs from addons at
-- times (secret values, in combat and in battlegrounds): then the last ones read stand, and they
-- still run out on time.

---@type Addon
local Addon = ns

local READ_DELAY = 0.2 -- seconds to gather a burst of UNIT_AURA into one read

---Player -> blessing -> when it runs out, 0 for never. No entry for a player never read.
---@type table<string, table<string, number>>
Addon.buffs = {}

-- The members to read, and what is being read.
---@type table<AddonMember, boolean>
local changed = {}
---@type table<string, number>
local found = {}

---Reads a member's blessings into `found`. False when the client won't say.
---@param unit string
---@return boolean
local function Read(unit)
    wipe(found)
    local index = 1
    while true do
        -- The client may also refuse the call outright.
        local ok, aura = pcall(C_UnitAuras.GetAuraDataByIndex, unit, index, "HELPFUL")
        if not ok then return false end
        if aura == nil then return true end
        if not Addon.Readable(aura) or not Addon.Readable(aura.spellId) then return false end
        local key = Addon.blessingBySpell[
            aura.spellId --[[@as number]]
        ]
        if key then found[key] = Addon.Readable(aura.expirationTime) and aura.expirationTime or 0 end
        index = index + 1
    end
end

---Reads the members whose buffs changed. One out of sight keeps what they had.
function Addon:ReadBuffs()
    for member in pairs(changed) do
        if UnitIsVisible(member.unit) and Read(member.unit) then
            local buffs = self.buffs[member.name]
            if not buffs then
                buffs = {}
                self.buffs[member.name] = buffs
            end
            wipe(buffs)
            for key, expires in pairs(found) do
                buffs[key] = expires
            end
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

---@param _ string the event
---@param unit string
function Addon:OnUnitAura(_, unit)
    local member = self.memberByUnit[unit]
    if member then self:BuffsChanged(member) end
end
