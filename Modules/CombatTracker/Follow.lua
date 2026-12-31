local _, ns = ...

-- Forbearance in the place of Divine Shield. Both begin at once and Forbearance lasts longer, so its part of the
-- drawing is hidden until the shield is gone. The game doesn't tell in a fight when that is, so it goes by your
-- own cast and how long that shield lasts. Forbearance without a shield of yours shows at once.

---@type Addon
local Addon = ns
local M = Addon:GetModule("CombatTracker") --[[@as AddonCombatTracker]]

-- In seconds, by the spell of each rank.
M.SHIELD_LASTS = { [498] = 6, [5573] = 8, [642] = 10, [1020] = 12, [1311015] = 8 }
local gone = 0 -- when your last shield is

---The buff in whose place this one shows, when it does.
---@param buff AddonTrackerBuff
---@return AddonTrackerBuff?
function M:Follows(buff)
    if not buff.follows or not self.db.profile.followShield then return end
    for _, first in ipairs(self.buffs) do
        if first.key == buff.follows then
            return self.db.char.places[first.key] ~= self.NEVER and self:Has(first) and first or nil
        end
    end
end

---Shows what comes after the shield, or hides it as long as that lasts.
function M:ShowAfter()
    local after = self.build and self.build.after
    if not after then return end
    local left = gone - GetTime()
    after:SetAlpha(left > 0 and 0 or 1)
    if left > 0 then
        Addon.Soon(self --[[@as Addon]], "ShowAfter", left)
    end
end

---You cast something: a shield?
---@param spell number
function M:ShieldCast(spell)
    local lasts = self.SHIELD_LASTS[spell]
    if not lasts then return end
    gone = GetTime() + lasts
    self:ShowAfter()
end
