local _, ns = ...

-- What you keep on yourself: the aura assigned to you, and Righteous Fury. Whether they are on comes
-- from Core\Buffs.lua (Addon.ownBuffs).

---@type Addon
local Addon = ns
local status = Addon.status
local furyModes = Addon.furyModes

local PROTECTION = 2 -- its tab on Era

Addon.FURY_LOW = 300 -- seconds left at which Righteous Fury is worth casting again
Addon.tanking = false

---The aura to cast; nil when none is assigned to you or you don't know it.
---@return string?
function Addon:OwnAuraSpell()
    local me = self.me
    if not me or not me.aura then return nil end
    local key = me.aura --[[@as string]]
    local known = me.auras[key]
    return known and self.CastName(self.auraDefs[key].ranks[known.rank]) or nil
end

---Righteous Fury; nil when you don't know it, or want nothing to do with it.
---@return string?
function Addon:FurySpell()
    if not self.me or self.db.profile.furyMode == furyModes.never then return nil end
    return C_SpellBook.IsSpellKnown(self.RIGHTEOUS_FURY) and self.CastName(self.RIGHTEOUS_FURY) or nil
end

---Whether Righteous Fury should be on.
---@return boolean
function Addon:WantsFury()
    local mode = self.db.profile.furyMode --[[@as string]]
    return mode == furyModes.always or mode == furyModes.tank and self.tanking
end

---How your aura or Righteous Fury does. "some" is Righteous Fury on though it should not be.
---@param key string? an aura, or "fury"
---@param wanted boolean
---@return string status an Addon.status value
---@return number? expires
function Addon:OwnStatus(key, wanted)
    if not key then return status.none end
    local buffs = self.ownBuffs
    if buffs and self.Coverage.Has(buffs, key, GetTime()) then
        local expires = buffs[key]
        return wanted and status.good or status.some, expires > 0 and expires or nil
    end
    if not wanted then return status.none end
    return buffs and status.missing or status.unknown
end

---Whether Righteous Fury is on though it should not be.
---@return boolean
function Addon:HasFuryExtra()
    return self:FurySpell() ~= nil and self:OwnStatus("fury", self:WantsFury()) == status.some
end

---Whether your aura or Righteous Fury needs a cast now.
---@param key string?
---@param wanted boolean
---@return boolean
function Addon:OwnDue(key, wanted)
    local state, expires = self:OwnStatus(key, wanted)
    if state == status.missing then return true end
    return state == status.good and expires ~= nil and expires - GetTime() < self:Lasting(self.FURY_LOW)
end

---Notes whether you tank.
---@param tanking boolean
local function SetTanking(tanking)
    if Addon.tanking == tanking then return end
    Addon.tanking = tanking
    Addon:QueueRefresh()
end

---Era names no specialization: there you tank with more points in Protection than in either other.
---@param spent number[] talent points by tab
function Addon:ReadTanking(spent)
    local most = 0
    for tab, count in ipairs(spent) do
        if tab ~= PROTECTION then most = math.max(most, count) end
    end
    SetTanking((spent[PROTECTION] or 0) > most)
end

---Follows your specialization's role through LibSpecialization, which tells of every change.
---@param specs AddonLibSpecialization
function Addon:FollowRole(specs)
    local function ReadRole()
        local _, role = specs.MySpecialization()
        SetTanking(role == "TANK")
    end
    specs.RegisterPlayerSpecChange(self, ReadRole)
    ReadRole()
end
