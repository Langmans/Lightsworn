local _, ns = ...

-- Which buffs are a flask's or food's, what they are called here, and whether one is worth it for who has it:
-- LibWellFed knows.

---@type Addon
local Addon = ns
local M = Addon:GetModule("GroupCheck") --[[@as AddonGroupCheck]]
local L = Addon.L
local WellFed = LibStub("LibWellFed-1.0") --[[@as LibWellFed]]

for id, kind in pairs(WellFed:GetBuffs()) do
    Addon.buffBySpell[id] = kind
end

---What is wrong with a member's flask or food: it does nothing for how they play, or is further below their
---level than the settings allow. nil when it is fine, when that is unknown, or for any other buff.
---@param aura AuraData
---@param unit string
---@return string? flaw "wrong" or "weak"
function M.answers.FlawOf(aura, unit)
    local member = Addon.memberByUnit[unit]
    local behind = M.db.profile.foodBehind --[[@as number]]
    return member and WellFed:Judge(aura, member.class, member.spec, UnitLevel(unit), behind)
end

---What somebody's flask or food is, for a tooltip: the flask's name, or what the food gives and its level. Nearly
---all food leaves a buff of the same name.
---@param aura AuraData one whose spell can be read
---@return string
function M.answers.SupplyText(aura)
    local id = aura.spellId --[[@as number]]
    local isFood = WellFed:GetKind(id) == WellFed.kinds.food
    local stat = WellFed:GetStat(id) or WellFed.stats.nothing
    local text = not isFood and C_Spell.GetSpellName(id) or L["STAT_" .. stat:upper()]
    local level = WellFed:GetAuraLevel(aura)
    if level then text = L.FOOD_LEVEL:format(text, level) end
    return Addon.WithIcon(C_Spell.GetSpellTexture(id), text)
end
