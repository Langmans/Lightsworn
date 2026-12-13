local _, ns = ...

-- Which buffs are a flask's or food's, and whether one is worth it for who has it: LibWellFed knows.

---@type Addon
local Addon = ns
local WellFed = LibStub("LibWellFed-1.0") --[[@as LibWellFed]]

for id, kind in pairs(WellFed:GetBuffs()) do
    Addon.buffBySpell[id] = kind
end

---What is wrong with a member's flask or food: it does nothing for how they play, or is too little for their
---level. nil when it is fine, when that is unknown, or for any other buff.
---@param aura AuraData
---@param unit string
---@return string? flaw "wrong" or "weak"
function Addon.FlawOf(aura, unit)
    local member = Addon.memberByUnit[unit]
    return member and WellFed:Judge(aura, member.class, member.spec, UnitLevel(unit))
end
