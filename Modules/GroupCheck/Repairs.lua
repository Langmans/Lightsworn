local _, ns = ...

-- Whose gear in a raid is worn down or broken, by LibDurability, which BigWigs and DBM bring too: everybody
-- with it tells theirs at each ready check, and when asked. Of others it isn't known.

---@type Addon
local Addon = ns
local M = Addon:GetModule("GroupCheck") --[[@as AddonGroupCheck]]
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
function M:WantsRepairs()
    return M.db.profile.repairs --[[@as boolean]] and Addon.InOwnRaid()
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
    return percent and (percent < M.db.profile.repairBelow or brokens[name] > 0)
end

---How whole a player's gear is, in words and for the counting; nil when it isn't known.
---@param name string
---@return string? text
---@return table<string, number>? buffs
function M.RepairsOf(name)
    if name == Addon.player then Note(name, Durability.GetDurability()) end
    local worn = IsWorn(name)
    if worn == nil then return nil, nil end
    local percent, broken = percents[name], brokens[name]
    local text = broken > 0 and L.REPAIRS_BROKEN:format(percent, broken) or L.REPAIRS_PERCENT:format(percent)
    return text, worn and WORN or WHOLE
end

---Asks the group when somebody is new, or may have repaired by now. Not in a fight.
function M:AskRepairs()
    local now = GetTime()
    if now - lastAsked < ASK_AGAIN or not M:WantsRepairs() or InCombatLockdown() or Addon.ChatClosed() then return end
    local needed = false
    for _, member in ipairs(Addon.members) do
        local name = member.name
        if member.online and not member.owner and name ~= Addon.player then
            needed = needed or not asked[name] or IsWorn(name) == true
            asked[name] = true
        end
    end
    if not needed then return end
    lastAsked = now
    Durability:RequestDurability()
end

---You left the group.
function M.ForgetRepairs()
    wipe(percents)
    wipe(brokens)
    wipe(asked)
    lastAsked = -ASK_AGAIN
end

function M:StartRepairs()
    Durability:Register(self, function(percent, broken, sender)
        local name = Addon.SenderName(sender)
        if not name then return end
        Note(name, percent, broken)
        Addon:QueueRefresh()
    end)
end

function M:StopRepairs()
    Durability:Unregister(self)
end
