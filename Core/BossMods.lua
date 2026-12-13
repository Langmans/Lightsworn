local _, ns = ...

-- Who in a raid has a boss mod on. BigWigs and DBM tell the group their version, and answer whoever asks;
-- so you need neither yourself. Their whole raid answers at once, so it is asked as seldom as will do.

---@type Addon
local Addon = ns

local ANSWER_TIME = 10 -- seconds: they wait three themselves, and longer while others ask too
local ASK_AGAIN = 30 -- seconds between two times

-- By the prefix of their messages: the name; how it is asked, BigWigs by a version 0; and the messages
-- that tell a version, of which BigWigs also sends its question.
---@type table<string, { name: string, ask: string, told: string }>
local mods = {
    BigWigs = { name = "BigWigs", ask = "Q^0^", told = "^[VQ]%^0*[1-9]" },
    D5 = { name = "DBM", ask = "\t1\tH\t", told = "^[^\t]*\t%d+\tV\t" },
}
Addon.BOSS_MOD_ORDER = { "BigWigs", "DBM" }

-- What a player has in the shape of Addon.buffs, for the same counting.
local HAS, HAS_NOT = { bossMod = 0 }, {}

-- Player -> the name of their boss mod, and -> when they were first asked.
---@type table<string, string>, table<string, number>
local modOf, askedAt = {}, {}
local lastAsked = -ASK_AGAIN

---Whether the settings want it here: in a raid, but not in a battleground.
---@return boolean
function Addon:WantsBossMods()
    local _, place = IsInInstance()
    return self.db.profile.bossMods --[[@as boolean]] and IsInRaid() and place ~= "pvp"
end

---A player's boss mod, and the same for the counting: nil while they may still answer.
---@param name string
---@return string? mod
---@return table<string, number>? buffs
function Addon.BossModOf(name)
    if modOf[name] then return modOf[name], HAS end
    local at = askedAt[name]
    return nil, at and GetTime() - at >= ANSWER_TIME and HAS_NOT or nil
end

---Asks the group, when there is somebody online to hear from and it wasn't done just now.
---@param again boolean? also for who was asked before and never answered
function Addon:AskBossMods(again)
    local now = GetTime()
    if not self:WantsBossMods() or self.ChatClosed() or now - lastAsked < ASK_AGAIN then return end
    local needed = false
    for _, member in ipairs(self.members) do
        if member.online and not member.owner and not modOf[member.name] then
            needed = needed or again or not askedAt[member.name]
            askedAt[member.name] = askedAt[member.name] or now
        end
    end
    if not needed then return end
    lastAsked = now
    for prefix, mod in pairs(mods) do
        ChatThrottleLib:SendAddonMessage("NORMAL", prefix, mod.ask, self.Channel() --[[@as string]])
    end
end

---You left the group.
function Addon.ForgetBossMods()
    wipe(modOf)
    wipe(askedAt)
    lastAsked = -ASK_AGAIN
end

---A message that isn't PallyPower's: notes whose boss mod told its version.
---@param prefix string
---@param text string
---@param sender string
function Addon:HearBossMod(prefix, text, sender)
    local mod = mods[prefix]
    if not mod or not text:find(mod.told) then return end
    local name = self.SenderName(sender)
    -- BigWigs can answer as DBM as well: then it is BigWigs.
    if not name or modOf[name] == mod.name or modOf[name] == mods.BigWigs.name then return end
    modOf[name] = mod.name
    self:QueueRefresh()
end

function Addon.SetupBossMods()
    for prefix in pairs(mods) do
        C_ChatInfo.RegisterAddonMessagePrefix(prefix)
    end
end
