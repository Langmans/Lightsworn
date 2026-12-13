local _, ns = ...

-- Whose gear in a raid is worn down or broken, by LibDurability, which BigWigs and DBM bring too: everybody
-- with it tells theirs at each ready check, and when asked. Of others it isn't known.

---@type Addon
local Addon = ns
local L = Addon.L
local Durability = LibStub("LibDurability") --[[@as AddonLibDurability]]

local ASK_AGAIN = 60 -- seconds between two times

-- What a player has in the shape of Addon.buffs, for the same counting.
local WHOLE, WORN = { repairs = 0 }, {}

-- Player -> how whole their gear is in percent, -> how many pieces are broken, and -> that they were asked.
---@type table<string, number>, table<string, number>, table<string, boolean>
local percents, brokens, asked = {}, {}, {}
local lastAsked = -ASK_AGAIN

---Whether the settings want it here.
---@return boolean
function Addon:WantsRepairs()
    return self.db.profile.repairs --[[@as boolean]] and self.InOwnRaid()
end

---@param name string
---@param percent number
---@param broken number
local function Note(name, percent, broken)
    -- None of it with nothing broken: they wear nothing that can break.
    percents[name] = (percent > 0 or broken > 0) and percent or nil
    brokens[name] = broken
end

---Whether somebody should repair; nil when it isn't known.
---@param name string
---@return boolean?
local function IsWorn(name)
    local percent = percents[name]
    return percent and (percent < Addon.db.profile.repairBelow or brokens[name] > 0)
end

---How whole a player's gear is, in words and for the counting; nil when it isn't known.
---@param name string
---@return string? text
---@return table<string, number>? buffs
function Addon.RepairsOf(name)
    if name == Addon.player then Note(name, Durability.GetDurability()) end
    local worn = IsWorn(name)
    if worn == nil then return nil, nil end
    local percent, broken = percents[name], brokens[name]
    local text = broken > 0 and L.REPAIRS_BROKEN:format(percent, broken) or L.REPAIRS_PERCENT:format(percent)
    return text, worn and WORN or WHOLE
end

---Asks the group when somebody is new, or may have repaired by now. Not in a fight.
function Addon:AskRepairs()
    local now = GetTime()
    if now - lastAsked < ASK_AGAIN or not self:WantsRepairs() or InCombatLockdown() or self.ChatClosed() then return end
    local needed = false
    for _, member in ipairs(self.members) do
        local name = member.name
        if member.online and not member.owner and name ~= self.player then
            needed = needed or not asked[name] or IsWorn(name) == true
            asked[name] = true
        end
    end
    if not needed then return end
    lastAsked = now
    Durability:RequestDurability()
end

---You left the group.
function Addon.ForgetRepairs()
    wipe(percents)
    wipe(brokens)
    wipe(asked)
    lastAsked = -ASK_AGAIN
end

function Addon:SetupRepairs()
    Durability:Register(self, function(percent, broken, sender)
        local name = self.SenderName(sender)
        if not name then return end
        Note(name, percent, broken)
        self:QueueRefresh()
    end)
end
