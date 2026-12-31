local _, ns = ...

-- A taunt before all else, when you tank and your target attacks somebody who does not. On Forever the Judgement of
-- Seal of Fury taunts, so with another seal on that seal comes first. Whom a mob attacks can be read in combat.

---@type Addon
local Addon = ns
local Yes = Addon.Yes
local M = Addon:GetModule("Priority") --[[@as AddonPriority]]

local ATTACKS = 2 -- UnitThreatSituation from here on: the mob is after that unit
local CONTROLLED = "HARMFUL|CROWD_CONTROL"
local NAME_FONT = 13

local FURY = Addon.sealByKey.fury.spells
-- In the order to cast them. `chance`: they glow with the spells that are only possible at times.
---@type AddonPrioritySpell[]
local TAUNTS = {
    { key = "tauntSeal", ranks = FURY, taunt = true, chance = true },
    { key = "tauntJudgement", ranks = M.SPELLS.judgement.ranks, sealed = true, taunt = true, chance = true },
    { key = "tauntSwift", ranks = M.SPELLS.swiftJudgement.ranks, sealed = true, taunt = true, chance = true },
}
---@type AddonPrioritySpell[]
local NONE = {}

---Whether you know what it takes.
---@return boolean
function M:CanTaunt()
    return self:Have(TAUNTS[1]) ~= nil and self:Have(TAUNTS[2]) ~= nil
end

---What goes before the list.
---@return AddonPrioritySpell[]
function M:Taunts()
    return self.db.profile.taunt and self:CanTaunt() and TAUNTS or NONE
end

---Whether you are a tank now: by your specialization, or with Righteous Fury on.
---@return boolean
local function IsTank()
    if Addon.tanking then return true end
    local buffs = Addon.ownBuffs
    return buffs ~= nil and Addon.Coverage.Has(buffs, "fury", GetTime()) or false
end

---@param unit string
---@return boolean
local function IsAttacked(unit)
    local threat = UnitThreatSituation(unit, "target")
    return canaccessvalue(threat) and threat ~= nil and threat >= ATTACKS
end

---Whether your target is stunned, a sheep and so on; false while the game does not say.
---@return boolean
local function IsControlled()
    local ok, auras = pcall(C_UnitAuras.GetUnitAuraInstanceIDs, "target", CONTROLLED, 1)
    return ok and auras[1] ~= nil
end

---The member of your group your target attacks, when a taunt helps: not you, nor another tank.
---@return AddonMember?
function M.Victim()
    if not IsTank() or not Yes(UnitCanAttack("player", "target")) or IsAttacked("player") then return nil end
    for _, member in ipairs(Addon.members) do
        if IsAttacked(member.unit) then return not Addon.Tanks(member) and not IsControlled() and member or nil end
    end
    return nil
end

---Writes above a taunt's icon whom the target attacks.
---@param shown AddonPriorityIcon
---@param victim AddonMember
function M.NameVictim(shown, victim)
    if not shown.victim then
        shown.victim = Addon.Skin.Text(shown.front, NAME_FONT)
        shown.victim:SetPoint("BOTTOM", shown.front, "TOP", 0, 3)
    end
    shown.victim:SetText(Addon.ClassTag(victim.class, Addon.ShortName(victim.name)))
end
