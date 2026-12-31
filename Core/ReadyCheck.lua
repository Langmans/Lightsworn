local _, ns = ...

-- A ready check: until the fight starts, or for two minutes, what has less than the settings' minutes
-- left counts as due, for the toasts, the key and the glow. And the paladins who tank without
-- Righteous Fury are looked for.

---@type Addon
local Addon = ns
local L = Addon.L
local Yes = Addon.Yes

local LENGTH = 120 -- seconds
local FURY_LOW = Addon.FURY_LOW

-- What to look for on another paladin.
---@type table<number, string>
local furyBySpell = { [Addon.RIGHTEOUS_FURY] = "fury" }

---When the one that goes on ends; nil without one.
---@type number?
local ends

---@return boolean
local function GoesOn()
    return ends ~= nil and GetTime() < ends
end
Addon.AtReadyCheck = GoesOn

---The seconds something must have left to be good: `usual`, or more during a ready check.
---@param usual number
---@return number
function Addon:Lasting(usual)
    return GoesOn() and math.max(usual, self.db.profile.pullMinutes * 60) or usual
end

---The same for your blessing on a player: the settings' seconds, or more during a ready check. Era's plain
---one never lasts as long as that check asks, so there only what the greater one gives must.
---@param member AddonMember
---@param key string
---@return number
function Addon:BlessingLasting(member, key)
    local low = self.db.profile.blessLow --[[@as number]]
    if self.isEra and not (self:WantsGreater(member.class, key) and self:CastFor(key, member, true)) then return low end
    return self:Lasting(low)
end

---How many of a class have your blessing, but not for long enough.
---@param class string
---@param key string
---@return number
function Addon:CountShort(class, key)
    local short, now = 0, GetTime()
    local me = self.me --[[@as AddonPaladin]]
    for _, member in ipairs(self.members) do
        if member.class == class and member.online and not member.dead and self.plan.BlessingFor(me, member) == key then
            local buffs = self.buffs[member.name]
            local has = self.Coverage.Has(buffs, key, now)
            if has and not self.Coverage.Has(buffs, key, now + self:BlessingLasting(member, key)) then
                short = short + 1
            end
        end
    end
    return short
end

---Whether a member tanks: as their addon or talents say, as main tank, by their role; you as your own
---specialization or talents say.
---@param member AddonMember
---@return boolean
function Addon.Tanks(member)
    if member.role == "TANK" then return true end
    if member.name == Addon.player then return Addon.tanking end
    if not member.unit then return false end
    if Yes(GetPartyAssignment("MAINTANK", member.unit)) then return true end
    local role = UnitGroupRolesAssigned(member.unit)
    if not Addon.Readable(role) then return false end
    return role --[[@as string]] == "TANK"
end
local Tanks = Addon.Tanks

---Whether a member heals: as their addon says, else by their role; a priest of whom neither tells counts.
---@param member AddonMember
---@return boolean
function Addon.Heals(member)
    if member.role then return member.role == "HEALER" end
    local role = UnitGroupRolesAssigned(member.unit)
    if not Addon.Readable(role) then return false end
    role = role --[[@as string]]
    if role ~= "NONE" then return role == "HEALER" end
    return member.class == "PRIEST"
end

---How long another paladin's Righteous Fury still lasts when that is too short; nil when it is fine, they
---don't tank, or their buffs can't be read. Only during a ready check.
---@param member AddonMember
---@return number? expires 0 when it is off
function Addon:TankWithoutFury(member)
    if not GoesOn() or member.class ~= "PALADIN" or member.name == self.player then return nil end
    if not member.online or member.dead or not member.visible or not Tanks(member) then return nil end
    local buffs = self.ReadAuras(member.unit, "HELPFUL", furyBySpell)
    if not buffs or self.Coverage.Has(buffs, "fury", GetTime() + self:Lasting(FURY_LOW)) then return nil end
    return buffs.fury or 0
end

---Tells every paladin who tanks and needs Righteous Fury, by whisper.
function Addon:WhisperTanks()
    if self.ChatClosed() then return end
    for _, member in ipairs(self.members) do
        local expires = self:TankWithoutFury(member)
        if expires and not self.IsQuiet(member.name) then
            local line = expires > 0 and L.TANK_LOW:format(self.NAME, self.TimeLeft(expires))
                or L.TANK_OFF:format(self.NAME)
            self:Say(line, "WHISPER", member.name)
            self:OfferStop(member.name)
        end
    end
end

function Addon:OnReadyCheck()
    ends = GetTime() + LENGTH
    self:RemindAgain()
end

---The fight starts.
function Addon.EndReadyCheck()
    ends = nil
end

function Addon:SetupReadyCheck()
    self:RegisterEvent("READY_CHECK", "OnReadyCheck")
end
